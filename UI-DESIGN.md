# Focus Tasks · Thiết kế giao diện 1.1

## Audit giao diện 1.0

- `FocusView.qml` dùng checkbox, ô nhập, menu và thanh cuộn của Qt Quick Controls Basic. Mỗi task nằm trong một hộp có viền, tiêu đề task khá đậm, và thanh tiến độ mảnh dễ bị bỏ qua.
- `TaskEditor.qml` dùng nút, dropdown và ô nhập Qt Basic với góc vuông. Ở chiều cao thấp, người dùng phải cuộn xuống để lưu. Form chưa có Description.
- Kích thước tối thiểu 320 × 380. Tiêu đề task bị rút gọn một dòng. Danh sách có nhãn trạng thái nhưng chưa thu gọn được.
- Luồng đang hoạt động gồm CRUD, thêm nhanh, lọc theo category, trạng thái, priority, hạn, tổng tiến độ và ba chế độ giao diện. Plasma lưu task và theme theo từng instance trong KConfig.
- Workspace có `README.md` và hai ảnh nguồn. `assets/notes.png` trùng byte với logo đang đóng gói. Ảnh `assets/Focus Tasks Desktop Widget.png` là mockup duy nhất hiện có. Cả hai ảnh được giữ nguyên. Workspace không có `SPEC.md`, `redesign-reference.png` hoặc metadata Git sử dụng được.

## Giao diện 1.1

Card bán trong suốt nhẹ dùng panel bo góc, viền mờ và bóng tĩnh. Header có logo 34 px, ngày hiện tại, menu giao diện hình mặt trời hoặc mặt trăng và nút thêm. Ngày đổi ở nửa đêm và khi cửa sổ lấy lại focus. Font hệ thống hiển thị tiêu đề tiếng Việt, phần trăm lớn và metadata nhỏ hơn.

Mỗi nhóm có chấm trạng thái, số lượng và chevron. Cả ba nhóm có thể thu gọn. Ô tròn hỗ trợ click hoặc Space. Chọn một task đang làm sẽ đánh dấu **Done**, chọn tiếp sẽ chuyển về **To Do**. Menu ba chấm mở thao tác sửa, đổi trạng thái hoặc xóa có xác nhận. Click tên task cũng mở editor. Tiêu đề dài hiển thị tối đa hai dòng, một dòng ở compact. Rê chuột để đọc tooltip hoặc mở editor để xem đầy đủ.

Quick Add luôn ở cuối danh sách. Enter hoặc nút Return thêm task và giữ focus tại ô nhập. Form giữ Save/Cancel ngoài vùng cuộn, dùng dropdown cùng theme và chấp nhận Description nhiều dòng. Danh sách trống có logo, hướng dẫn và nút thêm đầu tiên. Một nhóm trống sau khi lọc có thông báo riêng. Khi mọi task hoàn tất, widget hiển thị **All tasks complete** và vẫn cho phép mở nhóm Done.

### Thành phần

| Thành phần | Vai trò |
| --- | --- |
| `FocusView.qml` | Card, header, progress, filter, empty state, Quick Add, điều phối lưu trữ |
| `Theme.qml` | Màu, spacing, kích thước chữ, bo góc và thời lượng chuyển động |
| `Glyph.qml`, `UiButton.qml` | Glyph vẽ từ QML Canvas và nút có focus, hover, pressed |
| `CircularCheckBox.qml`, `ProgressRing.qml` | Trạng thái tròn và vòng tiến độ theo dữ liệu |
| `GroupHeader.qml`, `TaskRow.qml` | Nhóm thu gọn, dòng task, nhãn priority |
| `UiMenu.qml`, `UiMenuItem.qml` | Menu giao diện và thao tác task |
| `TaskEditor.qml` | Form thêm/sửa, tiêu điểm bàn phím và xác nhận xóa |
| `Tasks.js` | Kiểm tra task, tạo hàng trình bày và tính tổng tiến độ |

`main.qml` và schema KConfig tiếp tục làm entry point và lưu trữ theo Plasma. Description là thuộc tính tùy chọn trong từng task JSON. Task 1.0 chưa từng có Description vẫn đọc được. `Theme.qml` và các component hiển thị dùng Qt Quick. `FocusView.qml` đọc màu `Kirigami.Theme.View` để xác định sáng/tối khi người dùng chọn Follow System.

## Design tokens

| Token | Light | Dark |
| --- | --- | --- |
| Background gồm alpha | `#F8F5F5F7` | `#F5242426` |
| Surface | `#FFFFFF` | `#303033` |
| Secondary surface / hover | `#ECECF1` / `#E5E5ED` | `#38383D` / `#414147` |
| Primary text | `#1D1D1F` | `#F5F5F7` |
| Secondary / muted text | `#626269` / `#6E6E76` | `#B2B2BC` / `#A1A1AA` |
| Accent / accent nền nút | `#007AFF` / `#0069DC` | `#4BA5FF` / `#0E6ED0` |
| Success / nền checkbox Done | `#197440` / `#248444` | `#72DC8E` / `#237B44` |
| Warning / danger | `#895200` / `#A92B2A` | `#FFC268` / `#FF9A94` |
| Border / separator | `#DADAE0` / `#E6E6EC` | `#48484D` / `#3A3A3F` |
| Priority High / Medium / Low | `#FAE2E1` / `#F8EBD4` / `#E3F2E8` | `#512E32` / `#4E3C25` / `#254337` |

