import asyncio
import json
import random
import re
import secrets
import string
import time
from contextlib import asynccontextmanager
from pathlib import Path
import cv2
import numpy as np
from fastapi import FastAPI,HTTPException,Query,Request,WebSocket,WebSocketDisconnect
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import FileResponse,PlainTextResponse,Response,StreamingResponse
from fastapi.staticfiles import StaticFiles
from backend.auth import Def_dev,chk_pwd,chk_tok,clr_sid,hash_pwd,make_tok,new_sid,pub_usr,req_sess,req_usr
from backend.cfg import Cur_cfg,load_cfg,rst_cfg,save_cfg
from backend.db import Snap_dir,db_all,db_one,db_run,init_db
from backend.edge import add_pcm,add_piws,beg_pcm,chk_dtok,cnt_piws,end_pcm,fwd_cmd,fwd_pcm,get_edg,get_efm,get_wav,pub_mq,pull_edg,pull_frm,push_tts,rem_piws,set_efm,start_mq,stop_mq,stream_frm,upd_edg
from backend.sim import get_jpg,set_ptt,set_scn,step_sim
Base_dir=Path(__file__).resolve().parents[1]
Web_dir=Base_dir/"app"/"build"/"web"
Tel_ws={}
Ptt_ws={}
Dead_tel=set()
Cur_st={}
Run_flg={"on":True,"emg":False,"gf":False,"fall":False,"emg_ts":0.0,"gf_ts":0.0,"fall_ts":0.0,"rec_log":True}
Ota_st={"busy":False,"pct":0,"step":0,"status":"Sẵn sàng tải bản cập nhật.","current":"v2.3.1","latest":"v2.4.0","size":"18.4 MB","sha256":"a94f3c1e72b8...c81e"}
Kick_msg="Tài khoản này vừa được đăng nhập trên một thiết bị khác."
def add_log(src:str,lvl:str,msg:str,user_id=None)->None:
	if(not Run_flg["rec_log"]): return
	ts=time.strftime("%H:%M:%S")
	db_run("INSERT INTO sys_logs(ts_txt,source,level,message,user_id,created_at) VALUES(?,?,?,?,?,?)",(ts,src,lvl,msg,user_id,time.time()))
	db_run("DELETE FROM sys_logs WHERE id NOT IN (SELECT id FROM sys_logs ORDER BY id DESC LIMIT 250)")
def get_logs(src:str="all",lim:int=120,uid=None)->list[dict]:
	if(uid is None):
		if(src and src!="all"): return db_all("SELECT id,ts_txt AS ts,source AS src,level AS lv,message AS msg FROM sys_logs WHERE user_id IS NULL AND source=? ORDER BY id DESC LIMIT ?",(src,lim))
		return db_all("SELECT id,ts_txt AS ts,source AS src,level AS lv,message AS msg FROM sys_logs WHERE user_id IS NULL ORDER BY id DESC LIMIT ?",(lim,))
	if(src and src!="all"): return db_all("SELECT id,ts_txt AS ts,source AS src,level AS lv,message AS msg FROM sys_logs WHERE (user_id IS NULL OR user_id=?) AND source=? ORDER BY id DESC LIMIT ?",(uid,src,lim))
	return db_all("SELECT id,ts_txt AS ts,source AS src,level AS lv,message AS msg FROM sys_logs WHERE (user_id IS NULL OR user_id=?) ORDER BY id DESC LIMIT ?",(uid,lim))
async def kick_ws(uid:int,keep_sid:str="")->None:
	pay=json.dumps({"type":"session_kicked","message":Kick_msg},ensure_ascii=False)
	for Store in (Tel_ws,Ptt_ws):
		for ws,info in list(Store.items()):
			if(info["uid"]==uid and (not keep_sid or info["sid"]!=keep_sid)):
				Store.pop(ws,None)
				try:
					await ws.send_text(pay)
				except Exception:
					pass
				try:
					await ws.close(code=4001,reason=Kick_msg)
				except Exception:
					pass
def sav_snp(jpg:bytes,prefix:str)->str:
	if(not jpg): return ""
	Snap_dir.mkdir(parents=True,exist_ok=True)
	fname=f"{prefix}_{int(time.time()*1000)}.jpg"
	(Snap_dir/fname).write_bytes(jpg)
	return f"/api/snapshots/{fname}"
def add_alr(dev_id:str,cls:str,conf:str,dst,sev:str,msg:str,box:dict,jpg:bytes)->None:
	url=sav_snp(jpg,"alr")
	ts=time.strftime("%H:%M:%S")
	db_run("INSERT INTO alerts(device_id,ts_txt,cls_name,confidence,distance_m,severity,message,bbox_json,snapshot_url,acked,created_at) VALUES(?,?,?,?,?,?,?,?,?,?,?)",(dev_id,ts,cls,conf,dst,sev,msg,json.dumps(box),url,0,time.time()))
