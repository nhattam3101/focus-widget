# Focus Planner 2.2.0 cho KDE Plasma 6

Focus Planner gồm hai widget độc lập dùng chung một kho dữ liệu cục bộ. **Focus Tasks** quản lý việc cần làm. **Weekly Planner** lập lịch thực hiện theo tuần hoặc ngày. Bạn có thể dùng một widget, dùng cả hai cạnh nhau hoặc đặt chúng trên các màn hình khác nhau.

## Cài đặt và nâng cấp

Cần KDE Plasma 6, Qt 6, Kirigami, KPackage, CMake, trình biên dịch C++17 và các gói phát triển Qt Core/QML và KF6 KConfig. Trên Fedora, các gói phát triển tương ứng gồm `gcc-c++`, `cmake`, `qt6-qtbase-devel`, `qt6-qtdeclarative-devel` và `kf6-kconfig-devel`.

Mở Konsole bằng tài khoản đang dùng Plasma và chạy lệnh cài đặt từ thư mục dự án.

```bash
./scripts/install-user.sh --package-only
```

Dùng `--tasks-only` hoặc `--calendar-only` để cài riêng. Installer sao lưu các gói đã có, bản chụp cấu hình Plasma và dữ liệu planner nếu có. Đường dẫn backup được in khi cài đặt. Cài lại cùng bản build sẽ dùng lại gói đang cài.

Giữ các instance hiện tại để bảo toàn vị trí, kích thước và tùy chọn hiển thị. Trên Fedora KDE có dịch vụ Plasma Shell do systemd quản lý, tải lại hai widget bằng `systemctl --user restart plasma-plasmashell.service`. Lệnh này khởi động lại desktop shell trong phiên hiện tại. Khi cần đặt Weekly Planner lần đầu, lệnh sau tìm chỗ trống bên trái Focus Tasks.

```bash
./scripts/install-user.sh --place
```

Lệnh dùng API Plasma và chỉ đặt Calendar khi xác định được vùng trống đủ rộng. Nếu vị trí phải chọn thủ công, vào **Desktop → Enter Edit Mode → Add Widgets → Weekly Planner** và kéo đến nơi muốn đặt. Khi cài mới Focus Tasks, thêm **Focus Tasks** bằng cùng trình chọn và đặt ở góc trên bên phải.

## Sử dụng

- **Focus Tasks** giữ Quick Add, trạng thái To Do/In Progress/Done, mô tả, category, priority, deadline, lọc và progress. Menu của task có **Schedule…** hoặc **Manage schedules…**. Dòng lịch bên dưới task hiển thị khung gần nhất và tổng số lịch.
- **Weekly Planner** hiển thị Thứ Hai đến Chủ Nhật, hàng All Day và khung giờ đủ 24 giờ. Dùng mũi tên để đổi tuần hoặc ngày, **Today** để về hôm nay, hoặc bấm khoảng ngày để đi đến một ngày cụ thể. Khung hẹp dùng Day View và ghi nhớ lựa chọn Week/Day khi mở rộng trở lại.
- Bấm **+** ở header, một ô giờ hoặc một task trong **Unscheduled** để lên lịch. Nút **+** cạnh Unscheduled tạo task chưa có lịch. Menu của mỗi task trong danh sách có các thao tác sửa, hoàn thành, lên lịch và xóa. Dùng lịch tháng để chọn ngày, hai bánh xe để chọn giờ và phút, hoặc slider để nhảy nhanh đến giờ khác. Mốc phút là 00, 15, 30, 45. Preset mặc định là 1 giờ. Bật **All day** để lên lịch theo ngày.
- **Recurrence** trong trình sửa lịch hỗ trợ lặp hằng ngày, ngày làm việc, hằng tuần, hằng tháng hoặc tùy chỉnh. Có thể sửa hoặc bỏ một lần, lần này và các lần sau, hoặc cả chuỗi. Focus Tasks phản ánh trạng thái lần lặp trong ngày hiện tại.
- **Daily**, **University**, **Code** và **Sport** là category mặc định. Dùng **Manage categories** hoặc **+ Custom Category** trong form để tạo, sửa màu, đổi icon, sắp xếp hoặc xóa. Quick Add dùng category đang lọc, hoặc Daily khi xem All.
- Bấm một lịch để sửa task, sửa lịch, hoàn thành hoặc mở lại task, bỏ lịch, hoặc xóa cả task. Kéo block có giờ để dời lịch, kéo mép trên/dưới để đổi thời lượng, hoặc kéo lịch All Day sang cột ngày khác trong Week View.
- Mở **Appearance Studio…** từ menu biểu tượng mặt trời hoặc mặt trăng. **Gallery** xem trước 20 theme và chọn theme nền cho Automatic hoặc theme cố định cho Manual. **Settings** quản lý Light/Dark/Follow System của từng widget, các mùa tự động, mức trang trí, lời chúc và animation. **Apply** lưu, **Cancel** đóng bản xem trước.
- Bấm khoảng ngày trong Weekly Planner để mở **Go to date**. Chọn tháng, năm hoặc dùng phím mũi tên, Page Up/Down, Enter và Escape. Chuyển ngày giữ chế độ Week/Day hiện tại.
- **Complete All**, **Clear Completed** và **Remove All Tasks** áp dụng qua mọi category cho task thường. Task có lịch lặp dùng thao tác riêng theo lần hoặc theo chuỗi. Hai thao tác xóa yêu cầu xác nhận và xóa cả lịch liên quan. **Undo** có hiệu lực 10 giây trên widget thực hiện thao tác.

## Gỡ cài đặt và rollback

```bash
./scripts/install-user.sh --uninstall calendar
./scripts/install-user.sh --uninstall tasks
./scripts/install-user.sh --rollback /duong/dan/backup-da-in
```

Mỗi lệnh `--uninstall` gỡ riêng một gói. Xóa instance hoặc gỡ gói vẫn giữ dữ liệu trong `${XDG_DATA_HOME:-$HOME/.local/share}/focus-planner`. Bản 2.1 dùng schema 3. Khi quay lại 1.4 hoặc 1.5, cần khôi phục thêm bản schema 2. Xem [Di chuyển và phục hồi dữ liệu](docs/DATA-MIGRATION.md) để biết dữ liệu nào mỗi phiên bản đọc được và cách khôi phục JSON khi cần.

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