- Bo góc widget 24 px, progress card 16 px, input 12 px, capsule theo nửa chiều cao. Padding 14 px ở compact và 16 px ở standard. Bậc spacing 4, 8, 12 và 16 px.
- Tiêu đề widget 19 px semibold, phần trăm 28–32 px bold, tiêu đề task 14 px medium, metadata 11 px. Các số đo dùng pixel logic.
- Vòng tiến độ 48–54 px, checkbox 20 px trong vùng bấm 34 px. Chuyển động 145 ms cho tiến độ, checkbox, hover và chevron. Vòng tiến độ chỉ vẽ lại khi giá trị hoạt ảnh, màu hoặc kích thước đổi.
- Compact bố trí phần trăm cạnh nhãn để giữ chỗ cho danh sách. Standard và expanded xếp phần trăm dưới nhãn. Task list và phần nội dung editor cuộn độc lập với footer.

## Ảnh kiểm thử

Ảnh chụp từ QML thực chạy qua LibPlasma trên Fedora 45, với fixture task tiếng Việt và dữ liệu minh họa. Ảnh được render offscreen.

- [Giao diện trước, 400 × 620](docs/screenshots/before.png)
- [Light, 400 × 620](docs/screenshots/light.png)
- [Dark, 400 × 620](docs/screenshots/dark.png)
- [Empty State, 340 × 440](docs/screenshots/empty.png)
- [Compact, 260 × 280 tại 2×](docs/screenshots/compact-2x.png)
- [Dark Editor với dropdown, 340 × 440](docs/screenshots/dark-editor.png)

## Focus Planner 1.4

Schedule Editor dùng surface bo 20 px, input 10–12 px, nút capsule 32–34 px, wheel 84 px với hàng chọn 27 px và chuyển động toggle 130 ms. Footer luôn nằm dưới vùng nội dung có thể cuộn. Wheel và slider dùng chung giá trị phút. Lịch tháng hiển thị ngày được chọn, điều hướng tháng và Today. Event preview dùng tên và màu category đang chọn, ngày, giờ và duration. Cảnh báo overlap dùng màu warning hiện có.

| Category | Accent | Light surface | Icon |
| --- | --- | --- | --- |
| Daily | `#D99A23` | `#FFF0CF` | Sun |
| University | `#9564D9` | `#EEE3FC` | Graduation cap |
| Code | `#007AFF` | `#DFEBFF` | Code brackets |
| Sport | `#34A867` | `#DEF3E7` | Dumbbell |

Dark pha accent vào surface tối với alpha 0,23. Category custom dùng cùng quy tắc pha màu. Tên task luôn dùng màu chữ của theme. Focus Tasks dùng chấm màu cho metadata và capsule cuộn ngang. Calendar dùng nền pha màu cùng vạch accent bên trái. Priority giữ riêng bảng màu cũ. Hai header sử dụng PNG trong package, với tỷ lệ gốc.

## Focus Planner 1.5

Theme giữ các token typography, spacing và radius của 1.4. Tùy chọn theo mùa đổi surface, viền, vạch grid và primary accent qua cùng `Theme.qml`. Category surface và hover lấy từ một base Light/Dark cố định. Priority, trạng thái, nội dung task và nền event giữ ngữ nghĩa hiện tại.

| Mùa | Palette thiết kế | Giao diện |
| --- | --- | --- |
| Default | `#F5F5F7`, `#242426`, `#007AFF` | Xám sáng hoặc charcoal, accent xanh |
| Christmas | `#286747`, `#C83E45`, `#D8B45A`, `#F5F8F5` | Pine green trên panel xanh xám; cành, bông tuyết và cây thông ở header |
| New Year | `#18243D`, `#DAB96C`, `#D7D9E0`, `#FAF7EF` | Kem và gold ở Light, navy và gold ở Dark; tia pháo hoa và sao |
| Vietnamese Tết | `#C83B32`, `#E5B83F`, `#FFF4E2`, `#E7A0AD` | Đỏ trên kem hoặc nâu đỏ; hoa, đèn lồng, lì xì và lân nhỏ |

Minimal dùng biểu tượng cạnh logo, Standard thêm SVG rộng trong header khi còn chỗ, Festive có greeting nếu bật. Logo PNG gốc dùng nguyên kích thước. Hiệu ứng là thay đổi opacity nhẹ trên đúng một trang trí theo widget và dừng khi ẩn.
