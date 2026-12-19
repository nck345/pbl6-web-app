# Hướng dẫn Demo BlindNav Care

Backend đang deploy trên Render tại: `https://pbl6-web-app.onrender.com`

## 1. Chuẩn bị trước giờ demo (khoảng 5 phút)

Mở trình duyệt vào đường dẫn kiểm tra sức khỏe server để đánh thức Render Free nếu đang ngủ:

```text
https://pbl6-web-app.onrender.com/api/health
```

Chờ đến khi trang trả về `{"ok": true, ...}`.

## 2. Chạy trên Raspberry Pi 4

Địa chỉ mặc định trong `blind-navigation` đã được cấu hình sẵn là `https://pbl6-web-app.onrender.com` trong `2_edge_device/configs/config.yaml` và `2_edge_device/main.py`, nên trên Pi 4 không cần truyền thêm `--dashboard-url`:

```bash
cd blind-navigation/2_edge_device
git pull origin dev_v2
python3 main.py
```

Nếu đã bật `device_token` trong trang **Thiết bị & Người thân**, truyền thêm `--device-token`:

```bash
python3 main.py --device-token <TOKEN>
```

Nếu muốn trỏ tạm sang backend chạy local hoặc server khác, truyền `--dashboard-url`:

```bash
python3 main.py --dashboard-url http://<IP_MAY_CHU>:8088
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

## 3. Chạy app Flutter (Web hoặc Android)

- Chạy trên Web:
  ```powershell
  cd pbl6-web-app\app
  flutter run -d chrome
  ```
- Hoặc mở trên điện thoại Android đã cài app.
- Ở màn hình đăng nhập, mở mục **Địa chỉ Backend API** và nhập:
  ```text
  https://pbl6-web-app.onrender.com
  ```

Tài khoản mẫu (tự khởi tạo lại mỗi lần Render restart):
- Chủ thiết bị: `owner@blindnav.vn` / `123456`
- Người thân: `caregiver@blindnav.vn` / `123456`
- Hoặc bấm nút **Vào xem nhanh (Chế độ Demo)**.

## 4. Chuyển sang dữ liệu thật từ Pi 4

1. Đăng nhập vào app.
2. Vào tab **Cài đặt**.
3. Đổi **Nguồn dữ liệu** sang **Raspberry Pi 4 thật (Live)**.
4. Bấm **Lưu tất cả cài đặt**.
5. Quay lại **Tổng quan & Camera** để xem hình ảnh thật, khoảng cách siêu âm, nhiệt độ CPU và đàm thoại PTT / TTS.

## 5. Lưu ý khi dùng Render Free

- Render Free sẽ ngủ sau khoảng 15 phút không có truy cập; cần mở `/api/health` trước giờ demo.
- Dữ liệu SQLite sẽ reset về dữ liệu mẫu nếu service restart hoặc redeploy.
- Khi dùng Push-to-Talk trên Web, đảm bảo mở bằng `localhost` hoặc `https://` để trình duyệt cấp quyền micro.