def mk_off()->bytes:
	frm=np.zeros((480,640,3),dtype=np.uint8)
	frm[:]=(28,18,10)
	cv2.rectangle(frm,(18,18),(622,462),(68,68,220),2)
	cv2.putText(frm,"CAMERA CHUA KET NOI",(135,215),cv2.FONT_HERSHEY_SIMPLEX,1.0,(110,120,255),2)
	cv2.putText(frm,"Chua nhan duoc tin hieu tu Raspberry Pi 4",(120,258),cv2.FONT_HERSHEY_SIMPLEX,0.58,(190,205,225),1)
	ok,buf=cv2.imencode(".jpg",frm,[int(cv2.IMWRITE_JPEG_QUALITY),75])
	return buf.tobytes() if ok else b""
Off_jpg=mk_off()
def cur_jpg()->bytes:
	cfg=Cur_cfg if Cur_cfg else load_cfg()
	if(cfg.get("system",{}).get("mode")=="edge_live"):
		efm=get_efm()
		return efm if efm else Off_jpg
	jpg=get_jpg()
	return jpg if jpg else Off_jpg
def _dev_id(req:Request)->str:
	return (req.headers.get("X-Device-Id") or Def_dev).strip()
def _dev_tok(req:Request)->str:
	return (req.headers.get("X-Device-Token") or "").strip()
def _alr_cnt(dev_id:str=Def_dev)->int:
	r=db_one("SELECT COUNT(*) AS c FROM alerts WHERE device_id=? AND acked=0",(dev_id,))
	return int(r["c"]) if r else 0
def _dev_pub(dev_id:str)->dict:
	row=db_one("SELECT device_id,name,firmware_version,network_label,rssi,last_seen,CASE WHEN device_token!='' THEN 1 ELSE 0 END AS has_token FROM devices WHERE device_id=?",(dev_id,))
	now=time.time()
	if(not row):
		return {"device_id":dev_id,"name":dev_id,"firmware_version":Ota_st["current"],"network_label":"4G / Wi-Fi","rssi":-58,"last_seen":0,"has_token":False,"online":cnt_piws(dev_id)>0,"last_seen_s":-1}
	ls=float(row.get("last_seen") or 0.0)
	return {
		"device_id":row["device_id"],
		"name":row["name"],
		"firmware_version":row["firmware_version"],
		"network_label":row["network_label"],
		"rssi":int(row["rssi"]),
		"has_token":bool(row["has_token"]),
		"online":(ls>0 and (now-ls)<10.0) or cnt_piws(dev_id)>0,
		"last_seen_s":max(0,int(now-ls)) if ls>0 else -1,
	}
async def bcast_st(st:dict)->None:
	Dead_tel.clear()
	cache_l={}
	for ws,info in list(Tel_ws.items()):
		uid=info["uid"]
		did=info["dev_id"]
		if(uid not in cache_l):
			cache_l[uid]=json.dumps({"type":"telemetry","data":st,"unread_alerts":_alr_cnt(did),"logs":get_logs("all",25,uid)},ensure_ascii=False)
		try:
			await ws.send_text(cache_l[uid])
		except Exception:
			Dead_tel.add(ws)
	for ws in Dead_tel:
		Tel_ws.pop(ws,None)
async def run_tel()->None:
	cnt=0
	while(Run_flg["on"]):
		cfg=Cur_cfg if Cur_cfg else load_cfg()
		mode=cfg.get("system",{}).get("mode","edge_live")
		if(mode=="edge_live"):
			if(cnt%8==0 and not get_efm()): await pull_edg(cfg)
			st=get_edg(cfg)
		else:
			st=step_sim(cfg)
		Cur_st.clear()
		Cur_st.update(st)
		now=time.time()
		emg=bool(st.get("emergency"))
		gf=bool(st.get("geofence_breach"))
		if(emg and not Run_flg["emg"] and now-Run_flg["emg_ts"]>6.0):
			d=st.get("ultrasonic",{}).get("distance_m")
			d_txt=f"{float(d):.2f} m" if d is not None else "chưa rõ cự ly"
			obs=st.get("obstacles",[])
			top_cls=obs[0]["class_name"] if obs else "Vật cản"
			add_log("AI_YOLO","ERR",f"Vật cản khẩn cấp ({top_cls}) ở {d_txt}")
			add_alr(st.get("device_id",Def_dev),top_cls,"94%",d,"dng",f"Vật cản quá gần ở khoảng cách {d_txt}",{"left":0.24,"top":0.22,"width":0.52,"height":0.56},cur_jpg())
			Run_flg["emg_ts"]=now
		Run_flg["emg"]=emg
		if(gf and not Run_flg["gf"] and now-Run_flg["gf_ts"]>10.0):
			hd=st.get("gps",{}).get("home_distance_m")
			hd_txt=f"{float(hd):.0f} m" if hd is not None else "--"
			add_log("GPS","WARN",f"Người dùng rời vùng an toàn ({hd_txt})")
			Run_flg["gf_ts"]=now
		Run_flg["gf"]=gf
		if(Tel_ws): await bcast_st(st)
		cnt+=1
		await asyncio.sleep(0.12)
