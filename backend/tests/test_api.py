import sys
from pathlib import Path
import numpy as np
from fastapi.testclient import TestClient
from starlette.websockets import WebSocketDisconnect
Root_dir=Path(__file__).resolve().parents[2]
if(str(Root_dir) not in sys.path): sys.path.insert(0,str(Root_dir))
from backend.app import app
from backend.cfg import rst_cfg
def _login(cli,email:str="owner@blindnav.vn",pwd:str="123456",role:str="owner")->tuple[str,dict]:
	r=cli.post("/api/auth/login",json={"email":email,"password":pwd,"role":role})
	assert r.status_code==200
	d=r.json()
	return d["token"],{"Authorization":f"Bearer {d['token']}"}
def test_hlt_auth_and_single_sess():
	with TestClient(app) as cli:
		r0=cli.get("/api/health")
		assert r0.status_code==200 and r0.json()["ok"] is True and r0.json()["mode"]=="edge_live"
		tok1,hdr1=_login(cli)
		assert cli.get("/api/auth/me",headers=hdr1).status_code==200
		with cli.websocket_connect(f"/ws/tel?token={tok1}") as ws1:
			assert ws1.receive_json()["type"]=="telemetry"
			tok2,hdr2=_login(cli)
			kick=ws1.receive_json()
			assert kick["type"]=="session_kicked"
		old_me=cli.get("/api/auth/me",headers=hdr1)
		assert old_me.status_code==401
		assert "thiết bị khác" in old_me.json()["detail"].lower()
		assert cli.get("/api/auth/me",headers=hdr2).status_code==200
		r_out=cli.post("/api/auth/logout",headers=hdr2)
		assert r_out.status_code==200
		assert cli.get("/api/auth/me",headers=hdr2).status_code==401
		r3=cli.post("/api/auth/forgot",json={"email":"owner@blindnav.vn"})
		assert r3.status_code==200 and len(r3.json()["demo_otp"])==6
def test_one_pi_isolation_and_no_pair_api():
	with TestClient(app) as cli:
		_t1,hdr1=_login(cli,"owner@blindnav.vn")
		_t2,hdr2=_login(cli,"caregiver@blindnav.vn",role="caregiver")
		d1=cli.get("/api/devices",headers=hdr1).json()
		d2=cli.get("/api/devices",headers=hdr2).json()
		assert d1["device"]["device_id"]=="BlindNav-Pi4-01"
		assert d2["device"]["device_id"]=="BlindNav-Pi4-01"
		assert len(d1["devices"])==1 and len(d2["devices"])==1
		for d in (d1,d2):
			assert "relatives" not in d and "invite" not in d and "invites" not in d
			assert "pairing_code" not in d["device"] and "owner_id" not in d["device"]
		assert cli.post("/api/devices/pair",json={"pairing_code":"PI4-1111-AA"},headers=hdr1).status_code in (404,405)
		assert cli.post("/api/invites",json={},headers=hdr1).status_code in (404,405)
		assert cli.delete("/api/relatives/1",headers=hdr1).status_code in (404,405)
		r_reg=cli.post("/api/auth/register",json={"name":"Nguoi Moi","email":"isolated_user@blindnav.vn","password":"123456","role":"caregiver"})
		assert r_reg.status_code==200
		assert r_reg.json()["user"]["bound_device_id"]=="BlindNav-Pi4-01"
		hdr_new={"Authorization":f"Bearer {r_reg.json()['token']}"}
		cli.put("/api/auth/profile",json={"name":"Nguoi Moi Updated"},headers=hdr_new)
		logs_owner=str(cli.get("/api/logs",headers=hdr1).json()["logs"])
		assert "isolated_user@blindnav.vn" not in logs_owner
		assert "caregiver@blindnav.vn" not in logs_owner
		assert "Nguoi Moi" not in logs_owner
def test_ws_rejects_bad_tok():
	with TestClient(app) as cli:
		try:
			with cli.websocket_connect("/ws/tel?token=bad"):
				assert False
		except WebSocketDisconnect as e:
			assert e.code==4001
		try:
			with cli.websocket_connect("/ws/ptt?token=bad"):
				assert False
		except WebSocketDisconnect as e:
			assert e.code==4001
def test_cfg_no_bat():
	with TestClient(app) as cli:
		_t,hdr=_login(cli)
		try:
			r1=cli.get("/api/config",headers=hdr)
			assert r1.status_code==200
			cfg=r1.json()
			assert cfg["system"]["mode"]=="edge_live"
			assert "battery" not in str(cfg).lower()
			r2=cli.put("/api/config",json={"ultrasonic":{"emergency_distance_m":1.2},"gps":{"geofence_radius_m":300.0}},headers=hdr)
			assert r2.status_code==200 and r2.json()["config"]["ultrasonic"]["emergency_distance_m"]==1.2
			r3=cli.put("/api/config",json={"risk_scoring":{"w_distance":0.9,"w_class":0.9,"w_heading":0.0,"w_ttc":0.0}},headers=hdr)
			assert r3.status_code==400
		finally:
			rst_cfg()
