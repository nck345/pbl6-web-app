import copy
import json
import sqlite3
import threading
import time
from pathlib import Path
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
def init_db(hash_fn,def_cfg:dict)->None:
	with Db_lck:
		con=get_con()
		try:
			cur=con.cursor()
			cur.executescript("""
CREATE TABLE IF NOT EXISTS meta(k TEXT PRIMARY KEY,v TEXT);
CREATE TABLE IF NOT EXISTS users(id INTEGER PRIMARY KEY AUTOINCREMENT,email TEXT UNIQUE NOT NULL,name TEXT NOT NULL,phone TEXT DEFAULT '',role TEXT NOT NULL DEFAULT 'owner',pwd_hash TEXT NOT NULL,two_fa INTEGER DEFAULT 1,login_alert INTEGER DEFAULT 1,bound_device_id TEXT NOT NULL DEFAULT 'BlindNav-Pi4-01',active_sid TEXT DEFAULT '',active_at REAL DEFAULT 0,created_at REAL);
CREATE TABLE IF NOT EXISTS otp_codes(email TEXT PRIMARY KEY,code TEXT NOT NULL,exp_at REAL NOT NULL);
CREATE TABLE IF NOT EXISTS devices(device_id TEXT PRIMARY KEY,name TEXT NOT NULL,owner_id INTEGER,pairing_code TEXT UNIQUE,device_token TEXT DEFAULT '',firmware_version TEXT DEFAULT 'v2.3.1',network_label TEXT DEFAULT 'Wi-Fi / 4G',rssi INTEGER DEFAULT -58,last_seen REAL DEFAULT 0,created_at REAL);
CREATE TABLE IF NOT EXISTS alerts(id INTEGER PRIMARY KEY AUTOINCREMENT,device_id TEXT NOT NULL,ts_txt TEXT NOT NULL,cls_name TEXT NOT NULL,confidence TEXT NOT NULL,distance_m REAL,severity TEXT NOT NULL,message TEXT NOT NULL,bbox_json TEXT DEFAULT '{}',snapshot_url TEXT DEFAULT '',acked INTEGER DEFAULT 0,created_at REAL);
CREATE TABLE IF NOT EXISTS trips(id INTEGER PRIMARY KEY AUTOINCREMENT,device_id TEXT NOT NULL,time_range TEXT NOT NULL,route TEXT NOT NULL,distance_km REAL NOT NULL,alert_label TEXT NOT NULL,alert_level TEXT NOT NULL,status TEXT NOT NULL,trip_date TEXT NOT NULL);
CREATE TABLE IF NOT EXISTS gallery(id INTEGER PRIMARY KEY AUTOINCREMENT,device_id TEXT NOT NULL,hour_group TEXT NOT NULL,ts_txt TEXT NOT NULL,label TEXT NOT NULL,tag TEXT NOT NULL,snapshot_url TEXT NOT NULL,created_at REAL);
CREATE TABLE IF NOT EXISTS hw_logs(id INTEGER PRIMARY KEY AUTOINCREMENT,device_id TEXT NOT NULL,ts_txt TEXT NOT NULL,part TEXT NOT NULL,metric TEXT NOT NULL,event TEXT NOT NULL,created_at REAL);
CREATE TABLE IF NOT EXISTS sys_logs(id INTEGER PRIMARY KEY AUTOINCREMENT,ts_txt TEXT NOT NULL,source TEXT NOT NULL,level TEXT NOT NULL,message TEXT NOT NULL,user_id INTEGER,created_at REAL);
CREATE TABLE IF NOT EXISTS ota_history(id INTEGER PRIMARY KEY AUTOINCREMENT,device_id TEXT NOT NULL,version TEXT NOT NULL,date_txt TEXT NOT NULL,notes TEXT NOT NULL,status TEXT NOT NULL,created_at REAL);
CREATE TABLE IF NOT EXISTS configs(device_id TEXT PRIMARY KEY,payload_json TEXT NOT NULL,updated_at REAL);
CREATE TABLE IF NOT EXISTS sos_contacts(id INTEGER PRIMARY KEY AUTOINCREMENT,user_id INTEGER NOT NULL,name TEXT NOT NULL,phone TEXT NOT NULL,relation TEXT DEFAULT '',created_at REAL);
""")
			u_cols={r["name"] for r in cur.execute("PRAGMA table_info(users)").fetchall()}
			if("bound_device_id" not in u_cols): cur.execute("ALTER TABLE users ADD COLUMN bound_device_id TEXT NOT NULL DEFAULT 'BlindNav-Pi4-01'")
			if("active_sid" not in u_cols): cur.execute("ALTER TABLE users ADD COLUMN active_sid TEXT DEFAULT ''")
			if("active_at" not in u_cols): cur.execute("ALTER TABLE users ADD COLUMN active_at REAL DEFAULT 0")
			l_cols={r["name"] for r in cur.execute("PRAGMA table_info(sys_logs)").fetchall()}
			if("user_id" not in l_cols): cur.execute("ALTER TABLE sys_logs ADD COLUMN user_id INTEGER")
			cur.execute("DROP TABLE IF EXISTS invites")
			cur.execute("DROP TABLE IF EXISTS relatives")
			cur.execute("DELETE FROM alerts WHERE snapshot_url LIKE '/api/snapshots/seed_%'")
			cur.execute("DELETE FROM gallery WHERE snapshot_url LIKE '/api/snapshots/gal_%'")
			cur.execute("DELETE FROM trips WHERE route IN ('KTX phía Đông -> Cổng chính DUT','Tòa A -> Tòa F')")
			cur.execute("DELETE FROM hw_logs WHERE metric IN ('CPU 54.3°C · RAM 58%','2.35 m · 40 Hz','Pitch +2.4° · Roll -1.1°')")
			cur.execute("DELETE FROM sys_logs WHERE message IN ('BlindNav Commercial Hub v5.0 khởi tạo (SQLite Ready)','Loaded yolov8n (ncnn, 320x320) - 14.8 FPS','Ultrasonic polling active at 40Hz','IMU calibrated - Fall detection armed')")
			cur.execute("DELETE FROM ota_history WHERE notes IN ('Sửa lỗi ngắt bíp khẩn','Hỗ trợ Push-to-Talk Space')")
			for pat in ("seed_*.jpg","gal_*.jpg"):
				for fp in Snap_dir.glob(pat):
					try:
						fp.unlink()
					except Exception:
						pass
			now=time.time()
			if(not cur.execute("SELECT 1 FROM users WHERE email='owner@blindnav.vn'").fetchone()):
				cur.execute("INSERT INTO users(email,name,phone,role,pwd_hash,two_fa,login_alert,bound_device_id,active_sid,active_at,created_at) VALUES(?,?,?,?,?,?,?,?,?,?,?)",("owner@blindnav.vn","Nguyễn Văn A","0905 123 456","owner",hash_fn("123456"),1,1,"BlindNav-Pi4-01","",0,now))
			if(not cur.execute("SELECT 1 FROM users WHERE email='caregiver@blindnav.vn'").fetchone()):
				cur.execute("INSERT INTO users(email,name,phone,role,pwd_hash,two_fa,login_alert,bound_device_id,active_sid,active_at,created_at) VALUES(?,?,?,?,?,?,?,?,?,?,?)",("caregiver@blindnav.vn","Trần Thị B","0905 999 111","caregiver",hash_fn("123456"),0,1,"BlindNav-Pi4-01","",0,now))
			if(not cur.execute("SELECT 1 FROM users WHERE email='demo@blindnav.vn'").fetchone()):
				cur.execute("INSERT INTO users(email,name,phone,role,pwd_hash,two_fa,login_alert,bound_device_id,active_sid,active_at,created_at) VALUES(?,?,?,?,?,?,?,?,?,?,?)",("demo@blindnav.vn","Tài khoản Demo","0900 000 000","owner",hash_fn("123456"),0,0,"BlindNav-Pi4-01","",0,now))
			if(not cur.execute("SELECT 1 FROM devices WHERE device_id='BlindNav-Pi4-01'").fetchone()):
				cur.execute("INSERT INTO devices(device_id,name,owner_id,pairing_code,device_token,firmware_version,network_label,rssi,last_seen,created_at) VALUES(?,?,?,?,?,?,?,?,?,?)",("BlindNav-Pi4-01","BlindNav-Pi4-01",0,"","","v2.3.1","4G / Wi-Fi",-58,0,now))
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