@asynccontextmanager
async def life(_app:FastAPI):
	from backend.cfg import Def_cfg
	init_db(hash_pwd,Def_cfg)
	cfg=load_cfg()
	dev=db_one("SELECT firmware_version FROM devices WHERE device_id=?",(Def_dev,))
	if(dev and dev.get("firmware_version")): Ota_st["current"]=dev["firmware_version"]
	Run_flg["on"]=True
	if(cfg.get("system",{}).get("mode")=="edge_live"):
		Cur_st.clear()
		Cur_st.update(get_edg(cfg))
	else:
		Cur_st.clear()
		Cur_st.update(step_sim(cfg))
	add_log("AUTH","SYS","Backend BlindNav Care v5.0 đã sẵn sàng")
	start_mq(cfg)
	tsk=asyncio.create_task(run_tel())
	try:
		yield
	finally:
		Run_flg["on"]=False
		tsk.cancel()
		stop_mq()
app=FastAPI(title="BlindNav Care API",lifespan=life)
app.add_middleware(CORSMiddleware,allow_origins=["*"],allow_methods=["*"],allow_headers=["*"])
@app.get("/api/health")
async def health():
	cfg=Cur_cfg if Cur_cfg else load_cfg()
	return {"ok":True,"mode":cfg.get("system",{}).get("mode","edge_live"),"clients":len(Tel_ws),"edge_audio_clients":cnt_piws(),"unread_alerts":_alr_cnt()}
@app.post("/api/auth/register")
async def reg(req:Request):
	raw=await req.json()
	name=str(raw.get("name","")).strip()
	email=str(raw.get("email","")).strip().lower()
	pwd=str(raw.get("password",""))
	role=str(raw.get("role","owner")).strip()
	if(role not in ("owner","caregiver")): role="caregiver"
	if(not name or not email or len(pwd)<6): raise HTTPException(status_code=400,detail="Vui lòng nhập đủ tên, email và mật khẩu tối thiểu 6 ký tự")
	if(db_one("SELECT id FROM users WHERE email=?",(email,))): raise HTTPException(status_code=409,detail="Email hoặc số điện thoại này đã tồn tại")
	now=time.time()
	uid=db_run("INSERT INTO users(email,name,phone,role,pwd_hash,two_fa,login_alert,bound_device_id,active_sid,active_at,created_at) VALUES(?,?,?,?,?,?,?,?,?,?,?)",(email,name,"",role,hash_pwd(pwd),1,1,Def_dev,"",0,now))
	sid=new_sid(uid)
	usr=pub_usr(db_one("SELECT * FROM users WHERE id=?",(uid,)))
	add_log("AUTH","INFO",f"Tạo tài khoản mới và kết nối mặc định {Def_dev}",user_id=uid)
	return {"ok":True,"token":make_tok(usr,sid),"user":usr}
@app.post("/api/auth/login")
async def login(req:Request):
	raw=await req.json()
	email=str(raw.get("email","")).strip().lower()
	pwd=str(raw.get("password",""))
	role=str(raw.get("role","")).strip()
	row=db_one("SELECT * FROM users WHERE email=?",(email,))
	if(not row or not chk_pwd(pwd,row["pwd_hash"])): raise HTTPException(status_code=401,detail="Sai tài khoản hoặc mật khẩu")
	usr=pub_usr(row)
	if(role in ("owner","caregiver")): usr["role"]=role
	sid=new_sid(usr["id"])
	await kick_ws(usr["id"],keep_sid=sid)
	add_log("AUTH","INFO",f"Đăng nhập thành công ({usr['role']})",user_id=usr["id"])
	return {"ok":True,"token":make_tok(usr,sid),"user":usr}
@app.post("/api/auth/demo")
async def demo_in(req:Request):
	raw={}
	try:
		raw=await req.json()
	except Exception:
		pass
	role=str(raw.get("role","owner"))
	if(role not in ("owner","caregiver")): role="owner"
	row=db_one("SELECT * FROM users WHERE email='demo@blindnav.vn'")
	if(not row): raise HTTPException(status_code=500,detail="Chưa khởi tạo tài khoản demo")
	usr=pub_usr(row)
	usr["role"]=role
	sid=new_sid(usr["id"])
	await kick_ws(usr["id"],keep_sid=sid)
	add_log("AUTH","INFO",f"Vào chế độ Demo ({role})",user_id=usr["id"])
	return {"ok":True,"token":make_tok(usr,sid),"user":usr}
@app.post("/api/auth/logout")
async def logout(req:Request):
	usr,sid=req_sess(req)
	clr_sid(usr["id"],sid)
	await kick_ws(usr["id"],keep_sid="")
	add_log("AUTH","INFO","Đăng xuất phiên hiện tại",user_id=usr["id"])
	return {"ok":True}
@app.post("/api/auth/forgot")
async def forgot(req:Request):
	raw=await req.json()
	email=str(raw.get("email","")).strip().lower()
	if(not email): raise HTTPException(status_code=400,detail="Thiếu email")
	row=db_one("SELECT id FROM users WHERE email=?",(email,))
	if(not row): raise HTTPException(status_code=404,detail="Không tìm thấy tài khoản với email này")
	otp="".join(random.choices(string.digits,k=6))
	db_run("INSERT OR REPLACE INTO otp_codes(email,code,exp_at) VALUES(?,?,?)",(email,otp,time.time()+600))
	add_log("AUTH","INFO","Đã tạo mã OTP khôi phục mật khẩu",user_id=row["id"])
	return {"ok":True,"message":"Đã tạo mã OTP khôi phục (môi trường demo hiển thị sẵn mã)","demo_otp":otp}