def test_sim_alr_gal_ota():
	with TestClient(app) as cli:
		_t,hdr=_login(cli)
		assert len(cli.get("/api/alerts",headers=hdr).json()["alerts"])==0
		assert len(cli.get("/api/history/trips",headers=hdr).json()["trips"])==0
		assert len(cli.get("/api/history/gallery",headers=hdr).json()["groups"])==0
		assert len(cli.get("/api/history/hardware",headers=hdr).json()["logs"])==0
		try:
			assert cli.put("/api/config",json={"system":{"mode":"simulation"}},headers=hdr).status_code==200
			assert cli.post("/api/scenario",json={"scenario":"fall"},headers=hdr).status_code==400
			assert cli.post("/api/scenario",json={"scenario":"emergency"},headers=hdr).status_code==200
			r1=cli.get("/api/snapshot.jpg",headers=hdr)
			assert r1.status_code==200 and r1.content[:2]==b"\xff\xd8"
			st=cli.get("/api/state",headers=hdr).json()["telemetry"]
			assert st["emergency"] is True and st["fall"] is False and "battery_pct" not in st["system"]
			cli.post("/api/scenario",json={"scenario":"normal"},headers=hdr)
			cap=cli.post("/api/capture",headers=hdr)
			assert cap.status_code==200
			snp=cli.get(cap.json()["snapshot_url"])
			assert snp.status_code==200 and snp.content[:2]==b"\xff\xd8"
			assert len(cli.get("/api/history/gallery",headers=hdr).json()["groups"])>=1
			assert cli.post("/api/ota/run",headers=hdr).json()["ota"]["current"]=="v2.4.0"
			assert cli.post("/api/ota/rollback",headers=hdr).json()["ota"]["current"]=="v2.3.1"
		finally:
			rst_cfg()
def test_sos_contacts_crud_and_isolation():
	with TestClient(app) as cli:
		_t1,h1=_login(cli,"owner@blindnav.vn")
		_t2,h2=_login(cli,"caregiver@blindnav.vn",role="caregiver")
		add=cli.post("/api/sos-contacts",json={"name":"Con trai","phone":"0901234567","relation":"Con"},headers=h1)
		assert add.status_code==200
		cid=add.json()["contact"]["id"]
		assert len(cli.get("/api/sos-contacts",headers=h1).json()["contacts"])==1
		assert len(cli.get("/api/sos-contacts",headers=h2).json()["contacts"])==0
		upd=cli.put(f"/api/sos-contacts/{cid}",json={"name":"Anh trai","phone":"0909888777","relation":"Anh"},headers=h1)
		assert upd.status_code==200 and upd.json()["contact"]["name"]=="Anh trai"
		assert cli.delete(f"/api/sos-contacts/{cid}",headers=h1).status_code==200
		assert len(cli.get("/api/sos-contacts",headers=h1).json()["contacts"])==0
def test_ptt_and_tts():
	with TestClient(app) as cli:
		tok,hdr=_login(cli)
		assert cli.post("/api/tts",json={"text":"Dừng lại có xe"},headers=hdr).status_code==200
		pcm=(np.sin(np.linspace(0,20,1600))*8000).astype(np.int16).tobytes()
		with cli.websocket_connect(f"/ws/ptt?token={tok}") as ws:
			ws.send_text('{"type":"ptt_start"}')
			ws.send_bytes(pcm)
			assert ws.receive_json()["type"]=="vu"
			ws.send_text('{"type":"ptt_stop"}')
			svd=ws.receive_json()
			assert svd["type"]=="ptt_saved" and svd["bytes"]==len(pcm)
		wav=cli.get("/api/ptt/last.wav",headers=hdr)
		assert wav.status_code==200 and wav.content[:4]==b"RIFF"
def test_edg_push_and_tok():
	with TestClient(app) as cli:
		_t,hdr=_login(cli)
		r1=cli.post("/api/edge/telemetry",json={"device_id":"BlindNav-Pi4-01","emergency":True,"ultrasonic":{"distance_m":0.55}})
		assert r1.status_code==200
		r2=cli.post("/api/edge/frame",content=b"\xff\xd8\xff\xe0test\xff\xd9",headers={"content-type":"image/jpeg","X-Device-Id":"BlindNav-Pi4-01"})
		assert r2.status_code==200
		rot=cli.post("/api/devices/BlindNav-Pi4-01/token",headers=hdr).json()
		tok=rot["device_token"]
		try:
			bad=cli.post("/api/edge/telemetry",json={"device_id":"BlindNav-Pi4-01"},headers={"X-Device-Token":"wrong"})
			assert bad.status_code==401
			ok=cli.post("/api/edge/telemetry",json={"device_id":"BlindNav-Pi4-01"},headers={"X-Device-Token":tok})
			assert ok.status_code==200
		finally:
			cli.post("/api/devices/BlindNav-Pi4-01/token",json={"clear":True},headers=hdr)
