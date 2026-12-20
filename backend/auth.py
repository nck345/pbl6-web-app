import base64
import hashlib
import hmac
import json
import os
import secrets
import time
from fastapi import HTTPException,Request
from backend.db import db_one,db_run
Def_dev="BlindNav-Pi4-01"
def _get_sec()->bytes:
	env_s=os.environ.get("BLINDNAV_SECRET","").strip()
	if(env_s): return env_s.encode("utf-8")
	row=db_one("SELECT v FROM meta WHERE k='jwt_secret'")
	if(row and row.get("v")): return str(row["v"]).encode("utf-8")
	sec=secrets.token_hex(32)
	db_run("INSERT OR REPLACE INTO meta(k,v) VALUES('jwt_secret',?)",(sec,))
	return sec.encode("utf-8")
def hash_pwd(pwd:str)->str:
	salt=secrets.token_hex(16)
	dk=hashlib.pbkdf2_hmac("sha256",pwd.encode("utf-8"),salt.encode("utf-8"),120000).hex()
	return f"{salt}${dk}"
def chk_pwd(pwd:str,stored:str)->bool:
	try:
		salt,dk=stored.split("$",1)
		cand=hashlib.pbkdf2_hmac("sha256",pwd.encode("utf-8"),salt.encode("utf-8"),120000).hex()
		return hmac.compare_digest(dk,cand)
	except Exception:
		return False
def _b64_enc(raw:bytes)->str:
	return base64.urlsafe_b64encode(raw).decode("ascii").rstrip("=")
def _b64_dec(txt:str)->bytes:
	pad="="*((4-len(txt)%4)%4)
	return base64.urlsafe_b64decode(txt+pad)
def new_sid(uid:int)->str:
	sid=secrets.token_hex(16)
	db_run("UPDATE users SET active_sid=?,active_at=? WHERE id=?",(sid,time.time(),uid))
	return sid
def clr_sid(uid:int,sid:str="")->None:
	if(sid): db_run("UPDATE users SET active_sid='',active_at=0 WHERE id=? AND active_sid=?",(uid,sid))
	else: db_run("UPDATE users SET active_sid='',active_at=0 WHERE id=?",(uid,))
def make_tok(usr:dict,sid:str,exp_sec:int=86400*7)->str:
	hdr=_b64_enc(json.dumps({"alg":"HS256","typ":"JWT"}).encode("utf-8"))
	pay=_b64_enc(json.dumps({"sub":usr["id"],"sid":sid,"email":usr["email"],"name":usr["name"],"role":usr["role"],"exp":int(time.time())+exp_sec},ensure_ascii=False).encode("utf-8"))
	msg=f"{hdr}.{pay}".encode("ascii")
	sig=_b64_enc(hmac.new(_get_sec(),msg,hashlib.sha256).digest())
	return f"{hdr}.{pay}.{sig}"
def read_tok(tok:str):
	try:
		p1,p2,p3=tok.split(".")
		msg=f"{p1}.{p2}".encode("ascii")
		exp_sig=_b64_enc(hmac.new(_get_sec(),msg,hashlib.sha256).digest())
		if(not hmac.compare_digest(p3,exp_sig)): return None
		pay=json.loads(_b64_dec(p2).decode("utf-8"))
		if(int(pay.get("exp",0))<int(time.time())): return None
		return pay
	except Exception:
		return None
def pub_usr(row:dict)->dict:
	return {
		"id":row["id"],
		"email":row["email"],
		"name":row["name"],
		"phone":row.get("phone",""),
		"role":row["role"],
		"two_fa":bool(row.get("two_fa",0)),
		"login_alert":bool(row.get("login_alert",0)),
		"bound_device_id":str(row.get("bound_device_id") or Def_dev),
	}
def chk_tok(tok:str):
	if(not tok): return None,None,""
	pay=read_tok(tok)
	if(not pay): return None,None,"Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại."
	sid=str(pay.get("sid") or "")
	if(not sid): return None,None,"Phiên đăng nhập không hợp lệ. Vui lòng đăng nhập lại."
	row=db_one("SELECT * FROM users WHERE id=?",(pay["sub"],))
	if(not row): return None,None,"Tài khoản không tồn tại."
	cur_sid=str(row.get("active_sid") or "")
	if(not cur_sid or not hmac.compare_digest(sid,cur_sid)):
		return None,None,"Tài khoản đang được sử dụng trên một thiết bị khác. Phiên hiện tại đã bị đăng xuất."
	usr=pub_usr(row)
	if(pay.get("role") in ("owner","caregiver")): usr["role"]=pay["role"]
	return usr,sid,""
def _ext_tok(req:Request,q_tok:str="")->str:
	hdr=req.headers.get("Authorization","")
	if(hdr.lower().startswith("bearer ")): return hdr[7:].strip()
	return (q_tok or "").strip()
def opt_usr(req:Request,q_tok:str=""):
	usr,_sid,_err=chk_tok(_ext_tok(req,q_tok))
	return usr
def req_usr(req:Request,q_tok:str="")->dict:
	tok=_ext_tok(req,q_tok)
	if(not tok): raise HTTPException(status_code=401,detail="Vui lòng đăng nhập lại")
	usr,_sid,err=chk_tok(tok)
	if(not usr): raise HTTPException(status_code=401,detail=err or "Vui lòng đăng nhập lại")
	return usr
def req_sess(req:Request)->tuple[dict,str]:
	tok=_ext_tok(req)
	if(not tok): raise HTTPException(status_code=401,detail="Vui lòng đăng nhập lại")
	usr,sid,err=chk_tok(tok)
	if(not usr): raise HTTPException(status_code=401,detail=err or "Vui lòng đăng nhập lại")
	return usr,sid