@app.post("/api/auth/reset")
async def reset_pwd(req:Request):
	raw=await req.json()
	email=str(raw.get("email","")).strip().lower()
	otp=str(raw.get("otp","")).strip()
	new_p=str(raw.get("new_password",""))
	if(len(new_p)<6): raise HTTPException(status_code=400,detail="Mật khẩu mới tối thiểu 6 ký tự")
	rec=db_one("SELECT * FROM otp_codes WHERE email=?",(email,))
	if(not rec or rec["code"]!=otp or float(rec["exp_at"])<time.time()): raise HTTPException(status_code=400,detail="Mã OTP không đúng hoặc đã hết hạn")
	row=db_one("SELECT id FROM users WHERE email=?",(email,))
	db_run("UPDATE users SET pwd_hash=?,active_sid='',active_at=0 WHERE email=?",(hash_pwd(new_p),email))
	db_run("DELETE FROM otp_codes WHERE email=?",(email,))
	if(row):
		await kick_ws(row["id"])
		add_log("AUTH","INFO","Đã đặt lại mật khẩu và đăng xuất các phiên cũ",user_id=row["id"])
	return {"ok":True,"message":"Đổi mật khẩu thành công"}
@app.get("/api/auth/me")
async def me(req:Request):
	return {"ok":True,"user":req_usr(req)}
@app.put("/api/auth/profile")
async def upd_prf(req:Request):
	usr=req_usr(req)
	raw=await req.json()
	name=str(raw.get("name",usr["name"])).strip() or usr["name"]
	phone=str(raw.get("phone",usr["phone"])).strip()
	two_fa=1 if raw.get("two_fa",usr["two_fa"]) else 0
	lg_alr=1 if raw.get("login_alert",usr["login_alert"]) else 0
	new_p=str(raw.get("new_password","")).strip()
	db_run("UPDATE users SET name=?,phone=?,two_fa=?,login_alert=? WHERE id=?",(name,phone,two_fa,lg_alr,usr["id"]))
	if(new_p):
		if(len(new_p)<6): raise HTTPException(status_code=400,detail="Mật khẩu mới tối thiểu 6 ký tự")
		db_run("UPDATE users SET pwd_hash=? WHERE id=?",(hash_pwd(new_p),usr["id"]))
	row=db_one("SELECT * FROM users WHERE id=?",(usr["id"],))
	add_log("AUTH","INFO","Cập nhật hồ sơ tài khoản",user_id=usr["id"])
	return {"ok":True,"user":pub_usr(row)}
@app.get("/api/state")
async def get_st(req:Request):
	usr=req_usr(req)
	did=usr["bound_device_id"]
	if(not Cur_st):
		cfg=Cur_cfg if Cur_cfg else load_cfg(did)
		Cur_st.update(get_edg(cfg) if cfg.get("system",{}).get("mode")=="edge_live" else step_sim(cfg))
	return {"telemetry":dict(Cur_st),"unread_alerts":_alr_cnt(did),"logs":get_logs("all",30,usr["id"]),"ota":dict(Ota_st)}
@app.get("/api/config")
async def get_cfg(req:Request):
	usr=req_usr(req)
	return load_cfg(usr["bound_device_id"])
@app.put("/api/config")
async def put_cfg(req:Request):
	usr=req_usr(req)
	did=usr["bound_device_id"]
	raw=await req.json()
	if(not isinstance(raw,dict)): raise HTTPException(status_code=400,detail="Payload không hợp lệ")
	cfg,err=save_cfg(raw,did)
	if(err): raise HTTPException(status_code=400,detail=err)
	pub_mq("blindnav/config",cfg)
	await fwd_cmd({"type":"config","data":cfg},did if cnt_piws(did)>0 else "")
	add_log("AUTH","INFO",f"Đã lưu và đồng bộ cấu hình thiết bị {did}",user_id=usr["id"])
	return {"ok":True,"config":cfg,"pushed_to_edge":cnt_piws(did)>0}
@app.post("/api/config/reset")
async def post_rst(req:Request):
	usr=req_usr(req)
	did=usr["bound_device_id"]
	cfg=rst_cfg(did)
	pub_mq("blindnav/config",cfg)
	await fwd_cmd({"type":"config","data":cfg},did if cnt_piws(did)>0 else "")
	add_log("AUTH","INFO","Đã khôi phục cấu hình mặc định",user_id=usr["id"])
	return {"ok":True,"config":cfg}
@app.post("/api/scenario")
async def post_scn(req:Request):
	usr=req_usr(req)
	raw=await req.json()
	scn=str(raw.get("scenario","normal"))
	if(scn not in ("normal","emergency","invisible","geofence")): raise HTTPException(status_code=400,detail="Kịch bản không hợp lệ")
	set_scn(scn)
	cfg=Cur_cfg if Cur_cfg else load_cfg(usr["bound_device_id"])
	if(cfg.get("system",{}).get("mode","edge_live")!="edge_live"):
		st=step_sim(cfg)
		Cur_st.clear()
		Cur_st.update(st)
	add_log("IMU" if scn=="fall" else "AI_YOLO","WARN" if scn!="normal" else "INFO",f"Chuyển kịch bản mô phỏng: {scn}")
	return {"ok":True,"scenario":scn}
