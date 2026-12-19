import copy
import json
import sqlite3
import threading
import time
from pathlib import Path
import cv2
import numpy as np
Base_dir=Path(__file__).resolve().parent
Data_dir=Base_dir/"data"
Snap_dir=Data_dir/"snapshots"
Db_path=Data_dir/"blindnav.db"
Db_lck=threading.Lock()
def get_con()->sqlite3.Connection:
	Data_dir.mkdir(parents=True,exist_ok=True)
	Snap_dir.mkdir(parents=True,exist_ok=True)
	con=sqlite3.connect(str(Db_path),check_same_thread=False)
	con.row_factory=sqlite3.Row
	return con
def mk_snap(fname:str,title:str,lbl:str,col:tuple[int,int,int],box:tuple[int,int,int,int])->str:
	Snap_dir.mkdir(parents=True,exist_ok=True)
	p=Snap_dir/fname
	if(not p.is_file()):
		frm=np.zeros((320,512,3),dtype=np.uint8)
		frm[:]=(18,12,8)
		cv2.line(frm,(0,175),(512,175),(55,65,75),1)
		cv2.line(frm,(256,175),(30,320),(45,55,65),1)
		cv2.line(frm,(256,175),(482,320),(45,55,65),1)
		x1,y1,x2,y2=box
		cv2.rectangle(frm,(x1,y1),(x2,y2),col,3)
		cv2.rectangle(frm,(x1,max(0,y1-24)),(min(510,x1+215),max(24,y1)),col,-1)
		cv2.putText(frm,lbl,(x1+6,max(17,y1-6)),cv2.FONT_HERSHEY_SIMPLEX,0.5,(255,255,255),1)
		cv2.putText(frm,title,(14,26),cv2.FONT_HERSHEY_SIMPLEX,0.56,(220,235,250),1)
		ok,buf=cv2.imencode(".jpg",frm,[int(cv2.IMWRITE_JPEG_QUALITY),82])
		if(ok): p.write_bytes(buf.tobytes())
	return f"/api/snapshots/{fname}"
