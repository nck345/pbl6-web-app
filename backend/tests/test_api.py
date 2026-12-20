import sys
from pathlib import Path
import numpy as np
from fastapi.testclient import TestClient
Root_dir=Path(__file__).resolve().parents[2]
if(str(Root_dir) not in sys.path): sys.path.insert(0,str(Root_dir))
from backend.app import app
from backend.cfg import rst_cfg
def test_hlt_and_auth():
	with TestClient(app) as cli:
		r0=cli.get("/api/health")
		assert r0.status_code==200 and r0.json()["ok"] is True and r0.json()["mode"]=="edge_live"
		r1=cli.post("/api/auth/login",json={"email":"owner@blindnav.vn","password":"123456","role":"owner"})
		assert r1.status_code==200
		tok=r1.json()["token"]
		r2=cli.get("/api/auth/me",headers={"Authorization":f"Bearer {tok}"})
		assert r2.status_code==200 and r2.json()["user"]["email"]=="owner@blindnav.vn"
		r3=cli.post("/api/auth/forgot",json={"email":"owner@blindnav.vn"})
		assert r3.status_code==200 and len(r3.json()["demo_otp"])==6
def test_cfg_no_bat():
	with TestClient(app) as cli:
		try:
			r1=cli.get("/api/config")
			assert r1.status_code==200
			cfg=r1.json()
			assert cfg["system"]["mode"]=="edge_live"
			assert "battery" not in str(cfg).lower()
			r2=cli.put("/api/config",json={"ultrasonic":{"emergency_distance_m":1.2},"gps":{"geofence_radius_m":300.0}})
			assert r2.status_code==200 and r2.json()["config"]["ultrasonic"]["emergency_distance_m"]==1.2
			r3=cli.put("/api/config",json={"risk_scoring":{"w_distance":0.9,"w_class":0.9,"w_heading":0.0,"w_ttc":0.0}})
			assert r3.status_code==400
		finally:
			rst_cfg()
def test_sim_alr_gal_ota():
	with TestClient(app) as cli:
		try:
			assert cli.put("/api/config",json={"system":{"mode":"simulation"}}).status_code==200
			assert cli.post("/api/scenario",json={"scenario":"fall"}).status_code==200
			r1=cli.get("/api/snapshot.jpg")
			assert r1.status_code==200 and r1.content[:2]==b"\xff\xd8"
			st=cli.get("/api/state").json()["telemetry"]
			assert st["fall"] is True and "battery_pct" not in st["system"]
			cli.post("/api/scenario",json={"scenario":"normal"})
			cap=cli.post("/api/capture")
			assert cap.status_code==200
			snp=cli.get(cap.json()["snapshot_url"])
			assert snp.status_code==200 and snp.content[:2]==b"\xff\xd8"
			assert len(cli.get("/api/alerts").json()["alerts"])>=1
			assert len(cli.get("/api/history/trips").json()["trips"])>=1
			assert len(cli.get("/api/history/gallery").json()["groups"])>=1
			assert cli.post("/api/ota/run").json()["ota"]["current"]=="v2.4.0"
			assert cli.post("/api/ota/rollback").json()["ota"]["current"]=="v2.3.1"
		finally:
			rst_cfg()
def test_ptt_and_tts():
	with TestClient(app) as cli:
		assert cli.post("/api/tts",json={"text":"Dừng lại có xe"}).status_code==200
		pcm=(np.sin(np.linspace(0,20,1600))*8000).astype(np.int16).tobytes()
		with cli.websocket_connect("/ws/ptt") as ws:
			ws.send_text('{"type":"ptt_start"}')
			ws.send_bytes(pcm)
			assert ws.receive_json()["type"]=="vu"
			ws.send_text('{"type":"ptt_stop"}')
			svd=ws.receive_json()
			assert svd["type"]=="ptt_saved" and svd["bytes"]==len(pcm)
		wav=cli.get("/api/ptt/last.wav")
		assert wav.status_code==200 and wav.content[:4]==b"RIFF"
def test_edg_push_and_tok():
	with TestClient(app) as cli:
		r1=cli.post("/api/edge/telemetry",json={"device_id":"BlindNav-Pi4-01","emergency":True,"ultrasonic":{"distance_m":0.55}})
		assert r1.status_code==200
		r2=cli.post("/api/edge/frame",content=b"\xff\xd8\xff\xe0test\xff\xd9",headers={"content-type":"image/jpeg","X-Device-Id":"BlindNav-Pi4-01"})
		assert r2.status_code==200
		rot=cli.post("/api/devices/BlindNav-Pi4-01/token").json()
		tok=rot["device_token"]
		try:
			bad=cli.post("/api/edge/telemetry",json={"device_id":"BlindNav-Pi4-01"},headers={"X-Device-Token":"wrong"})
			assert bad.status_code==401
			ok=cli.post("/api/edge/telemetry",json={"device_id":"BlindNav-Pi4-01"},headers={"X-Device-Token":tok})
			assert ok.status_code==200
		finally:
			cli.post("/api/devices/BlindNav-Pi4-01/token",json={"clear":True})
def test_ws_tel_and_inv():
	with TestClient(app) as cli:
		with cli.websocket_connect("/ws/tel") as ws:
			msg=ws.receive_json()
			assert msg["type"]=="telemetry" and "gps" in msg["data"]
		inv=cli.post("/api/invites",json={"permission":"Toàn quyền (GPS + PTT + SOS)"})
		assert inv.status_code==200 and inv.json()["code"].startswith("BNV-")
