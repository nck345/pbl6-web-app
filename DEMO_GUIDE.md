# Hướng dẫn Demo BlindNav Care

Backend đang deploy trên Render tại: `https://pbl6-web-app.onrender.com`

## 1. Chuẩn bị trước giờ demo

Mở trình duyệt vào đường dẫn kiểm tra server khoảng 5 phút trước khi demo để đánh thức Render Free nếu đang ngủ:

```text
https://pbl6-web-app.onrender.com/api/health
```

Chờ đến khi trang trả về `{"ok": true, ...}`.

## 2. Chạy trên Raspberry Pi 4

Mã nguồn chạy ổn định hiện nằm trên nhánh `feat/web-app` của repo `blind-navigation`, đã sửa lỗi import và khởi tạo `AsyncFaceRecognizer`, thêm nút bật/tắt nhận diện tại GPIO 12 (nối nút nhấn giữa BCM GPIO 12 chân vật lý 32 và GND, mặc định khi khởi động là TẮT), chuẩn hóa giọng nói tiếng Việt nữ thống nhất âm lượng và tăng khuếch đại giọng nói qua micro PTT lớn hơn tiếng TTS và tiếng bíp báo động (commit `a315211`). Địa chỉ mặc định đã được đặt sẵn là `https://pbl6-web-app.onrender.com` trong `2_edge_device/configs/config.yaml` và `2_edge_device/main.py`, nên không cần truyền thêm `--dashboard-url`:

```bash
cd blind-navigation
git fetch origin
git checkout feat/web-app
git pull origin feat/web-app
cd 2_edge_device
uv run --active main.py
```

Hoạt động của nút GPIO 12:
- Không còn trạng thái bật/tắt. Khi không bấm nút, thiết bị im lặng phần nhận diện và chỉ phát tiếng bíp báo động khi vật cản ở gần, nhịp bíp tăng nhanh dần kèm cao độ tăng dần khi khoảng cách siêu âm giảm từ 1.0m về 0m.
- Mỗi lần bấm nút: phát ngay `"Bắt đầu nhận diện"`, sau đó đọc các vật thể đang thấy kèm hướng và khoảng cách như `"người bên trái cách 1,5 mét"`, `"ghế bên phải cách 2 mét"`, `"vật cản ở giữa cách 0,8 mét"`. Bấm lại sẽ đọc lại toàn bộ mà không cần chờ vật mới. Nếu không thấy vật cản nào thì đọc `"không thấy vật cản"`.
- Hỗ trợ cả nút nối GND (active-LOW) lẫn nối 3.3V có trở kéo xuống (active-HIGH) và tự fallback `gpiozero` nếu thiếu `RPi.GPIO`. Giọng nói chỉ dùng giọng nữ tiếng Việt rõ ràng (`vi-VN-HoaiMyNeural` qua `edge-tts` chạy trực tiếp trong Python hoặc Piper nếu có model offline), đã bỏ hoàn toàn giọng `espeak` lỗi và lưu cache bền vững tại `~/.cache/pbl6_tts_cache`.

Thứ tự mức âm lượng hiện tại:
- Giọng nói trực tiếp qua micro PTT (`target_rms = 0.62`, AGC thích ứng tối đa 22 lần kèm bộ lọc ồn và limiter chống rè) lớn hơn TTS (`0.34`) và lớn hơn tiếng bíp cảnh báo.

Mẹo cho giọng đọc tiếng Việt rõ nhất trên Pi 4: đảm bảo đã cài `edge-tts` trong môi trường Python đang chạy và `ffmpeg` (`sudo apt install -y ffmpeg`). Hệ thống gọi trực tiếp module `edge_tts` giọng nữ `vi-VN-HoaiMyNeural`, tự thử lại khi mạng chập chờn và lưu cache bền vững tại `~/.cache/pbl6_tts_cache` để phát ngay ở các lần sau. Giọng `espeak` lỗi đã được gỡ bỏ hoàn toàn.

Nếu không dùng `uv`, thay lệnh cuối bằng `python3 main.py`. Nếu chưa có hai file model YuNet và SFace trong `modules/vision_local/models/`, chương trình sẽ bỏ qua nhận diện khuôn mặt và vẫn chạy bình thường.

Khi thấy hai dòng sau là Pi 4 đã nối thành công lên Render:

```text
[EDGE PUSH] Telemetry connected: https://pbl6-web-app.onrender.com/api/edge/telemetry
[AUDIO BRIDGE] ✅ Đã kết nối WebSocket âm thanh tới Backend: wss://pbl6-web-app.onrender.com:443/ws/edge_audio?device_id=BlindNav-Pi4-01
```

Nếu đã bật `device_token` trong mục **Cài đặt**, truyền thêm `--device-token`:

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

URL mặc định trong `app/lib/data/models/app_models.dart` đã là `https://pbl6-web-app.onrender.com` và tự dùng `wss://` cho WebSocket, nên mở app lên là kết nối thẳng tới backend Render mà không cần nhập tay. Giao diện mặc định ở chế độ sáng, dùng bản đồ địa hình Google Maps kèm chấm tròn xanh theo vị trí.

- Chạy trên Web:
  ```powershell
  cd pbl6-web-app\app
  flutter run -d chrome
  ```
- Hoặc mở app trên điện thoại Android (đã hỗ trợ chỉnh mục **Địa chỉ Backend API** ở màn hình đăng nhập nếu muốn trỏ sang server khác).

Hai tài khoản mặc định (mỗi tài khoản chỉ dùng trên 1 thiết bị cùng lúc; nếu mở song song điện thoại và máy tính thì đăng nhập 2 tài khoản khác nhau):
- `owner@blindnav.vn` / `123456`
- `caregiver@blindnav.vn` / `123456`
- Hoặc bấm nút **Vào xem nhanh (Demo)**.

## 4. Theo dõi dữ liệu thật từ Pi 4

Hệ thống đã đặt mặc định **Nguồn dữ liệu** ở chế độ **Raspberry Pi 4 thật (Live)** (`edge_live`), nên sau khi đăng nhập chỉ cần mở **Bảng điều khiển** để xem hình ảnh trực tuyến, khoảng cách siêu âm, nhiệt độ CPU, bản đồ vị trí, danh sách vật cản, đàm thoại PTT / TTS và thanh chỉnh âm lượng loa.

Nếu muốn test giao diện khi chưa cắm Pi 4, vào mục **Cài đặt**, đổi **Nguồn dữ liệu** sang **Mô phỏng (Simulation)** rồi bấm **Lưu cài đặt**.

## 5. Lưu ý khi dùng Render Free

- Render Free sẽ ngủ sau khoảng 15 phút không có truy cập; cần mở `/api/health` trước giờ demo.
- Dữ liệu SQLite sẽ reset về trạng thái sạch nếu service restart hoặc redeploy.
- Khi dùng Push-to-Talk trên Web, đảm bảo mở bằng `localhost` hoặc `https://` để trình duyệt cấp quyền micro.
