# Focus Planner 1.5.1 cho KDE Plasma 6

Focus Planner gồm hai widget độc lập dùng chung một kho dữ liệu cục bộ. **Focus Tasks** quản lý việc cần làm. **Weekly Calendar** lập lịch thực hiện theo tuần hoặc ngày. Bạn có thể dùng một widget, dùng cả hai cạnh nhau hoặc đặt chúng trên các màn hình khác nhau.

## Cài đặt và nâng cấp

Cần KDE Plasma 6, Qt 6, Kirigami, KPackage, CMake, trình biên dịch C++17 và các gói phát triển Qt Core/QML và KF6 KConfig. Trên Fedora, các gói phát triển tương ứng gồm `gcc-c++`, `cmake`, `qt6-qtbase-devel`, `qt6-qtdeclarative-devel` và `kf6-kconfig-devel`.

Mở Konsole bằng tài khoản đang dùng Plasma và chạy lệnh cài đặt từ thư mục dự án.

```bash
./scripts/install-user.sh --package-only
```

Dùng `--tasks-only` hoặc `--calendar-only` để cài riêng. Installer sao lưu các gói đã có, bản chụp cấu hình Plasma và dữ liệu planner nếu có. Đường dẫn backup được in khi cài đặt. Cài lại cùng bản build sẽ dùng lại gói đang cài.

Nếu Focus Tasks cũ đang chạy, đăng xuất rồi đăng nhập để phiên Plasma tải bản 1.5. Giữ instance Focus Tasks hiện tại để giữ vị trí, kích thước và theme. Lệnh sau đặt Calendar vào bên trái Focus Tasks khi có đủ chỗ.

```bash
./scripts/install-user.sh --place
```

Lệnh dùng API Plasma và chỉ đặt Calendar khi xác định được vùng trống đủ rộng. Nếu vị trí phải chọn thủ công, vào **Desktop → Enter Edit Mode → Add Widgets → Weekly Calendar** và kéo đến nơi muốn đặt. Khi cài mới Focus Tasks, thêm **Focus Tasks** bằng cùng trình chọn và đặt ở góc trên bên phải.

## Sử dụng

- **Focus Tasks** giữ Quick Add, trạng thái To Do/In Progress/Done, mô tả, category, priority, deadline, lọc và progress. Menu của task có **Schedule…** hoặc **Manage schedules…**. Dòng lịch bên dưới task hiển thị khung gần nhất và tổng số lịch.
- **Weekly Calendar** hiển thị Thứ Hai đến Chủ Nhật, hàng All Day và khung giờ đủ 24 giờ. Dùng mũi tên để đổi tuần hoặc ngày, **Today** để về hôm nay, hoặc bấm khoảng ngày để đi đến một ngày cụ thể. Khung hẹp dùng Day View và ghi nhớ lựa chọn Week/Day khi mở rộng trở lại.
- Bấm **+**, một ô giờ hoặc task trong **Unscheduled** để chọn task và lên lịch. Dùng lịch tháng để chọn ngày, hai bánh xe để chọn giờ và phút, hoặc slider để nhảy nhanh đến giờ khác. Mốc phút là 00, 15, 30, 45. Preset mặc định là 1 giờ. Bật **All day** để lên lịch theo ngày.
- **Daily**, **University**, **Code** và **Sport** là category mặc định. Dùng **Manage categories** hoặc **+ Custom Category** trong form để tạo, sửa màu, đổi icon, sắp xếp hoặc xóa. Quick Add dùng category đang lọc, hoặc Daily khi xem All.
- Bấm một lịch để sửa task, sửa lịch, hoàn thành hoặc mở lại task, bỏ lịch, hoặc xóa cả task. Kéo block có giờ để dời lịch, kéo mép trên/dưới để đổi thời lượng, hoặc kéo lịch All Day sang cột ngày khác trong Week View.
- Mở **Appearance settings…** để chọn Light, Dark hoặc Follow System cho widget hiện tại. Instance mới mặc định Follow System. Hai widget dùng chung lựa chọn Automatic/Manual, Default, Christmas, New Year hoặc Vietnamese Tết, cường độ trang trí và hiệu ứng. Có thể xem trước và bấm Apply để lưu. [Thiết kế theo mùa](docs/SEASONAL-THEMES.md)
- **Complete All**, **Clear Completed** và **Remove All Tasks** áp dụng qua mọi category. Hai thao tác xóa yêu cầu xác nhận và xóa cả lịch liên quan. **Undo** có hiệu lực 10 giây trên widget thực hiện thao tác.

## Gỡ cài đặt và rollback

```bash
./scripts/install-user.sh --uninstall calendar
./scripts/install-user.sh --uninstall tasks
./scripts/install-user.sh --rollback /duong/dan/backup-da-in
```

Mỗi lệnh `--uninstall` gỡ riêng một gói. Xóa instance hoặc gỡ gói vẫn giữ dữ liệu trong `${XDG_DATA_HOME:-$HOME/.local/share}/focus-planner`. Rollback về 1.4 phục hồi các gói và tiếp tục dùng kho schema 2. Khi quay về 1.3, cần dùng thêm hướng dẫn phục hồi schema 1. Xem [Di chuyển và phục hồi dữ liệu](docs/DATA-MIGRATION.md) để biết dữ liệu nào mỗi phiên bản đọc được và cách khôi phục JSON khi cần.

## Kiểm thử và ảnh giao diện

```bash
./scripts/test.sh
```

- [Default Light](docs/screenshots/1.5/default-light.png) và [Default Dark](docs/screenshots/1.5/default-dark.png)
- [Christmas](docs/screenshots/1.5/christmas-light.png), [New Year](docs/screenshots/1.5/new-year-dark.png) và [Vietnamese Tết](docs/screenshots/1.5/tet-light.png)
- [Appearance Settings](docs/screenshots/1.5/appearance-settings.png)
- [Schedule Editor Light](docs/screenshots/1.4/schedule-editor-light.png) và [Dark](docs/screenshots/1.4/schedule-editor-dark.png)
- [Category Editor](docs/screenshots/1.4/category-editor-light.png)

Các ảnh được chụp từ hai Plasmoid chạy qua LibPlasma bằng profile thử nghiệm. Xem [Báo cáo kiểm thử 1.4](docs/TEST-REPORT-1.4.md), [Kiến trúc](docs/ARCHITECTURE.md), [Thiết kế Calendar](docs/CALENDAR-DESIGN.md) và [Đặc tả](SPEC.md).