@app.post("/api/tts")
async def post_tts(req:Request):
	usr=req_usr(req)
	did=usr["bound_device_id"]
	raw=await req.json()
	txt=str(raw.get("text","")).strip()
	if(not txt): raise HTTPException(status_code=400,detail="Nội dung rỗng")
	set_ptt(False,0.0,txt)
	await fwd_cmd({"type":"tts","text":txt},did)
	cfg=Cur_cfg if Cur_cfg else load_cfg(did)
	if(cnt_piws(did)==0 and cfg.get("system",{}).get("mode")=="edge_live"): await push_tts(cfg,txt)
	pub_mq("blindnav/tts",{"text":txt})
	add_log("AUDIO_PTT","INFO",f"TTS: {txt}")
	return {"ok":True,"text":txt,"edge_clients":cnt_piws(did)}
@app.get("/api/ptt/last.wav")
async def get_ptt(req:Request):
	req_usr(req)
	wav=get_wav()
	if(not wav): raise HTTPException(status_code=404,detail="Chưa có đoạn ghi âm nào")
	return Response(content=wav,media_type="audio/wav",headers={"Cache-Control":"no-store"})
@app.post("/api/capture")
async def capture(req:Request):
	usr=req_usr(req)
	did=usr["bound_device_id"]
	jpg=cur_jpg()
	url=sav_snp(jpg,"cap")
	hr=time.strftime("%H:00 - %H:59")
	ts=time.strftime("%H:%M:%S")
	db_run("INSERT INTO gallery(device_id,hour_group,ts_txt,label,tag,snapshot_url,created_at) VALUES(?,?,?,?,?,?,?)",(did,hr,ts,"Ảnh chụp thủ công","CAM",url,time.time()))
	add_log("AI_YOLO","INFO",f"Đã chụp ảnh lưu vào kho lúc {ts}")
	return {"ok":True,"snapshot_url":url,"ts":ts}
@app.get("/api/snapshots/{fname}")
async def get_snp(fname:str):
	if(not re.fullmatch(r"[A-Za-z0-9_.\-]+\.jpg",fname)): raise HTTPException(status_code=400,detail="Tên file không hợp lệ")
	p=Snap_dir/fname
	if(not p.is_file()): raise HTTPException(status_code=404,detail="Không tìm thấy ảnh")
	return FileResponse(str(p),media_type="image/jpeg",headers={"Cache-Control":"max-age=60"})
@app.get("/api/alerts")
async def list_alr(req:Request):
	usr=req_usr(req)
	did=usr["bound_device_id"]
	Rows=db_all("SELECT * FROM alerts WHERE device_id=? ORDER BY created_at DESC LIMIT 60",(did,))
	for r in Rows:
		try:
			r["bbox"]=json.loads(r.get("bbox_json") or "{}")
		except Exception:
			r["bbox"]={}
		r["acked"]=bool(r.get("acked",0))
	return {"alerts":Rows,"unread":_alr_cnt(did)}
@app.post("/api/alerts/ack-all")
async def ack_all(req:Request):
	usr=req_usr(req)
	did=usr["bound_device_id"]
	db_run("UPDATE alerts SET acked=1 WHERE device_id=? AND acked=0",(did,))
	add_log("AUTH","INFO","Đã đánh dấu xem toàn bộ cảnh báo",user_id=usr["id"])
	return {"ok":True,"unread":0}
@app.post("/api/alerts/{aid}/ack")
async def ack_one(aid:int,req:Request):
	usr=req_usr(req)
	did=usr["bound_device_id"]
	db_run("UPDATE alerts SET acked=1 WHERE id=? AND device_id=?",(aid,did))
	return {"ok":True,"unread":_alr_cnt(did)}
@app.get("/api/devices")
async def list_dev(req:Request):
	usr=req_usr(req)
	did=usr["bound_device_id"]
	dev=_dev_pub(did)
	return {"device":dev,"devices":[dev]}
@app.get("/api/sos-contacts")
async def list_sos(req:Request):
	usr=req_usr(req)
	return {"contacts":db_all("SELECT id,name,phone,relation FROM sos_contacts WHERE user_id=? ORDER BY id ASC",(usr["id"],))}
@app.post("/api/sos-contacts")
async def add_sos(req:Request):
	usr=req_usr(req)
	raw=await req.json()
	name=str(raw.get("name","")).strip()
	phone=str(raw.get("phone","")).strip()
	rel=str(raw.get("relation","")).strip()
	if(not name or not phone): raise HTTPException(status_code=400,detail="Vui lòng nhập họ tên và số điện thoại")
	cid=db_run("INSERT INTO sos_contacts(user_id,name,phone,relation,created_at) VALUES(?,?,?,?,?)",(usr["id"],name,phone,rel,time.time()))
	return {"ok":True,"contact":{"id":cid,"name":name,"phone":phone,"relation":rel}}
