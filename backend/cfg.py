import copy
import json
import time
from backend.db import db_one,db_run
Def_cfg={
	"system":{"device_name":"BlindNav-Pi4-01","log_level":"INFO","mode":"edge_live","network_mode":"auto","reboot_schedule":"off","auto_reconnect":True},
	"edge":{"edge_host":"192.168.1.50","edge_port":8080,"mqtt_enabled":False,"mqtt_host":"localhost","mqtt_port":1883},
	"model":{"name":"yolov8n","backend":"ncnn","precision":"fp32","imgsz":320,"confidence_threshold":0.25,"nms_iou_threshold":0.45},
	"camera":{"frame_width":640,"frame_height":480,"fps":30,"f_x":480.0,"f_y":480.0,"camera_height_m":1.45,"tilt_angle_deg":5.0},
	"ultrasonic":{"trig_pin":23,"echo_pin":24,"beam_angle_deg":30.0,"min_range_m":0.03,"max_range_m":4.0,"poll_rate_hz":40,"emergency_distance_m":1.0},
	"kalman_filter":{"q_accel_noise":0.5,"r_ultrasonic":0.0025,"r_camera":0.09,"gating_threshold":4.0},
	"risk_scoring":{"w_distance":0.40,"w_class":0.30,"w_heading":0.20,"w_ttc":0.10,"ttc_critical_s":2.0},
	"audio":{"language":"vi","rate":200,"speaker_volume":85,"emergency_cooldown_s":0.6,"tts_cooldown_s":2.0,"beep_enabled":True,"ptt_preempt":True},
	"gps":{"home_lat":16.0738,"home_lng":108.1499,"geofence_radius_m":250.0,"geofence_label":"KTX & ĐH Bách Khoa","geofence_enabled":True,"sos_send_gps":True,"trail_limit":120},
	"sos":{"phone_1":"","phone_2":""},
	"device_prefs":{"notify_alerts":True,"sound_alerts":True,"track_location":True},
	"privacy":{"retention_days":30,"alert_cooldown_s":10,"push_web":True,"notify_email_zalo":True,"auto_cleanup":True,"hide_indoor_loc":False},
}
Cur_cfg={}
def mrg_dct(dst:dict,src:dict)->None:
	for k,v in src.items():
		if(isinstance(v,dict) and isinstance(dst.get(k),dict)): mrg_dct(dst[k],v)
		else: dst[k]=copy.deepcopy(v)
def load_cfg(dev_id:str="BlindNav-Pi4-01")->dict:
	cfg=copy.deepcopy(Def_cfg)
	row=db_one("SELECT payload_json FROM configs WHERE device_id=?",(dev_id,))
	if(row and row.get("payload_json")):
		try:
			raw=json.loads(row["payload_json"])
			if(isinstance(raw,dict)): mrg_dct(cfg,raw)
		except Exception:
			pass
	if(dev_id=="BlindNav-Pi4-01"):
		Cur_cfg.clear()
		Cur_cfg.update(copy.deepcopy(cfg))
	return cfg
def val_cfg(cfg:dict)->str:
	mdl=cfg.get("model",{})
	if(mdl.get("name") not in ("yolov8n","yolov9t","yolov12n","yolov26n")): return "Mô hình YOLO không hợp lệ"
	if(mdl.get("backend") not in ("onnx","ncnn")): return "Backend không hợp lệ"
	if(mdl.get("precision") not in ("fp32","int8")): return "Precision không hợp lệ"
	if(int(mdl.get("imgsz",320)) not in (320,640)): return "imgsz phải là 320 hoặc 640"
	if(not (0.01<=float(mdl.get("confidence_threshold",0.25))<=1.0)): return "confidence_threshold ngoài khoảng 0.01..1.0"
	if(not (0.05<=float(mdl.get("nms_iou_threshold",0.45))<=1.0)): return "nms_iou_threshold ngoài khoảng 0.05..1.0"
	us=cfg.get("ultrasonic",{})
	if(not (0.2<=float(us.get("emergency_distance_m",1.0))<=3.5)): return "Ngưỡng khẩn cấp phải từ 0.2m đến 3.5m"
	if(not (5.0<=float(us.get("beam_angle_deg",30.0))<=90.0)): return "Góc chùm sóng ngoài khoảng 5..90"
	rsk=cfg.get("risk_scoring",{})
	w_sum=float(rsk.get("w_distance",0))+float(rsk.get("w_class",0))+float(rsk.get("w_heading",0))+float(rsk.get("w_ttc",0))
	if(w_sum<=0.0 or abs(w_sum-1.0)>0.05): return "Tổng trọng số nguy cơ phải bằng 1.0"
	aud=cfg.get("audio",{})
	if(not (0<=int(aud.get("speaker_volume",85))<=100)): return "Âm lượng loa phải từ 0 đến 100"
	gps=cfg.get("gps",{})
	if(float(gps.get("geofence_radius_m",250.0))<20.0): return "Bán kính vùng an toàn phải >= 20m"
	return ""
def save_cfg(patch:dict,dev_id:str="BlindNav-Pi4-01")->tuple[dict,str]:
	nxt=load_cfg(dev_id)
	mrg_dct(nxt,patch)
	err=val_cfg(nxt)
	if(err): return load_cfg(dev_id),err
	db_run("INSERT OR REPLACE INTO configs(device_id,payload_json,updated_at) VALUES(?,?,?)",(dev_id,json.dumps(nxt,ensure_ascii=False),time.time()))
	if(dev_id=="BlindNav-Pi4-01"):
		Cur_cfg.clear()
		Cur_cfg.update(copy.deepcopy(nxt))
	return copy.deepcopy(nxt),""
def rst_cfg(dev_id:str="BlindNav-Pi4-01")->dict:
	nxt=copy.deepcopy(Def_cfg)
	db_run("INSERT OR REPLACE INTO configs(device_id,payload_json,updated_at) VALUES(?,?,?)",(dev_id,json.dumps(nxt,ensure_ascii=False),time.time()))
	if(dev_id=="BlindNav-Pi4-01"):
		Cur_cfg.clear()
		Cur_cfg.update(copy.deepcopy(nxt))
	return nxt
