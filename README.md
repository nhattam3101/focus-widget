# Focus Planner 2.4.0-beta.1

Focus Planner dùng chung một kho dữ liệu cục bộ cho **Focus Tasks** và **Weekly Planner**. Bản Windows còn có **Focus Board**, bảng ghim để sắp xếp công việc, poster và sticker. Kho dữ liệu giữ task, danh mục, lịch và các lần lặp.

## Windows x64

- **Portable** — Giải nén toàn bộ `FocusPlanner-portable-x64.zip` rồi mở `FocusPlanner.exe` trong thư mục đã giải nén.
- **Installer** — Chạy `FocusPlanner-Setup-x64.exe` để cài cho tài khoản Windows hiện tại.
- Cả hai cách chạy dùng kho của tài khoản Windows trong `%LOCALAPPDATA%\FocusPlanner\FocusPlanner`.
- Dùng menu Focus Planner trong khay hệ thống để mở từng widget, đổi chế độ Always on Top hoặc thoát ứng dụng.

Đây là bản beta Windows. Xem [ghi chú phát hành](CHANGELOG.md#240-beta1), [kiểm tra đã thực hiện và SHA-256](HANDOFF.md).

## KDE Plasma 6

Source của Focus Tasks và Weekly Planner được giữ để tiếp tục đồng bộ sang Linux. Bản 2.4.0-beta.1 chưa được build hay kiểm thử trên Plasma. Kế hoạch tích hợp dành cho hai Plasmoid nằm trong [Linux 2.4 handoff](FOCUS_PLANNER_LINUX_2.4_TASKS.md).

### Cài đặt và nâng cấp KDE

Cần KDE Plasma 6, Qt 6, Kirigami, KPackage, CMake, trình biên dịch C++17 và các gói phát triển Qt Core/QML và KF6 KConfig. Trên Fedora, các gói phát triển tương ứng gồm `gcc-c++`, `cmake`, `qt6-qtbase-devel`, `qt6-qtdeclarative-devel` và `kf6-kconfig-devel`.

Mở Konsole bằng tài khoản đang dùng Plasma và chạy lệnh cài đặt từ thư mục dự án.

```bash
./scripts/install-user.sh --package-only
```

Dùng `--tasks-only` hoặc `--calendar-only` để cài riêng. Installer sao lưu các gói đã có, bản chụp cấu hình Plasma và dữ liệu planner nếu có. Đường dẫn backup được in khi cài đặt. Cài lại cùng bản build sẽ dùng lại gói đang cài.

Nếu Focus Tasks cũ đang chạy, đăng xuất rồi đăng nhập để phiên Plasma tải gói vừa cài. Giữ instance Focus Tasks hiện tại để giữ vị trí, kích thước và theme. Lệnh sau đặt Calendar vào bên trái Focus Tasks khi có đủ chỗ.

```bash
./scripts/install-user.sh --place
```

Lệnh dùng API Plasma và chỉ đặt Calendar khi xác định được vùng trống đủ rộng. Nếu vị trí phải chọn thủ công, vào **Desktop → Enter Edit Mode → Add Widgets → Weekly Calendar** và kéo đến nơi muốn đặt. Khi cài mới Focus Tasks, thêm **Focus Tasks** bằng cùng trình chọn và đặt ở góc trên bên phải.

## Sử dụng

- **Focus Tasks** giữ Quick Add, trạng thái To Do/In Progress/Done, mô tả, category, priority, deadline, lọc và progress. Menu của task có **Schedule…** hoặc **Manage schedules…**. Dòng lịch bên dưới task hiển thị khung gần nhất và tổng số lịch.
- **Weekly Planner** có Week View, Day View và hàng All Day. Kéo trên vùng giờ trống để chọn khoảng thời gian theo bước 15 phút, hoặc bấm đúp để mở lịch 60 phút. Schedule Editor chỉ ghi dữ liệu khi bấm **Save**. Dùng **Go to date** để chuyển nhanh đến ngày cần xem.
- **Daily**, **University**, **Code** và **Sport** là category mặc định. Dùng **Manage categories** hoặc **+ Custom Category** trong form để tạo, sửa màu, đổi icon, sắp xếp hoặc xóa. Quick Add dùng category đang lọc, hoặc Daily khi xem All.
- Lịch lặp lưu trạng thái hoàn thành theo từng lần. Khi sửa, chọn lần này, lần này và các lần sau hoặc toàn bộ chuỗi. Trên Windows, có thể thêm poster từ Task Editor hoặc Schedule Editor và ghi đè poster cho từng lần lặp.
- Mở **Appearance Studio** để chọn Light, Dark hoặc Follow System, theme tự động hoặc thủ công, và mức trang trí. Kiểu thẻ lịch có **Solid**, **Pastel**, **Outline** và **Liquid Glass**, với bản xem trước trước khi áp dụng. [Thiết kế theo mùa](docs/SEASONAL-THEMES.md)
- **Focus Board** trên Windows có chế độ Free và Grouped, tùy chọn nền và khung, 56 sticker, và Today Highlight cho sự kiện có poster. Sticker trang trí có thể đặt riêng trên bảng.

### Gỡ cài đặt và rollback trên KDE

```bash
./scripts/install-user.sh --uninstall calendar
./scripts/install-user.sh --uninstall tasks
./scripts/install-user.sh --rollback /duong/dan/backup-da-in
```

Mỗi lệnh `--uninstall` gỡ riêng một gói. Xóa instance hoặc gỡ gói vẫn giữ dữ liệu trong `${XDG_DATA_HOME:-$HOME/.local/share}/focus-planner`. Bản 2.4 dùng schema 3. Trước khi quay về phiên bản cũ, giữ bản sao dữ liệu phù hợp với phiên bản đích. Xem [Di chuyển và phục hồi dữ liệu](docs/DATA-MIGRATION.md) để tham khảo các schema trước đó.

## Kiểm thử và ảnh giao diện KDE

Các ảnh dưới đây ghi lại các phiên bản KDE trước 2.4.

- [Default Light](docs/screenshots/1.5/default-light.png) và [Default Dark](docs/screenshots/1.5/default-dark.png)
- [Christmas](docs/screenshots/1.5/christmas-light.png), [New Year](docs/screenshots/1.5/new-year-dark.png) và [Vietnamese Tết](docs/screenshots/1.5/tet-light.png)
- [Appearance Settings](docs/screenshots/1.5/appearance-settings.png)
- [Schedule Editor Light](docs/screenshots/1.4/schedule-editor-light.png) và [Dark](docs/screenshots/1.4/schedule-editor-dark.png)
- [Category Editor](docs/screenshots/1.4/category-editor-light.png)

Các ảnh được chụp từ hai Plasmoid chạy qua LibPlasma bằng profile thử nghiệm. Xem [Báo cáo kiểm thử 1.4](docs/TEST-REPORT-1.4.md), [Kiến trúc](docs/ARCHITECTURE.md), [Thiết kế Calendar](docs/CALENDAR-DESIGN.md) và [Đặc tả](SPEC.md).
