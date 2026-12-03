# Seasonal Themes · Focus Planner 1.5

Audit 1.4 trên Fedora 45 xác nhận cả hai runtime là 1.4.0. Kho dùng schema 2 và chứa 3 task, 2 schedule và 4 category vào thời điểm sao lưu. Nhánh `feat/seasonal-themes` giữ các thay đổi chưa commit từ 1.4. Nguồn, cả hai package, kho dữ liệu và KConfig đã được chụp trước khi sửa.

## Kế hoạch

1. Chạy regression 1.4, giữ schema và giao dịch đang dùng. Thêm cấu hình mùa độc lập với appearance theo instance và giữ mặc định Light cho các applet đã có.
2. Thêm registry, lịch Tết Việt Nam offline, thông báo ngày địa phương và SVG tự vẽ.
3. Nối các token và Appearance Settings vào hai widget, rồi bổ sung kiểm thử đồng bộ, lịch và ảnh chụp LibPlasma.
4. Cài cả hai package 1.5 sau khi test đạt, đọc lại phiên bản trên đĩa và runtime riêng biệt.

## Quy tắc và persistence

- Appearance theo instance dùng KConfig. Tùy chọn cụ thể 1.4 được giữ nguyên. Các applet đã có mà chưa ghi lựa chọn tiếp tục dùng mặc định Light cũ. Instance mới dùng Follow System.
- Seasonal Theme dùng chung trong `planner.json` schema 2. Mặc định Automatic, Minimal, greeting bật cho Festive và animation tắt. Preview và Reset chỉ thay bản nháp đến khi Apply.
- Christmas có hiệu lực 01/12–26/12. New Year có hiệu lực 27/12–05/01. Vietnamese Tết bắt đầu 14 ngày trước mùng 1 tháng Giêng âm lịch và kết thúc khi hết mùng 10. Ưu tiên Tết, New Year, Christmas rồi Default. Manual giữ lựa chọn đến khi đổi sang Automatic.
- Bảng Tết có 12 năm từ 2024 đến 2035. Bảng lấy ngày mùng 1 theo lịch Việt Nam UTC+7, còn thời điểm chuyển giao diện tính theo ngày địa phương của thiết bị. Ngoài phạm vi, Automatic dùng các mùa dương lịch và Default. Ngày 02/02/2030 là một trường hợp khác lịch Trung Quốc. [Lịch tính tại UTC+7](https://amlichvn.net/en/festivals/tet-nguyen-dan/) · [Lịch Tết 2024–2035](https://amlich.tandd.dev/ngay-le/2030/tet-nguyen-dan/) · [Thông báo Tết 2027 của Bộ Nội vụ](https://moha.gov.vn/bo-truong/tin-tuc/thong-bao-lich-nghi-tet-am-lich-va-le-quoc-khanh-nam-2027---id19741)
- Linux đặt một timer một lần đến nửa đêm địa phương. Deadline đã qua báo ngay khi hệ thống thức dậy. Đổi giờ hệ thống có thể hủy realtime timer và kích hoạt tính lại. Watch theo dõi `/etc/localtime` và lần thay thế tệp. Cửa sổ lấy lại focus sẽ kiểm tra thêm lần nữa. Fallback dùng Qt Timer một lần. Timer theo phút cho kim giờ Calendar được giữ từ 1.4.

## Thành phần

- `Seasons.js` chứa quy tắc ngày, registry, palette Light/Dark và mặc định. `Theme.qml` dùng palette để cập nhật token cho component hiện có.
- `LocalDay` cung cấp ngày địa phương. Repository dùng lock, atomic write và watcher cũ để chia sẻ tùy chọn theo mùa. Tín hiệu tùy chọn riêng giữ nguyên các model Calendar/Focus khi chỉ đổi theme.
- `AppearanceSettings.qml` mở từ menu hình mặt trời/mặt trăng ở cả hai widget. `SeasonalDecoration.qml` dùng SVG gốc trong `assets/seasons`. Hiệu ứng tùy chọn chỉ thay opacity và không nhận thao tác chuột.
- Header compact giữ biểu tượng nhỏ. Header đủ rộng hiển thị thêm SVG ở Standard/Festive. Greeting xuất hiện trong Festive nếu bật. Widget và lịch sự kiện giữ kích thước độc lập.

## Nâng cấp và rollback

```bash
cd ~/dev/focus-widget
./scripts/install-user.sh --package-only
```

Giữ instance trên Desktop. Nếu shell vẫn đang chạy phiên bản cũ, lưu công việc rồi đăng xuất và đăng nhập lại. Installer in đường dẫn backup. Để quay lại 1.4, chạy `./scripts/install-user.sh --rollback <backup>` từ dự án và đăng nhập lại. Kho vẫn ở schema 2 và 1.4 đọc các task, schedule và category hiện tại. Có thể giữ các tùy chọn theo mùa để dùng lại khi quay lại 1.5.

## Báo cáo xác minh 1.5.0

- Baseline 1.4 đạt 134 mục. Bản 1.5 đạt **164 mục, 0 lỗi** qua 28 lượt chạy, tính cả setup/cleanup. Regression và Seasonal QML chạy ở scale 1, 1,25, 1,5 và 2. `qmllint` sạch trên cả hai package.
- Kiểm thử bao phủ ngày biên, khoảng qua năm, ưu tiên chồng lấn, nhiều năm Tết, chuyển ngày trong hai view, Manual, Light/Dark/System, preview/reset, ba mức trang trí, animation khi ẩn, persistence, cập nhật đồng thời và màu event bất biến theo mùa. Các mẫu primary button theo mùa có tỷ lệ tương phản chữ/nền từ 5,52:1 đến 8,20:1.
- Bản sao dữ liệu thật khởi tạo hai lần. Kho giữ schema 2 và dữ liệu của 3 task, 2 lịch, 4 category giống từng trường. Profile riêng rollback về 1.4 sau khi đã lưu Seasonal Preferences và 1.4 vẫn đọc được dữ liệu chung.
- LibPlasma chạy hai loại applet và một instance Focus Tasks bổ sung, kiểm tra Quick Add, đồng bộ qua watcher và đổi múi giờ bằng TZ cô lập. Cả offscreen và Wayland đạt. Chưa chủ động suspend máy hoặc chuyển widget giữa hai màn hình vật lý.
- Mẫu idle 2,5 giây trên Wayland, tắt animation và sau khi ổn định giao diện, dùng 7,9 ms CPU, tương đương khoảng 0,32% một lõi. RSS khoảng 202 MiB cho toàn tiến trình LibPlasma/Qt có ba instance. Offscreen dùng 5,2 ms CPU và khoảng 162 MiB RSS trong cùng thời lượng mẫu.
- Cả hai package 1.5.0 đã cài ở user scope. Plasma Shell vẫn chạy 1.4.0 với Focus Tasks ID 1221 tại `1600,52` và Calendar ID 1222 tại `592,52`. Tiếp tục dùng instance hiện có và đăng xuất/đăng nhập một lần để nạp package mới.

| Mùa | Light | Dark |
| --- | --- | --- |
| Default | [Ảnh](screenshots/1.5/default-light.png) | [Ảnh](screenshots/1.5/default-dark.png) |
| Christmas | [Ảnh](screenshots/1.5/christmas-light.png) | [Ảnh](screenshots/1.5/christmas-dark.png) |
| New Year | [Ảnh](screenshots/1.5/new-year-light.png) | [Ảnh](screenshots/1.5/new-year-dark.png) |
| Vietnamese Tết | [Ảnh](screenshots/1.5/tet-light.png) | [Ảnh](screenshots/1.5/tet-dark.png) |

[Appearance Settings](screenshots/1.5/appearance-settings.png). Các ảnh là hai Plasmoid thực được LibPlasma tải với dữ liệu thử cô lập.

## Tệp triển khai

- Cấu hình và đồng bộ. `core/localday.{h,cpp}`, `core/repository.{h,cpp}`, `core/plugin.cpp`, `core/plugins.qmltypes` và `CMakeLists.txt`.
- UI và branding. `Theme.qml`, `Seasons.js`, `SeasonalDecoration.qml`, `AppearanceSettings.qml`, `FocusView.qml`, `CalendarView.qml`, hai `main.qml` và `contents/config/main.xml`, cùng `assets/seasons/`.
- Đóng gói và kiểm thử. Hai `metadata.json`, `scripts/{stage-packages,test,place-on-desktop}`, `tests/{tst_seasonal.qml,tst_storage.qml,plasma_smoke.cpp}`.

## Appearance Studio 2.2

Thêm theme bằng một entry trong `plasmoid/contents/ui/Seasons.js` và SVG cục bộ trong `assets/seasons/<id>/`. `banner` dùng cảnh đầy đủ, `ribbon` dùng họa tiết nhẹ, `none` dùng palette gốc. Gallery lấy icon nhỏ từ `preview` hoặc `ornament`. Cả hai applet được đóng gói cùng registry.

Automatic áp dụng rule có priority cao nhất trong số override đang bật, rồi trở về Base Theme khi hết khoảng ngày. Thứ tự ưu tiên là Tết, New Year, Christmas, Vietnam National Day, Halloween, Mid-Autumn và Valentine. Tết giữ bảng 2024–2035 của bản trước. Trung thu có dữ liệu ngày 15 tháng 8 âm lịch Việt Nam (tháng thường) giai đoạn 2024–2199. Ngoài phạm vi bảng, hai theme vẫn chọn được thủ công. [Lịch âm Việt Nam của Hồ Ngọc Đức](https://honguyenviet.com/amlich/JavaScript/)

Schema 3 giữ nguyên. `seasonalPreferences` tiếp tục dùng `theme` cho lựa chọn Manual và có thêm `baseTheme` cùng `overrides`. Theme nền mặc định là Default, các override mặc định bật. Update override chỉ ghi những khóa đã thay đổi và giữ nguyên tùy chọn cũ khác.