def init_db(hash_fn,def_cfg:dict)->None:
	with Db_lck:
		con=get_con()
		try:
			cur=con.cursor()
			cur.executescript("""
CREATE TABLE IF NOT EXISTS meta(k TEXT PRIMARY KEY,v TEXT);
CREATE TABLE IF NOT EXISTS users(id INTEGER PRIMARY KEY AUTOINCREMENT,email TEXT UNIQUE NOT NULL,name TEXT NOT NULL,phone TEXT DEFAULT '',role TEXT NOT NULL DEFAULT 'owner',pwd_hash TEXT NOT NULL,two_fa INTEGER DEFAULT 1,login_alert INTEGER DEFAULT 1,created_at REAL);
CREATE TABLE IF NOT EXISTS otp_codes(email TEXT PRIMARY KEY,code TEXT NOT NULL,exp_at REAL NOT NULL);
CREATE TABLE IF NOT EXISTS devices(device_id TEXT PRIMARY KEY,name TEXT NOT NULL,owner_id INTEGER,pairing_code TEXT UNIQUE,device_token TEXT DEFAULT '',firmware_version TEXT DEFAULT 'v2.3.1',network_label TEXT DEFAULT 'Wi-Fi / 4G',rssi INTEGER DEFAULT -58,last_seen REAL DEFAULT 0,created_at REAL);
CREATE TABLE IF NOT EXISTS invites(code TEXT PRIMARY KEY,device_id TEXT NOT NULL,owner_id INTEGER,permission TEXT NOT NULL,created_at REAL,used_count INTEGER DEFAULT 0);
CREATE TABLE IF NOT EXISTS relatives(id INTEGER PRIMARY KEY AUTOINCREMENT,device_id TEXT NOT NULL,name TEXT NOT NULL,email TEXT NOT NULL,permission TEXT NOT NULL,status TEXT DEFAULT 'Đang theo dõi',created_at REAL);
CREATE TABLE IF NOT EXISTS alerts(id INTEGER PRIMARY KEY AUTOINCREMENT,device_id TEXT NOT NULL,ts_txt TEXT NOT NULL,cls_name TEXT NOT NULL,confidence TEXT NOT NULL,distance_m REAL,severity TEXT NOT NULL,message TEXT NOT NULL,bbox_json TEXT DEFAULT '{}',snapshot_url TEXT DEFAULT '',acked INTEGER DEFAULT 0,created_at REAL);
CREATE TABLE IF NOT EXISTS trips(id INTEGER PRIMARY KEY AUTOINCREMENT,device_id TEXT NOT NULL,time_range TEXT NOT NULL,route TEXT NOT NULL,distance_km REAL NOT NULL,alert_label TEXT NOT NULL,alert_level TEXT NOT NULL,status TEXT NOT NULL,trip_date TEXT NOT NULL);
CREATE TABLE IF NOT EXISTS gallery(id INTEGER PRIMARY KEY AUTOINCREMENT,device_id TEXT NOT NULL,hour_group TEXT NOT NULL,ts_txt TEXT NOT NULL,label TEXT NOT NULL,tag TEXT NOT NULL,snapshot_url TEXT NOT NULL,created_at REAL);
CREATE TABLE IF NOT EXISTS hw_logs(id INTEGER PRIMARY KEY AUTOINCREMENT,device_id TEXT NOT NULL,ts_txt TEXT NOT NULL,part TEXT NOT NULL,metric TEXT NOT NULL,event TEXT NOT NULL,created_at REAL);
CREATE TABLE IF NOT EXISTS sys_logs(id INTEGER PRIMARY KEY AUTOINCREMENT,ts_txt TEXT NOT NULL,source TEXT NOT NULL,level TEXT NOT NULL,message TEXT NOT NULL,created_at REAL);
CREATE TABLE IF NOT EXISTS ota_history(id INTEGER PRIMARY KEY AUTOINCREMENT,device_id TEXT NOT NULL,version TEXT NOT NULL,date_txt TEXT NOT NULL,notes TEXT NOT NULL,status TEXT NOT NULL,created_at REAL);
CREATE TABLE IF NOT EXISTS configs(device_id TEXT PRIMARY KEY,payload_json TEXT NOT NULL,updated_at REAL);
""")
			now=time.time()
			if(not cur.execute("SELECT 1 FROM users WHERE email='owner@blindnav.vn'").fetchone()):
				cur.execute("INSERT INTO users(email,name,phone,role,pwd_hash,two_fa,login_alert,created_at) VALUES(?,?,?,?,?,?,?,?)",("owner@blindnav.vn","Nguyễn Văn A","0905 123 456","owner",hash_fn("123456"),1,1,now))
			if(not cur.execute("SELECT 1 FROM users WHERE email='caregiver@blindnav.vn'").fetchone()):
				cur.execute("INSERT INTO users(email,name,phone,role,pwd_hash,two_fa,login_alert,created_at) VALUES(?,?,?,?,?,?,?,?)",("caregiver@blindnav.vn","Trần Thị B","0905 999 111","caregiver",hash_fn("123456"),0,1,now))
			if(not cur.execute("SELECT 1 FROM users WHERE email='demo@blindnav.vn'").fetchone()):
				cur.execute("INSERT INTO users(email,name,phone,role,pwd_hash,two_fa,login_alert,created_at) VALUES(?,?,?,?,?,?,?,?)",("demo@blindnav.vn","Tài khoản Demo","0900 000 000","owner",hash_fn("123456"),0,0,now))
			owner_row=cur.execute("SELECT id FROM users WHERE email='owner@blindnav.vn'").fetchone()
			oid=owner_row["id"] if owner_row else 1
			if(not cur.execute("SELECT 1 FROM devices WHERE device_id='BlindNav-Pi4-01'").fetchone()):
				cur.execute("INSERT INTO devices(device_id,name,owner_id,pairing_code,device_token,firmware_version,network_label,rssi,last_seen,created_at) VALUES(?,?,?,?,?,?,?,?,?,?)",("BlindNav-Pi4-01","BlindNav-Pi4-01",oid,"PI4-7392-AB","","v2.3.1","4G / Wi-Fi",-58,now,now))
			if(not cur.execute("SELECT 1 FROM invites").fetchone()):
				cur.execute("INSERT INTO invites(code,device_id,owner_id,permission,created_at,used_count) VALUES(?,?,?,?,?,?)",("BNV-8492-XK","BlindNav-Pi4-01",oid,"Xem GPS + Nhận SOS",now,0))
			if(not cur.execute("SELECT 1 FROM relatives").fetchone()):
				cur.executemany("INSERT INTO relatives(device_id,name,email,permission,status,created_at) VALUES(?,?,?,?,?,?)",[
					("BlindNav-Pi4-01","Mẹ (Trần Thị B)","me@family.vn","Toàn quyền (GPS + PTT + SOS)","Đang theo dõi",now),
					("BlindNav-Pi4-01","Anh trai (Nguyễn Văn C)","anh@family.vn","Xem GPS + Nhận SOS","Đang theo dõi",now),
				])
			if(not cur.execute("SELECT 1 FROM alerts").fetchone()):
				s1=mk_snap("seed_car.jpg","AI SNAPSHOT - 06:14:22","O TO 94% | 0.62m",(68,68,239),(120,76,390,260))
				s2=mk_snap("seed_glass.jpg","AI SNAPSHOT - 07:48:09","VAT CAN KINH 88% | 0.78m",(11,158,245),(164,62,354,264))
				s3=mk_snap("seed_person.jpg","AI SNAPSHOT - 06:21:05","NGUOI 91% | 1.12m",(11,158,245),(200,66,324,274))
				cur.executemany("INSERT INTO alerts(device_id,ts_txt,cls_name,confidence,distance_m,severity,message,bbox_json,snapshot_url,acked,created_at) VALUES(?,?,?,?,?,?,?,?,?,?,?)",[
					("BlindNav-Pi4-01","06:14:22","Ô tô","94%",0.62,"dng","Phương tiện cắt ngang rất gần ở làn giữa",json.dumps({"left":0.24,"top":0.22,"width":0.52,"height":0.56}),s1,0,now-1800),
					("BlindNav-Pi4-01","07:48:09","Vật cản kính","88%",0.78,"wrn","HC-SR04 phát hiện vật phẳng trong suốt trước mặt",json.dumps({"left":0.32,"top":0.18,"width":0.38,"height":0.62}),s2,0,now-900),
					("BlindNav-Pi4-01","06:21:05","Người","91%",1.12,"wrn","Người đi bộ tiến lại nhanh ở hướng chính diện",json.dumps({"left":0.40,"top":0.20,"width":0.24,"height":0.64}),s3,0,now-1200),
				])
			if(not cur.execute("SELECT 1 FROM trips").fetchone()):
				cur.executemany("INSERT INTO trips(device_id,time_range,route,distance_km,alert_label,alert_level,status,trip_date) VALUES(?,?,?,?,?,?,?,?)",[
					("BlindNav-Pi4-01","06:10 - 06:28","KTX phía Đông -> Cổng chính DUT",1.42,"2 vật cản","wrn","Hoàn thành","18/12/2026"),
					("BlindNav-Pi4-01","07:45 - 08:02","Tòa A -> Tòa F",0.68,"1 cảnh báo kính","dng","Hoàn thành","18/12/2026"),
				])
			if(not cur.execute("SELECT 1 FROM gallery").fetchone()):
				g1=mk_snap("gal_0752.jpg","CAPTURE - 07:52:10","CUA KINH TOA F",(238,211,34),(140,68,360,260))
				g2=mk_snap("gal_0748.jpg","CAPTURE - 07:48:09","VAT CAN 0.78m",(68,68,239),(164,62,354,264))
				g3=mk_snap("gal_0625.jpg","CAPTURE - 06:25:44","CONG CHINH DUT",(129,185,16),(110,95,400,255))
				g4=mk_snap("gal_0614.jpg","CAPTURE - 06:14:22","O TO CAT NGANG",(68,68,239),(120,76,390,260))
				cur.executemany("INSERT INTO gallery(device_id,hour_group,ts_txt,label,tag,snapshot_url,created_at) VALUES(?,?,?,?,?,?,?)",[
					("BlindNav-Pi4-01","07:00 - 07:59","07:52:10","Cửa kính Tòa F","AI",g1,now-600),
					("BlindNav-Pi4-01","07:00 - 07:59","07:48:09","Vật cản 0.78m","KHẨN",g2,now-900),
					("BlindNav-Pi4-01","06:00 - 06:59","06:25:44","Cổng chính DUT","GPS",g3,now-1500),
					("BlindNav-Pi4-01","06:00 - 06:59","06:14:22","Ô tô cắt ngang","KHẨN",g4,now-1800),
				])
			if(not cur.execute("SELECT 1 FROM hw_logs").fetchone()):
				cur.executemany("INSERT INTO hw_logs(device_id,ts_txt,part,metric,event,created_at) VALUES(?,?,?,?,?,?)",[
					("BlindNav-Pi4-01","08:05:12","Raspberry Pi 4","CPU 54.3°C · RAM 58%","Hoạt động ổn định",now-180),
					("BlindNav-Pi4-01","08:04:50","HC-SR04","2.35 m · 40 Hz","Đo khoảng cách ổn định",now-240),
					("BlindNav-Pi4-01","08:04:30","IMU MPU6050","Pitch +2.4° · Roll -1.1°","Tư thế đứng thẳng",now-300),
				])
			if(not cur.execute("SELECT 1 FROM sys_logs").fetchone()):
				cur.executemany("INSERT INTO sys_logs(ts_txt,source,level,message,created_at) VALUES(?,?,?,?,?)",[
					("08:05:14","AUTH","SYS","BlindNav Commercial Hub v5.0 khởi tạo (SQLite Ready)",now-300),
					("08:05:16","AI_YOLO","INFO","Loaded yolov8n (ncnn, 320x320) - 14.8 FPS",now-240),
					("08:05:19","HC-SR04","INFO","Ultrasonic polling active at 40Hz",now-180),
					("08:05:25","IMU","INFO","IMU calibrated - Fall detection armed",now-120),
				])
			if(not cur.execute("SELECT 1 FROM ota_history").fetchone()):
				cur.executemany("INSERT INTO ota_history(device_id,version,date_txt,notes,status,created_at) VALUES(?,?,?,?,?,?)",[
					("BlindNav-Pi4-01","v2.3.1","12/12/2026","Sửa lỗi ngắt bíp khẩn","Đang chạy",now-500000),
					("BlindNav-Pi4-01","v2.3.0","02/12/2026","Hỗ trợ Push-to-Talk Space","Dự phòng",now-1200000),
				])
			if(not cur.execute("SELECT 1 FROM configs WHERE device_id='BlindNav-Pi4-01'").fetchone()):
				cur.execute("INSERT INTO configs(device_id,payload_json,updated_at) VALUES(?,?,?)",("BlindNav-Pi4-01",json.dumps(copy.deepcopy(def_cfg),ensure_ascii=False),now))
			con.commit()
		finally:
			con.close()
def db_all(sql:str,args:tuple=())->list[dict]:
	with Db_lck:
		con=get_con()
		try:
			Rows=con.execute(sql,args).fetchall()
			return [dict(r) for r in Rows]
		finally:
			con.close()
def db_one(sql:str,args:tuple=()):
	with Db_lck:
		con=get_con()
		try:
			r=con.execute(sql,args).fetchone()
			return dict(r) if r else None
		finally:
			con.close()
def db_run(sql:str,args:tuple=())->int:
	with Db_lck:
		con=get_con()
		try:
			cur=con.execute(sql,args)
			con.commit()
			return int(cur.lastrowid or 0)
		finally:
			con.close()