@app.put("/api/sos-contacts/{cid}")
async def upd_sos(cid:int,req:Request):
	usr=req_usr(req)
	raw=await req.json()
	name=str(raw.get("name","")).strip()
	phone=str(raw.get("phone","")).strip()
	rel=str(raw.get("relation","")).strip()
	if(not name or not phone): raise HTTPException(status_code=400,detail="Vui lòng nhập họ tên và số điện thoại")
	if(not db_one("SELECT id FROM sos_contacts WHERE id=? AND user_id=?",(cid,usr["id"]))): raise HTTPException(status_code=404,detail="Không tìm thấy liên hệ")
	db_run("UPDATE sos_contacts SET name=?,phone=?,relation=? WHERE id=? AND user_id=?",(name,phone,rel,cid,usr["id"]))
	return {"ok":True,"contact":{"id":cid,"name":name,"phone":phone,"relation":rel}}
@app.delete("/api/sos-contacts/{cid}")
async def del_sos(cid:int,req:Request):
	usr=req_usr(req)
	db_run("DELETE FROM sos_contacts WHERE id=? AND user_id=?",(cid,usr["id"]))
	return {"ok":True}
@app.post("/api/devices/{dev_id}/token")
async def rot_tok(dev_id:str,req:Request):
	usr=req_usr(req)
	if(dev_id!=usr["bound_device_id"]): raise HTTPException(status_code=403,detail="Không có quyền truy cập thiết bị này")
	raw={}
	try:
		raw=await req.json()
	except Exception:
		pass
	clear=bool(raw.get("clear",False))
	tok="" if clear else secrets.token_urlsafe(18)
	db_run("UPDATE devices SET device_token=? WHERE device_id=?",(tok,dev_id))
	add_log("LINK","INFO",f"Đã {'tắt' if clear else 'tạo mới'} token cho {dev_id}",user_id=usr["id"])
	return {"ok":True,"device_id":dev_id,"device_token":tok}
@app.get("/api/history/trips")
async def get_trp(req:Request):
	usr=req_usr(req)
	return {"trips":db_all("SELECT * FROM trips WHERE device_id=? ORDER BY id DESC LIMIT 50",(usr["bound_device_id"],))}
@app.get("/api/history/gallery")
async def get_gal(req:Request):
	usr=req_usr(req)
	Rows=db_all("SELECT * FROM gallery WHERE device_id=? ORDER BY created_at DESC LIMIT 80",(usr["bound_device_id"],))
	Grp={}
	for r in Rows:
		Grp.setdefault(r["hour_group"],[]).append(r)
	return {"groups":[{"hour":k,"items":v} for k,v in Grp.items()]}
@app.get("/api/history/hardware")
async def get_hw(req:Request):
	usr=req_usr(req)
	return {"logs":db_all("SELECT * FROM hw_logs WHERE device_id=? ORDER BY created_at DESC LIMIT 60",(usr["bound_device_id"],))}
@app.get("/api/logs")
async def list_log(req:Request,source:str="all"):
	usr=req_usr(req)
	return {"logs":get_logs(source,150,usr["id"]),"recording":Run_flg["rec_log"]}
@app.post("/api/logs/recording")
async def set_rec(req:Request):
	req_usr(req)
	raw=await req.json()
	Run_flg["rec_log"]=bool(raw.get("recording",True))
	return {"ok":True,"recording":Run_flg["rec_log"]}
@app.delete("/api/logs")
async def clr_log(req:Request):
	usr=req_usr(req)
	db_run("DELETE FROM sys_logs WHERE user_id=?",(usr["id"],))
	return {"ok":True}
@app.get("/api/logs/export")
async def exp_log(req:Request,token:str=""):
	usr=req_usr(req,token)
	Rows=get_logs("all",250,usr["id"])
	txt="\n".join(f"[{r['ts']}] [{r['src']}] [{r['lv']}] {r['msg']}" for r in Rows)
	return PlainTextResponse(txt,headers={"Content-Disposition":"attachment; filename=blindnav_v5.log"})
@app.get("/api/ota/status")
async def ota_get(req:Request):
	usr=req_usr(req)
	did=usr["bound_device_id"]
	return {"ota":dict(Ota_st),"history":db_all("SELECT * FROM ota_history WHERE device_id=? ORDER BY created_at DESC LIMIT 20",(did,))}
@app.post("/api/ota/run")
async def ota_run(req:Request):
	usr=req_usr(req)
	did=usr["bound_device_id"]
	if(Ota_st["busy"]): raise HTTPException(status_code=409,detail="Đang cập nhật OTA")
	ver=Ota_st["latest"]
	Ota_st["busy"]=True
	Ota_st["pct"]=100
	Ota_st["step"]=4
	Ota_st["current"]=ver
	Ota_st["status"]="Cập nhật hoàn tất!"
	Ota_st["busy"]=False
	db_run("UPDATE devices SET firmware_version=? WHERE device_id=?",(ver,did))
	db_run("UPDATE ota_history SET status='Dự phòng' WHERE device_id=?",(did,))
	db_run("INSERT INTO ota_history(device_id,version,date_txt,notes,status,created_at) VALUES(?,?,?,?,?,?)",(did,ver,time.strftime("%d/%m/%Y"),"Cập nhật OTA từ BlindNav Hub","Đang chạy",time.time()))
	await fwd_cmd({"type":"ota","version":ver,"sha256":Ota_st["sha256"]},did)
	add_log("OTA_UPD","INFO",f"Đã cập nhật firmware Pi 4 lên {ver}")
	return {"ok":True,"ota":dict(Ota_st),"history":db_all("SELECT * FROM ota_history WHERE device_id=? ORDER BY created_at DESC LIMIT 20",(did,))}
