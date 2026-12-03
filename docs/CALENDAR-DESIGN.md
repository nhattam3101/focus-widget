# Thiết kế Weekly Calendar

Header có biểu tượng lịch, điều hướng, nút Today, chọn ngày, nút thêm, Week/Day và menu theme. Grid giữ nhãn giờ và đường phân cột nhẹ. Hàng All Day nằm phía trên vùng cuộn. Thanh chỉ giờ hiện tại được cập nhật mỗi phút và khi cửa sổ nhận focus. Grid khởi tạo gần 08:00 và cuộn đến hết 24 giờ.

Sự kiện dùng nền pha màu category và vạch dọc bên trái. Work dùng xanh lam, Study tím, Personal hổ phách. Focus Tasks dùng đúng các màu category đó trong metadata. Priority giữ cách trình bày riêng. Done dùng dấu chọn và gạch tiêu đề. Cột sự kiện chồng giờ được chia theo nhóm overlap. Tooltip cung cấp nội dung đầy đủ khi khối quá nhỏ.

| Kích thước tham khảo | Bố trí |
| --- | --- |
| 420 × 360 | Day View, điều hướng ngày, All Day và khung giờ cuộn |
| 720 × 480 | Week View hoặc Day View, Unscheduled thu gọn |
| 960 × 620 | Week View rộng với nhiều khoảng trống hơn cho tiêu đề và khung giờ |

Schedule Editor hiển thị task có sẵn hoặc task mới, ngày đầu/cuối, giờ bắt đầu/kết thúc và All Day. All Day dùng ngày cuối bao gồm trong giao diện. Dữ liệu lưu ngày kết thúc loại trừ. Với giờ địa phương chuyển múi giờ mùa hè, editor từ chối giờ chưa tồn tại và ưu tiên lần xuất hiện đầu khi nhập một giờ bị lặp. Khi giữ nguyên giờ của một lịch đã lưu, editor bảo toàn instant cũ.

Kéo task Unscheduled vào grid để mở editor với ngày và giờ đã chọn. Kéo block có giờ để dời lịch, dùng hai mép để resize. Kéo All Day trong hàng của Week View để đổi ngày. Đường đánh dấu thể hiện điểm thả. Các lịch qua nửa đêm có thể dời từ khối chứa giờ bắt đầu, và kéo mép ở ngày chứa đầu mút tương ứng. Dùng menu khi cần di chuyển ra ngoài phần đang nhìn, qua tuần hoặc trên thiết bị cảm ứng. Dùng **Schedule…** trong Focus Tasks để lập lịch giữa hai widget.

Light, Dark và Follow System dùng chung tokens Qt/QML. Theme và kích thước của Focus Tasks không được ghi lại trong quá trình migration. [Thiết kế Focus Tasks 1.1](../UI-DESIGN.md).

## Schedule Editor 1.4

Chọn ngày bằng lịch tháng. Bánh xe dùng giờ 00–23 và phút theo bước 15. Cuộn bánh xe bằng chuột, touchpad, kéo hoặc dùng phím mũi tên. Màn hình đủ rộng có thêm slider. Thay đổi giờ bắt đầu giữ duration và tự tính ngày kết thúc. Chọn giờ kết thúc hoặc ngày kết thúc để thay đổi duration. Bật All Day để ẩn time controls trong khi vẫn giữ giờ đã chọn. Màu preview và sự kiện lấy từ registry chung.
