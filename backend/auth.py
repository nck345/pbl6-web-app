import base64
import hashlib
import hmac
import json
import os
import secrets
import time
from fastapi import HTTPException,Request
from backend.db import db_one,db_run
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
def make_tok(usr:dict,exp_sec:int=86400*7)->str:
	hdr=_b64_enc(json.dumps({"alg":"HS256","typ":"JWT"}).encode("utf-8"))
	pay=_b64_enc(json.dumps({"sub":usr["id"],"email":usr["email"],"name":usr["name"],"role":usr["role"],"exp":int(time.time())+exp_sec},ensure_ascii=False).encode("utf-8"))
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
	}
def opt_usr(req:Request):
	hdr=req.headers.get("Authorization","")
	if(not hdr.lower().startswith("bearer ")): return None
	pay=read_tok(hdr[7:].strip())
	if(not pay): return None
	row=db_one("SELECT * FROM users WHERE id=?",(pay["sub"],))
	return pub_usr(row) if row else None
def req_usr(req:Request)->dict:
	usr=opt_usr(req)
	if(not usr): raise HTTPException(status_code=401,detail="Vui lòng đăng nhập lại")
	return usr
