import 'package:flutter/foundation.dart';
String def_url(){
	if(kIsWeb){
		final u=Uri.base;
		if(u.host.isNotEmpty&&u.scheme.startsWith('http')&&u.port==8088) return u.origin;
		if(u.host.isNotEmpty&&u.scheme.startsWith('http')&&u.port!=0&&!u.host.contains('localhost')&&u.host!='127.0.0.1') return u.origin;
		return 'http://127.0.0.1:8088';
	}
	return 'http://10.0.2.2:8088';
}
class UserMod{
	final int id;
	final String email;
	final String name;
	final String phone;
	final String role;
	final bool twoFa;
	final bool loginAlert;
	const UserMod({required this.id,required this.email,required this.name,required this.phone,required this.role,required this.twoFa,required this.loginAlert});
	factory UserMod.fromJson(Map<String,dynamic> j)=>UserMod(
		id:(j['id']??0) as int,
		email:'${j['email']??''}',
		name:'${j['name']??''}',
		phone:'${j['phone']??''}',
		role:'${j['role']??'owner'}',
		twoFa:j['two_fa']==true||j['two_fa']==1,
		loginAlert:j['login_alert']==true||j['login_alert']==1,
	);
}
class ObsMod{
	final int trackId;
	final String className;
	final String lane;
	final double distanceM;
	final double riskScore;
	final bool isEmergency;
	final double? lat;
	final double? lng;
	const ObsMod({required this.trackId,required this.className,required this.lane,required this.distanceM,required this.riskScore,required this.isEmergency,this.lat,this.lng});
	factory ObsMod.fromJson(Map<String,dynamic> j)=>ObsMod(
		trackId:(j['track_id']??0) as int,
		className:'${j['class_name']??'vật cản'}',
		lane:'${j['lane']??'center'}',
		distanceM:_dbl(j['distance_m'])??0,
		riskScore:_dbl(j['risk_score'])??0,
		isEmergency:j['is_emergency']==true,
		lat:_dbl(j['lat']),
		lng:_dbl(j['lng']),
	);
	String get viName{
		const m={'Person':'Người','person':'Người','Car':'Ô tô','car':'Ô tô','Motorcycle':'Xe máy','motorcycle':'Xe máy','Stairs':'Cầu thang','stairs':'Cầu thang','Chair':'Ghế','chair':'Ghế','Electrical Pole':'Cột điện','Bike':'Xe đạp','vật cản':'Vật cản kính'};
		return m[className]??className;
	}
	String get viLane=>lane=='left'?'Trái':(lane=='right'?'Phải':'Giữa');
}
class TelMod{
	final bool connected;
	final String mode;
	final String deviceName;
	final bool emergency;
	final bool geofenceBreach;
	final bool fall;
	final bool camOk;
	final String camErr;
	final bool usOk;
	final double? usDist;
	final double usThr;
	final String usStatus;
	final bool imuOk;
	final double? pitch;
	final double? roll;
	final double? yaw;
	final bool gpsOk;
	final double? lat;
	final double? lng;
	final double homeLat;
	final double homeLng;
	final double geofenceRad;
	final double? heading;
	final double? speedMps;
	final double? homeDist;
	final int sats;
	final double? hdop;
	final List<List<double>> trail;
	final double? cpuTemp;
	final double fps;
	final String modelName;
	final int imgSz;
	final List<ObsMod> obstacles;
	const TelMod({required this.connected,required this.mode,required this.deviceName,required this.emergency,required this.geofenceBreach,required this.fall,required this.camOk,required this.camErr,required this.usOk,this.usDist,required this.usThr,required this.usStatus,required this.imuOk,this.pitch,this.roll,this.yaw,required this.gpsOk,this.lat,this.lng,required this.homeLat,required this.homeLng,required this.geofenceRad,this.heading,this.speedMps,this.homeDist,required this.sats,this.hdop,required this.trail,this.cpuTemp,required this.fps,required this.modelName,required this.imgSz,required this.obstacles});
	factory TelMod.empty()=>const TelMod(connected:false,mode:'simulation',deviceName:'BlindNav-Pi4-01',emergency:false,geofenceBreach:false,fall:false,camOk:false,camErr:'Đang kết nối...',usOk:false,usThr:1.0,usStatus:'disconnected',imuOk:false,gpsOk:false,homeLat:16.0738,homeLng:108.1499,geofenceRad:250,sats:0,trail:[],fps:0,modelName:'yolov8n',imgSz:320,obstacles:[]);
	factory TelMod.fromJson(Map<String,dynamic> j){
		final us=_map(j['ultrasonic']);
		final imu=_map(j['imu']);
		final gps=_map(j['gps']);
		final sys=_map(j['system']);
		final cam=_map(j['camera']);
		final mdl=_map(j['model']);
		final tr=<List<double>>[];
		final rawTr=gps['trail'];
		if(rawTr is List){
			for(final p in rawTr){
				if(p is List&&p.length>=2){
					final a=_dbl(p[0]);
					final b=_dbl(p[1]);
					if(a!=null&&b!=null) tr.add([a,b]);
				}
			}
		}
		final obs=<ObsMod>[];
		final rawObs=j['obstacles'];
		if(rawObs is List){
			for(final o in rawObs){
				if(o is Map) obs.add(ObsMod.fromJson(Map<String,dynamic>.from(o)));
			}
		}
		return TelMod(
			connected:j['connected']==true,
			mode:'${j['mode']??'simulation'}',
			deviceName:'${j['device_name']??'BlindNav-Pi4-01'}',
			emergency:j['emergency']==true,
			geofenceBreach:j['geofence_breach']==true,
			fall:j['fall']==true,
			camOk:cam['connected']!=false,
			camErr:'${cam['error']??''}',
			usOk:us['connected']!=false&&us['distance_m']!=null,
			usDist:_dbl(us['distance_m']),
			usThr:_dbl(us['emergency_distance_m'])??1.0,
			usStatus:'${us['status']??'safe'}',
			imuOk:imu['connected']==true||imu['pitch']!=null,
			pitch:_dbl(imu['pitch']),
			roll:_dbl(imu['roll']),
			yaw:_dbl(imu['yaw']),
			gpsOk:gps['connected']!=false&&gps['lat']!=null&&gps['lng']!=null,
			lat:_dbl(gps['lat']),
			lng:_dbl(gps['lng']),
			homeLat:_dbl(gps['home_lat'])??16.0738,
			homeLng:_dbl(gps['home_lng'])??108.1499,
			geofenceRad:_dbl(gps['geofence_radius_m'])??250.0,
			heading:_dbl(gps['heading_deg']),
			speedMps:_dbl(gps['speed_mps']),
			homeDist:_dbl(gps['home_distance_m']),
			sats:((gps['satellites']??0) as num).toInt(),
			hdop:_dbl(gps['hdop']),
			trail:tr,
			cpuTemp:_dbl(sys['cpu_temp_c']),
			fps:_dbl(sys['fps'])??0,
			modelName:'${mdl['name']??'yolov8n'}',
			imgSz:((mdl['imgsz']??320) as num).toInt(),
			obstacles:obs,
		);
	}
}
class AlrMod{
	final int id;
	final String ts;
	final String clsName;
	final String conf;
	final double? dist;
	final String severity;
	final String message;
	final Map<String,double> bbox;
	final String snapUrl;
	final bool acked;
	const AlrMod({required this.id,required this.ts,required this.clsName,required this.conf,this.dist,required this.severity,required this.message,required this.bbox,required this.snapUrl,required this.acked});
	factory AlrMod.fromJson(Map<String,dynamic> j){
		final bx=<String,double>{};
		final raw=j['bbox'];
		if(raw is Map){
			raw.forEach((k,v){
				final d=_dbl(v);
				if(d!=null) bx['$k']=d;
			});
		}
		return AlrMod(
			id:((j['id']??0) as num).toInt(),
			ts:'${j['ts_txt']??''}',
			clsName:'${j['cls_name']??''}',
			conf:'${j['confidence']??''}',
			dist:_dbl(j['distance_m']),
			severity:'${j['severity']??'wrn'}',
			message:'${j['message']??''}',
			bbox:bx,
			snapUrl:'${j['snapshot_url']??''}',
			acked:j['acked']==true||j['acked']==1,
		);
	}
}
class DevMod{
	final String deviceId;
	final String name;
	final String pairingCode;
	final String firmware;
	final String netLabel;
	final int rssi;
	final bool online;
	final bool hasToken;
	final int lastSeenS;
	const DevMod({required this.deviceId,required this.name,required this.pairingCode,required this.firmware,required this.netLabel,required this.rssi,required this.online,required this.hasToken,required this.lastSeenS});
	factory DevMod.fromJson(Map<String,dynamic> j)=>DevMod(
		deviceId:'${j['device_id']??''}',
		name:'${j['name']??''}',
		pairingCode:'${j['pairing_code']??''}',
		firmware:'${j['firmware_version']??'v2.3.1'}',
		netLabel:'${j['network_label']??'Wi-Fi / 4G'}',
		rssi:((j['rssi']??-58) as num).toInt(),
		online:j['online']==true,
		hasToken:j['has_token']==true,
		lastSeenS:((j['last_seen_s']??0) as num).toInt(),
	);
}
class RelMod{
	final int id;
	final String name;
	final String email;
	final String perm;
	final String status;
	const RelMod({required this.id,required this.name,required this.email,required this.perm,required this.status});
	factory RelMod.fromJson(Map<String,dynamic> j)=>RelMod(
		id:((j['id']??0) as num).toInt(),
		name:'${j['name']??''}',
		email:'${j['email']??''}',
		perm:'${j['permission']??''}',
		status:'${j['status']??''}',
	);
}
class LogMod{
	final String ts;
	final String src;
	final String lv;
	final String msg;
	const LogMod({required this.ts,required this.src,required this.lv,required this.msg});
	factory LogMod.fromJson(Map<String,dynamic> j)=>LogMod(
		ts:'${j['ts']??j['ts_txt']??''}',
		src:'${j['src']??j['source']??''}',
		lv:'${j['lv']??j['level']??'INFO'}',
		msg:'${j['msg']??j['message']??''}',
	);
}
class OtaMod{
	final String current;
	final String latest;
	final String size;
	final String sha256;
	final String status;
	final int pct;
	final int step;
	const OtaMod({required this.current,required this.latest,required this.size,required this.sha256,required this.status,required this.pct,required this.step});
	factory OtaMod.fromJson(Map<String,dynamic> j)=>OtaMod(
		current:'${j['current']??'v2.3.1'}',
		latest:'${j['latest']??'v2.4.0'}',
		size:'${j['size']??'18.4 MB'}',
		sha256:'${j['sha256']??''}',
		status:'${j['status']??''}',
		pct:((j['pct']??0) as num).toInt(),
		step:((j['step']??0) as num).toInt(),
	);
}
Map<String,dynamic> _map(dynamic v)=>v is Map?Map<String,dynamic>.from(v):<String,dynamic>{};
double? _dbl(dynamic v){
	if(v==null) return null;
	if(v is num) return v.toDouble();
	return double.tryParse('$v');
}
