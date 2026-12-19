# BlindNav Care (pbl6-web-app)

Ứng dụng giám sát và hỗ trợ người khiếm thị dành cho người thân, tách riêng khỏi thiết bị biên Raspberry Pi 4 (`blind-navigation`). Bao gồm backend FastAPI kèm SQLite và ứng dụng Flutter chạy trên Web và Android.

## Cấu trúc thư mục

- `backend/`: Máy chủ FastAPI cung cấp REST API, SQLite persistence, luồng MJPEG/snapshot, WebSocket telemetry `/ws/tel`, đàm thoại Push-to-Talk `/ws/ptt` và cầu nối thiết bị biên `/ws/edge_audio`.
- `app/`: Mã nguồn Flutter cho Web và Android gồm 8 màn hình theo giao diện BlindNav Care v5, Dark/Light theme, không hiển thị thông tin pin và không dùng nền 3D plexus.
- `Dockerfile`, `render.yaml`, `docker-compose.yml`: Cấu hình đóng gói backend Docker để chạy local hoặc deploy lên Render Free tại `https://pbl6-web-app.onrender.com`.
- `DEMO_GUIDE.md`: Danh sách bước chuẩn bị và lệnh chạy khi demo với Render Free và Raspberry Pi 4.

## Chạy backend FastAPI

```bash
pip install -r backend/requirements.txt
python -m uvicorn backend.app:app --host 0.0.0.0 --port 8088
```

Tài khoản mẫu được khởi tạo sẵn trong SQLite:

- Chủ thiết bị: `owner@blindnav.vn` / `123456`
- Người thân: `caregiver@blindnav.vn` / `123456`
- Chế độ xem nhanh: nút Demo trên màn hình đăng nhập

## Chạy và build ứng dụng Flutter (Web & Android)

```bash
cd app
flutter pub get
flutter run -d chrome
flutter build web --release
flutter build apk --release
```

Nếu thư mục dự án trên Windows chứa dấu tiếng Việt, thêm cờ `--no-tree-shake-icons` khi chạy `flutter build web --release` để tránh lỗi công cụ `font-subset`.

Nếu build Flutter Web vào `app/build/web`, FastAPI sẽ tự động phục vụ giao diện Web tại `http://localhost:8088`.

Trên điện thoại Android thật, mở phần `Địa chỉ Backend API` ở màn hình đăng nhập hoặc `Cài đặt` để trỏ tới IP máy chủ (ví dụ `http://192.168.1.10:8088`). Khi dùng micro Push-to-Talk trên Web từ địa chỉ IP không phải `localhost`, cần truy cập qua HTTPS.

## Kết nối với Raspberry Pi 4 (`blind-navigation`)

Trên Raspberry Pi 4 chỉ cần clone repo `blind-navigation`. Mục `dashboard:` trong `2_edge_device/configs/config.yaml` đã được cấu hình mặc định trỏ tới backend Render:

```yaml
dashboard:
  url: "https://pbl6-web-app.onrender.com"
  device_id: "BlindNav-Pi4-01"
  device_token: ""
  push_enabled: true
  telemetry_interval_s: 0.25
  frame_interval_s: 0.15
```

Trên Pi 4 chỉ cần chạy `python3 main.py`. Nếu muốn trỏ sang backend khác, truyền `--dashboard-url http://<IP_OR_DOMAIN>:8088`.

Thiết bị biên tự động đẩy telemetry lên `POST /api/edge/telemetry`, đẩy ảnh JPEG lên `POST /api/edge/frame` và mở WebSocket `/ws/edge_audio` để nhận lệnh TTS, luồng âm thanh PTT PCM16 16kHz và cấu hình đồng bộ.

Nếu bật xác thực token trong trang `Thiết bị & Người thân`, sao chép token sinh ra vào trường `device_token` trên Raspberry Pi 4 (hoặc truyền `--device-token`).

## Kiểm thử tự động

```bash
pytest backend/tests/test_api.py -v
cd app
flutter analyze
flutter test
```