@app.post("/api/ota/rollback")
async def ota_rb(req:Request):
	usr=req_usr(req)
	did=usr["bound_device_id"]
	ver="v2.3.1"
	Ota_st["current"]=ver
	Ota_st["pct"]=0
	Ota_st["step"]=0
	Ota_st["status"]=f"Đã Rollback về {ver}."
	db_run("UPDATE devices SET firmware_version=? WHERE device_id=?",(ver,did))
	db_run("UPDATE ota_history SET status='Dự phòng' WHERE device_id=?",(did,))
	db_run("UPDATE ota_history SET status='Đang chạy' WHERE version=? AND device_id=?",(ver,did))
	await fwd_cmd({"type":"ota","version":ver,"rollback":True},did)
	add_log("OTA_UPD","WARN",f"Rollback firmware Pi 4 về {ver}")
	return {"ok":True,"ota":dict(Ota_st),"history":db_all("SELECT * FROM ota_history WHERE device_id=? ORDER BY created_at DESC LIMIT 20",(did,))}
@app.post("/api/edge/telemetry")
async def post_edg(req:Request):
	did=_dev_id(req)
	tok=_dev_tok(req)
	if(not chk_dtok(did,tok)): raise HTTPException(status_code=401,detail="Sai device_token")
	raw=await req.json()
	if(not isinstance(raw,dict)): raise HTTPException(status_code=400,detail="Telemetry không hợp lệ")
	did=str(raw.get("device_id") or did)
	cfg=Cur_cfg if Cur_cfg else load_cfg(did)
	st=upd_edg(raw,cfg,did)
	if(cfg.get("system",{}).get("mode")=="edge_live"):
		Cur_st.clear()
		Cur_st.update(st)
	return {"ok":True}
@app.post("/api/edge/frame")
async def post_frm(req:Request):
	did=_dev_id(req)
	tok=_dev_tok(req)
	if(not chk_dtok(did,tok)): raise HTTPException(status_code=401,detail="Sai device_token")
	raw=await req.body()
	if(not raw): raise HTTPException(status_code=400,detail="Frame rỗng")
	set_efm(raw,did)
	return {"ok":True,"bytes":len(raw)}
@app.post("/api/edge/test")
async def test_edg(req:Request):
	usr=req_usr(req)
	did=usr["bound_device_id"]
	cfg=Cur_cfg if Cur_cfg else load_cfg(did)
	if(get_efm(did) or cnt_piws(did)>0): return {"ok":True,"mode":"push","edge_audio_clients":cnt_piws(did)}
	ok=await pull_edg(cfg)
	edg=cfg.get("edge",{})
	return {"ok":ok,"mode":"pull","url":f"http://{edg.get('edge_host')}:{edg.get('edge_port')}/telemetry"}
@app.get("/api/snapshot.jpg")
async def snap_jpg(req:Request,token:str=""):
	req_usr(req,token)
	cfg=Cur_cfg if Cur_cfg else load_cfg()
	if(cfg.get("system",{}).get("mode")=="edge_live"):
		jpg=get_efm() or await pull_frm(cfg) or Off_jpg
		return Response(content=jpg,media_type="image/jpeg",headers={"Cache-Control":"no-store"})
	return Response(content=cur_jpg(),media_type="image/jpeg",headers={"Cache-Control":"no-store"})
@app.get("/api/video_feed")
async def vid_mjp(req:Request,token:str=""):
	req_usr(req,token)
	async def gen():
		while(True):
			cfg=Cur_cfg if Cur_cfg else load_cfg()
			if(cfg.get("system",{}).get("mode")=="edge_live"):
				jpg=get_efm()
				if(jpg):
					yield b"--frame\r\nContent-Type: image/jpeg\r\n\r\n"+jpg+b"\r\n"
					await asyncio.sleep(0.08)
					continue
				got=False
				async for frm_b in stream_frm(cfg):
					got=True
					yield b"--frame\r\nContent-Type: image/jpeg\r\n\r\n"+frm_b+b"\r\n"
					if((Cur_cfg or cfg).get("system",{}).get("mode")!="edge_live" or get_efm()): break
				if(not got):
					yield b"--frame\r\nContent-Type: image/jpeg\r\n\r\n"+Off_jpg+b"\r\n"
					await asyncio.sleep(0.5)
			else:
				jpg=cur_jpg()
				if(jpg): yield b"--frame\r\nContent-Type: image/jpeg\r\n\r\n"+jpg+b"\r\n"
				await asyncio.sleep(0.08)
	return StreamingResponse(gen(),media_type="multipart/x-mixed-replace; boundary=frame",headers={"Cache-Control":"no-store, no-cache, must-revalidate"})
