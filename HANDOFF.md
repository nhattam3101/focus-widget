# Focus Planner 2.4.0-beta.1 — Bàn giao Windows x64

## Phạm vi bàn giao

- `windows/main.cpp` xử lý kéo Header qua Win32, giữ các preset kích thước, lưu geometry và hỗ trợ khôi phục vị trí nếu màn hình đã tháo.
- `CalendarView.qml` và `ScheduleEditor.qml` dùng chung luồng kéo tạo lịch trong Week View và Day View. Thẻ lịch có bốn kiểu lưu trong Appearance Studio.
- `windows/Corkboard.qml` và `windows/BoardStickers.js` quản lý Focus Board, tùy chọn vật liệu và khung, cùng 56 sticker PNG/SVG có ID ổn định. Các tài nguyên dựng giao diện nằm trong `assets/corkboard`, `assets/stickers` và `assets/seasons`.
- Shared core và QML giữ dữ liệu schema 3, recurrence, trạng thái hoàn thành theo lần lặp và ghi đè poster theo lần lặp. Giữ mã và tài nguyên chung để tích hợp vào hai Plasmoid. [Kế hoạch Linux 2.4](FOCUS_PLANNER_LINUX_2.4_TASKS.md)

## Kiểm tra đã thực hiện

- Bản Windows Release mở từ `dist/stage` với log khởi động trống. SHA-256 của `planner.json` giữ nguyên khi mở bản mới.
- Kiểm tra cô lập đã qua cho chọn khoảng 01:00–09:00 bằng tự cuộn, kéo ngược ở Day View, Escape không ghi lịch, bấm đúp, lưu và nạp lại bốn kiểu thẻ, trang trí Board riêng với task, và hiển thị Nord.
- Kiểm tra repository đã qua cho poster ghi đè theo lần lặp, ảnh kế thừa, ngoại lệ khi dời lịch, trạng thái Done độc lập và codec WebP.
- Đã xác minh tính toàn vẹn của ZIP và Installer. File thực thi và các QML cập nhật trong gói khớp với bản Release. Bàn giao source dùng kết quả kiểm tra của phiên build 2.4.0-beta.1.

## Chưa xác minh

- Chuỗi giữ và thả chuột đã được quan sát trên Focus Tasks trong bộ thử nghiệm. Kéo liên tục và resize cả ba widget đóng gói, thao tác qua nhiều màn hình có DPI khác nhau, và xung đột giữa kéo sự kiện với chọn khoảng giờ vẫn cần kiểm tra trực tiếp.
- Chưa kiểm tra cài đè thực tế, ký mã hoặc rà soát giấy phép phân phối runtime và artwork. Chưa build Linux/Plasma hoặc chạy full regression suite.
- Check for Updates được dành cho 2.5. Reminders, Monthly Calendar, Archive/History, Google Sync và Linux parity nằm ngoài phạm vi bản beta Windows này.

## Gói phân phối

| Tệp cục bộ | Dung lượng (byte) | SHA-256 |
| --- | ---: | --- |
| `dist/stage/FocusPlanner.exe` | 555096 | `8efa6838429936cf1463c5c9b86b0b889a6cf88bc68bd2e1e77a8ed6ca218564` |
| `dist/FocusPlanner-portable-x64.zip` | 38078809 | `f450902592b5c98bdf49aa65bb18508cef852c442b800037dd542822869009fa` |
| `dist/FocusPlanner-Setup-x64.exe` | 27827230 | `0606298ddbeeaf74367317e7c569b0aedec9365ca4af8da577287d2c899f82d8` |

[Release notes v2.4.0-beta.1](CHANGELOG.md#240-beta1)
