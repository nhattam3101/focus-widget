# Changelog

## 2.2.0

- Appearance Studio với 20 theme cục bộ, Gallery, bản xem trước và các override tự động trên theme nền.
- Weekly Planner có Go to date dùng cùng lịch tháng với Schedule Editor.

## 2.1.0 cho KDE Plasma

- Đồng bộ Schedule Editor và lịch lặp từ nhánh Windows 2.1 beta. Nâng kho dùng chung lên schema 3 với backup schema 2.
- Thêm tạo, sửa, hoàn thành và xóa task trực tiếp từ Unscheduled của Weekly Planner. Task đã hoàn thành vẫn xuất hiện nếu chưa có lịch.
- Dùng bộ điều khiển và token giao diện chung. Tăng không gian danh sách ở kích thước nhỏ và giữ các tùy chọn giao diện của từng applet Plasma.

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
