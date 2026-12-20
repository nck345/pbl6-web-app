# Hướng dẫn Demo BlindNav Care

Backend đang deploy trên Render tại: `https://pbl6-web-app.onrender.com`

## 1. Chuẩn bị trước giờ demo

Mở trình duyệt vào đường dẫn kiểm tra server khoảng 5 phút trước khi demo để đánh thức Render Free nếu đang ngủ:

```text
https://pbl6-web-app.onrender.com/api/health
```

Chờ đến khi trang trả về `{"ok": true, ...}`.

## 2. Chạy trên Raspberry Pi 4

Mã nguồn chạy ổn định hiện nằm trên nhánh `feat/web-app` của repo `blind-navigation`, đã sửa lỗi import và khởi tạo `AsyncFaceRecognizer` khi chưa có model nhận diện khuôn mặt. Địa chỉ mặc định đã được đặt sẵn là `https://pbl6-web-app.onrender.com` trong `2_edge_device/configs/config.yaml` và `2_edge_device/main.py`, nên không cần truyền thêm `--dashboard-url`:

```bash
cd blind-navigation
git fetch origin
git checkout feat/web-app
git pull origin feat/web-app
cd 2_edge_device
uv run --active main.py
```

Nếu không dùng `uv`, thay lệnh cuối bằng `python3 main.py`. Nếu chưa có hai file model YuNet và SFace trong `modules/vision_local/models/`, chương trình sẽ bỏ qua nhận diện khuôn mặt và vẫn chạy bình thường.

Khi thấy hai dòng sau là Pi 4 đã nối thành công lên Render:

```text
[EDGE PUSH] Telemetry connected: https://pbl6-web-app.onrender.com/api/edge/telemetry
[AUDIO BRIDGE] ✅ Đã kết nối WebSocket âm thanh tới Backend: wss://pbl6-web-app.onrender.com:443/ws/edge_audio?device_id=BlindNav-Pi4-01
```

Nếu đã bật `device_token` trong trang **Thiết bị & Người thân**, truyền thêm `--device-token`:

```bash
uv run --active main.py --device-token <TOKEN>
```

Nếu muốn trỏ tạm sang backend chạy local hoặc server khác, truyền `--dashboard-url`:

```bash
uv run --active main.py --dashboard-url http://<IP_MAY_CHU>:8088
```

Cấu hình mặc định hiện tại trong `2_edge_device/configs/config.yaml`:

```yaml
dashboard:
  url: "https://pbl6-web-app.onrender.com"
  device_id: "BlindNav-Pi4-01"
  device_token: ""
  push_enabled: true
  telemetry_interval_s: 0.25
  frame_interval_s: 0.15
```

## 3. Chạy app Flutter trên Web hoặc Android

URL mặc định trong `app/lib/data/models/app_models.dart` đã là `https://pbl6-web-app.onrender.com` và tự dùng `wss://` cho WebSocket, nên mở app lên là kết nối thẳng tới backend Render mà không cần nhập tay.

- Chạy trên Web:
  ```powershell
  cd pbl6-web-app\app
  flutter run -d chrome
  ```
- Hoặc mở app trên điện thoại Android. Chỉ cần chỉnh mục **Địa chỉ Backend API** ở màn hình đăng nhập nếu muốn trỏ sang server khác.

Tài khoản mẫu tự khởi tạo lại mỗi lần Render restart:
- Chủ thiết bị: `owner@blindnav.vn` / `123456`
- Người thân: `caregiver@blindnav.vn` / `123456`
- Hoặc bấm nút **Vào xem nhanh (Chế độ Demo)**.

## 4. Theo dõi dữ liệu thật từ Pi 4

Hệ thống đã đặt mặc định **Nguồn dữ liệu** ở chế độ **Raspberry Pi 4 thật (Live)** (`edge_live`), nên sau khi đăng nhập chỉ cần mở **Tổng quan & Camera** để xem hình ảnh thật, khoảng cách siêu âm, nhiệt độ CPU và đàm thoại PTT / TTS.

Nếu muốn test giao diện khi chưa cắm Pi 4, vào tab **Cài đặt**, đổi **Nguồn dữ liệu** sang **Mô phỏng (Simulation)** rồi bấm **Lưu tất cả cài đặt**. Nếu đang dùng cơ sở dữ liệu SQLite cũ đã lưu `simulation`, bạn cũng có thể đổi lại sang **Raspberry Pi 4 thật (Live)** hoặc bấm **Khôi phục mặc định** trong tab **Cài đặt**.

## 5. Lưu ý khi dùng Render Free

- Render Free sẽ ngủ sau khoảng 15 phút không có truy cập; cần mở `/api/health` trước giờ demo.
- Dữ liệu SQLite sẽ reset về dữ liệu mẫu nếu service restart hoặc redeploy.
- Khi dùng Push-to-Talk trên Web, đảm bảo mở bằng `localhost` hoặc `https://` để trình duyệt cấp quyền micro.