@app.websocket("/ws/tel")
async def ws_tel(ws:WebSocket,token:str=Query("")):
	tok=(token or "").strip()
	if(not tok):
		hdr=ws.headers.get("authorization","")
		if(hdr.lower().startswith("bearer ")): tok=hdr[7:].strip()
	usr,sid,_err=chk_tok(tok)
	if(not usr):
		await ws.close(code=4001,reason=Kick_msg)
		return
	await ws.accept()
	Tel_ws[ws]={"uid":usr["id"],"sid":sid,"dev_id":usr["bound_device_id"]}
	try:
		if(Cur_st): await ws.send_text(json.dumps({"type":"telemetry","data":dict(Cur_st),"unread_alerts":_alr_cnt(usr["bound_device_id"]),"logs":get_logs("all",25,usr["id"])},ensure_ascii=False))
		while(True):
			msg=await ws.receive_text()
			if(msg=="ping"): await ws.send_text('{"type":"pong"}')
	except (WebSocketDisconnect,Exception):
		Tel_ws.pop(ws,None)
@app.websocket("/ws/ptt")
async def ws_ptt(ws:WebSocket,token:str=Query("")):
	tok=(token or "").strip()
	if(not tok):
		hdr=ws.headers.get("authorization","")
		if(hdr.lower().startswith("bearer ")): tok=hdr[7:].strip()
	usr,sid,_err=chk_tok(tok)
	if(not usr):
		await ws.close(code=4001,reason=Kick_msg)
		return
	did=usr["bound_device_id"]
	await ws.accept()
	Ptt_ws[ws]={"uid":usr["id"],"sid":sid,"dev_id":did}
	t_beg=0.0
	tot_b=0
	try:
		while(True):
			pkt=await ws.receive()
			if(pkt.get("type")=="websocket.disconnect"): break
			if("text" in pkt and pkt["text"] is not None):
				try:
					obj=json.loads(pkt["text"])
				except Exception:
					continue
				tp=obj.get("type")
				if(tp=="ptt_start"):
					t_beg=time.time()
					tot_b=0
					beg_pcm()
					set_ptt(True,10.0)
					await fwd_cmd({"type":"ptt_start"},did)
				elif(tp=="ptt_stop"):
					end_pcm()
					set_ptt(False,0.0)
					await fwd_cmd({"type":"ptt_stop"},did)
					dur=max(0.1,time.time()-t_beg) if t_beg>0 else 0.0
					if(tot_b>0): add_log("AUDIO_PTT","INFO",f"Đã gửi đoạn thoại PTT ({dur:.1f}s, {tot_b}B)")
					t_beg=0.0
					await ws.send_text(json.dumps({"type":"ptt_saved","bytes":tot_b,"duration_s":round(dur,1)}))
				elif(tp=="tts" and obj.get("text")):
					txt=str(obj["text"]).strip()
					set_ptt(False,0.0,txt)
					await fwd_cmd({"type":"tts","text":txt},did)
					cfg=Cur_cfg if Cur_cfg else load_cfg(did)
					if(cnt_piws(did)==0 and cfg.get("system",{}).get("mode")=="edge_live"): await push_tts(cfg,txt)
					add_log("AUDIO_PTT","INFO",f"TTS: {txt}")
			elif("bytes" in pkt and pkt["bytes"] is not None):
				raw=pkt["bytes"]
				tot_b+=len(raw)
				add_pcm(raw)
				arr=np.frombuffer(raw,dtype=np.int16)
				lvl=float(min(100.0,np.sqrt(np.mean(arr.astype(np.float32)**2))/220.0)) if arr.size>0 else 0.0
				set_ptt(True,lvl)
				await fwd_pcm(raw,did)
				await ws.send_text(json.dumps({"type":"vu","level":round(lvl,1)}))
	except (WebSocketDisconnect,Exception):
		pass
	finally:
		Ptt_ws.pop(ws,None)
		if(t_beg>0):
			end_pcm()
			set_ptt(False,0.0)
			await fwd_cmd({"type":"ptt_stop"},did)
@app.websocket("/ws/edge_audio")
async def ws_edg(ws:WebSocket,device_id:str=Query(Def_dev),token:str=Query("")):
	did=(ws.headers.get("x-device-id") or device_id or Def_dev).strip()
	tok=(ws.headers.get("x-device-token") or token or "").strip()
	if(not chk_dtok(did,tok)):
		await ws.close(code=1008)
		return
	await ws.accept()
	add_piws(ws,did)
	add_log("LINK","INFO",f"Pi 4 đã kết nối WS âm thanh ({did})")
	try:
		cfg=load_cfg(did)
		await ws.send_text(json.dumps({"type":"config","data":cfg},ensure_ascii=False))
		while(True):
			await ws.receive_text()
	except (WebSocketDisconnect,Exception):
		rem_piws(ws)
if((Web_dir/"index.html").is_file()):
	app.mount("/",StaticFiles(directory=str(Web_dir),html=True),name="flutter_web")
else:
	@app.get("/")
	async def root():
		return {"name":"BlindNav Care API v5.0","ok":True,"hint":"Build Flutter Web with: cd app && flutter build web"}
