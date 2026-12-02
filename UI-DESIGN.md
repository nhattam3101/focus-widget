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
