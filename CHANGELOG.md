# Changelog

## 2.4.0-beta.1

### Tính năng mới

- **Weekly Planner** — Kéo trên vùng trống trong Week View và Day View để chọn lịch theo bước 15 phút. Có kéo ngược, tự cuộn gần mép, xem trước khoảng giờ, bấm đúp để mở lịch 60 phút và Escape để hủy.
- **Appearance Studio** — Thêm bốn kiểu thẻ lịch Solid, Pastel, Outline và Liquid Glass. Giữ màu danh mục hiện có và lưu kiểu thẻ qua lần khởi động lại.
- **Focus Board trên Windows** — Làm mới thanh công cụ và mặt bảng, thêm tùy chọn vật liệu, màu khung và thư viện 56 sticker. Sticker trang trí có thể đặt, di chuyển, đổi hoặc gỡ riêng trên bảng.
- **Theme** — Thêm hình riêng cho Monochrome, Nord, Matcha, Cyberpunk, Developer, Coffee, Lavender và Midnight Galaxy.
- **Poster và lịch lặp** — Giữ poster cục bộ trong Task Editor và Schedule Editor, ảnh thu nhỏ trên lịch, Today Highlight trên Board, ảnh riêng từng lần lặp và trạng thái hoàn thành độc lập.
- **Cửa sổ Windows** — Dùng Win32 để bắt và giữ chuột trái khi kéo vùng trống của Header. Giữ thao tác resize, các preset và lưu vị trí cửa sổ.

### Xác minh và giới hạn beta

- Đã build Windows x64 Release và mở executable từ gói staging với log khởi động trống. Kiểm tra tập trung đã qua cho kéo lịch 01:00–09:00 có tự cuộn, kéo ngược, Escape, bấm đúp, lưu kiểu thẻ, poster và lịch lặp.
- Kiểm thử chuột thật đã đến bước thả trên cửa sổ Focus Tasks thử nghiệm. Vẫn cần xác minh kéo liên tục và resize trên cả ba widget đóng gói, màn hình với DPI khác nhau, và xung đột giữa kéo sự kiện với chọn khoảng giờ.
- Chưa kiểm tra cài đè thực tế, ký mã, giấy phép phân phối runtime hoặc build Linux/Plasma. Bản beta này chỉ có gói Windows x64 đã kiểm tra nội dung.
- Tệp phân phối là `FocusPlanner-portable-x64.zip` và `FocusPlanner-Setup-x64.exe`. Xem [SHA-256 và chi tiết bàn giao](HANDOFF.md).

## 1.5.1

- Làm mới header, SVG và mức trang trí cho Christmas, New Year và Tết. Standard là mặc định khi chưa lưu lựa chọn.
- Chỉ chạy smoke check, chưa chạy lại toàn bộ regression tests. Build plugin, đóng gói hai widget, smoke LibPlasma và kiểm tra ngày theo mùa đều đạt. Ca QML `Seasonal::test_compactAndIntensity` chưa đạt vì kỳ vọng chuỗi greeting rỗng ở mức Minimal.

## 1.5.0

- Thêm Default, Christmas, New Year và Vietnamese Tết với Automatic/Manual và SVG tự vẽ.
- Hai widget dùng chung tùy chọn theo mùa, cường độ, greeting và hiệu ứng. Light/Dark/Follow System giữ riêng theo instance.
- Xác định ngày tại chỗ qua đồng hồ Qt/Linux và bảng Tết Việt Nam 2024–2035. Giữ schema 2 và các màu category, priority.
- Thêm preview, reset, kiểm thử ngày biên, đổi múi giờ, đồng bộ và ảnh chụp native.

## 1.4.0

- Thêm category động dùng chung, màu, icon, sắp xếp, đổi tên và chuyển task khi xóa.
- Nâng schema 2, ánh xạ các category cũ và phục hồi task được tạo muộn từ KConfig khi xác định được ID.
- Thiết kế lại Schedule Editor với wheel, slider, preset, lịch chọn ngày, All Day Switch và preview.
- Giữ logo PNG trong từng package và mở rộng kiểm thử migration, category, wheel, keyboard và giao dịch đồng thời.

## 1.3.0

- Dùng logo riêng của Focus Tasks và Weekly Calendar trong header và KDE Add Widgets. Mỗi logo được đóng gói cùng widget tương ứng.
- Thêm Weekly Calendar với Week/Day, giờ theo ngày, All Day, Unscheduled, nhiều khung giờ cho cùng một task, kéo dời và resize.
- Cho phép lên lịch từ Focus Tasks và quản lý task từ Calendar. Hai widget đồng bộ qua kho Qt chung và thông báo hệ thống tệp.
- Migration an toàn từ KConfig theo instance, giao dịch xóa cascade, Undo giữ lịch và thay đổi độc lập, lưu phục hồi ngay trước lần ghi mới nhất.
- Cài đặt độc lập hoặc theo cặp, backup khi nâng cấp, gỡ riêng và rollback package.
- Thêm Qt Quick Test cho Calendar, kiểm thử tiến trình song song và LibPlasma harness để xác minh gói thực tế.

## 1.1.0

- Cập nhật giao diện Focus Tasks, mô tả task, progress ring, nhóm thu gọn và ba theme.
