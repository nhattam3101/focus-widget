# Focus Planner 1.5.0

## Phạm vi

Hai Plasmoid cho KDE Plasma 6 dùng một kho dữ liệu cục bộ có phiên bản. Focus Tasks giữ ID `io.github.nhattam3101.focustasks`. Weekly Calendar dùng `io.github.nhattam3101.weeklycalendar`. Mỗi widget có kích thước và theme theo instance. Các thay đổi được đồng bộ tự động giữa các instance và khi widget được tải lại.

## Mô hình và thao tác

| Đối tượng | Trường và hành vi |
| --- | --- |
| Task | ID, title, description, categoryId, priority, status, dueDate, createdAt, updatedAt, completedAt, sortOrder |
| Schedule | ID, taskId, startDateTime, endDateTime, isAllDay, createdAt, updatedAt |
| Category | ID, name, color, icon, sortOrder, isDefault, createdAt, updatedAt. Task tham chiếu ID. |
| Quan hệ | Một task có từ 0 đến nhiều schedule. Tạo task và lịch cùng lúc, hoặc xóa task và lịch, là một giao dịch. |

Title phải có nội dung. Deadline là ngày hạn riêng. Schedule có giờ dùng UTC khi lưu và giờ địa phương khi hiển thị. All Day dùng ngày ISO, với ngày kết thúc loại trừ. End phải sau start. Kho dữ liệu chấp nhận lịch trong quá khứ và lịch chồng giờ, với các cột con khi chồng giờ. Lịch đã qua vẫn xem được. Done chỉ thay đổi khi người dùng thực hiện thao tác trạng thái. Progress đếm task, mỗi ID một lần.

Unscheduled hiển thị task chưa Done và chưa có lịch nào. Bỏ lịch cuối cùng đưa task đang hoạt động trở về danh sách này. Xóa task xóa các lịch liên quan. Clear Completed xác nhận số task và chỉ áp dụng cho những task còn ở Done trong tập đã xác nhận. Remove All xác nhận tập ID ở thời điểm mở hộp thoại. Undo có hiệu lực 10 giây, khôi phục các task cùng lịch nếu ID chưa tồn tại, hoặc trả lại trạng thái do Complete All thay đổi nếu trạng thái đó chưa bị sửa lần nữa.

## Giao diện

Focus Tasks giữ QML hiện có, bổ sung dòng tóm tắt và menu quản lý lịch. Calendar cung cấp chọn ngày, Week/Day, 24 giờ, All Day, Unscheduled thu gọn, hiển thị giờ hiện tại và menu theo sự kiện. Lịch có giờ cho phép kéo dời và kéo hai mép. Week View hiển thị bảy cột khi chiều rộng đạt 600 px logic. Day View sử dụng cùng khung giờ với một cột. Light, Dark và Follow System được áp dụng riêng theo instance.

### Logo widget

- Weekly Calendar dùng `assets/calendar.png`. Focus Tasks dùng `assets/sticky-note.png`. Mỗi plasmoid đóng gói một bản PNG nguyên gốc và dùng bản đó cho header và metadata của KDE Add Widgets.
- Header hiển thị ảnh ở 32 × 32 px logic, giữ tỷ lệ và màu gốc trên Light, Dark và HiDPI. Đường dẫn ảnh được phân giải trong gói cài đặt.
- Quyền phân phối công khai đang chờ xác nhận. `calendar.png` trùng byte với PNG trên CDN Flaticon, mã `10317127`. Điều khoản Flaticon có giới hạn về nhãn hiệu và cấp lại quyền sử dụng. `sticky-note.png` chưa có nguồn gốc hoặc giấy phép đã xác minh. Trước khi đưa PNG gốc lên GitHub công khai, cần xác nhận quyền dùng làm logo và quyền phân phối từng tệp, rồi bổ sung ghi công theo giấy phép áp dụng. [PNG trên CDN Flaticon](https://cdn-icons-png.flaticon.com/512/10317/10317127.png) · [Điều khoản Flaticon, mục 8](https://www.flaticon.com/legal/)

## Tương thích

Triển khai offline với Qt 6, QML, JavaScript và lớp lưu trữ Qt Core C++ nhỏ. Build gói theo kiến trúc hệ thống. Lớp migration KConfig và entry point Plasmoid là phần phụ thuộc Plasma. [Thiết kế kiến trúc](docs/ARCHITECTURE.md) và [báo cáo kiểm thử](docs/TEST-REPORT.md) ghi phạm vi xác minh thực tế.


## Category và editor

Schema 2 lưu registry category cạnh task và schedule. Mặc định có Daily, University, Code và Sport. Tạo category tùy chỉnh qua action riêng. Tên không trùng khi so sánh không phân biệt hoa thường. Màu là hex RGB sáu chữ số. Khi xóa category, chuyển các task sang category còn lại trong cùng giao dịch và giữ lịch. Bộ lọc cuộn ngang. Thay đổi registry lan đến cả hai view qua watcher hiện tại.

Schedule Editor dùng lịch tháng, wheel giờ 00–23 và wheel phút 00/15/30/45. Slider và wheel dùng chung giá trị. Preset cho 15 phút, 30 phút, 1 giờ, 1,5 giờ và 2 giờ. Custom điều chỉnh bước 15 phút và ngày kết thúc có thể khác ngày bắt đầu. Khi chỉnh start, giữ duration. Khi chỉnh end, tính lại duration. Lịch cũ ngoài mốc 15 phút giữ lại instant nếu chưa sửa giá trị. Overlap có cảnh báo. Save/Cancel cố định dưới nội dung cuộn.


## Seasonal Themes

Appearance Light, Dark hoặc Follow System theo instance. Seasonal Theme dùng cùng một tùy chọn trong kho schema 2, với chế độ Automatic và Manual. Default, Christmas, New Year và Vietnamese Tết áp dụng qua token trong cùng UI. Màu category, priority và tín hiệu trạng thái giữ ý nghĩa cũ.

Automatic xét ngày địa phương. Thứ tự ưu tiên là Tết từ trước mùng 1 mười bốn ngày đến hết mùng 10, New Year từ 27/12 đến 05/01, Christmas từ 01/12 đến 26/12, rồi Default. Tết đọc bảng ngày đầu năm âm lịch Việt Nam 2024–2035 trong gói. Manual được giữ đến khi người dùng chọn lại Automatic.

Appearance Settings có Minimal, Standard, Festive, greeting cho Festive, tùy chọn hiệu ứng mặc định tắt, preview và reset. SVG chỉ xuất hiện tại header hoặc preview. [Chi tiết](docs/SEASONAL-THEMES.md).
