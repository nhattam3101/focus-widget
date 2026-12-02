# Focus Tasks cho KDE Plasma 6

Widget quản lý việc cần làm cho Fedora KDE, viết bằng QML và JavaScript. Bản 1.1 có giao diện bo tròn, progress ring, nhóm có thể thu gọn, Description và ba chế độ giao diện. Xem [UI-DESIGN.md](UI-DESIGN.md) để đọc audit, design tokens và xem ảnh trước/sau.

## Sử dụng

- **Quick add task…** thêm task khi bấm Enter hoặc biểu tượng Return. Mặc định là **To Do**, **Personal**, **Medium**, hạn để trống.
- Nút **+** mở form có Title, Description tùy chọn, Category, Priority, Deadline và Status. Hạn nhập theo `YYYY-MM-DD`. Description tối đa 1.000 ký tự.
- Bấm tiêu đề hoặc menu ba chấm để sửa task. Menu cũng có thao tác đổi trạng thái và xóa có xác nhận. Ô chọn tròn hoặc Space chuyển giữa hoàn tất và mở lại. Trạng thái gồm **To Do**, **In Progress** và **Done**.
- Lọc theo **All**, **Work**, **Study** hoặc **Personal**. Bấm chevron để thu gọn nhóm. Progress tính số task **Done** trên tổng số task kể cả khi đang lọc.
- Menu hình mặt trời/mặt trăng có **Light** mặc định, **Dark** và **Follow System**.

## Cài lần đầu

Mở Konsole trong phiên KDE của tài khoản muốn cài. Từ thư mục dự án, chạy:

```bash
./scripts/install-user.sh
```

Script cài ở phạm vi người dùng và thêm một widget ở góc trên bên phải của Desktop đang hiển thị có ID màn hình thấp nhất trong Activity hiện tại. Kích thước ưu tiên là 340 × 440 pixel logic. Nếu đã có widget trên Desktop được chọn, script dùng lại instance đó ở vị trí hiện tại. Có thể kéo thủ công từ **Enter Edit Mode → Add Widgets → Focus Tasks** sau khi chạy script với `--package-only`.

## Cập nhật widget đang dùng

Lưu bản sao gói cũ để rollback, sau đó cập nhật package. Từ thư mục dự án, chạy:

```bash
plugin=io.github.nhattam3101.focustasks
installed="${XDG_DATA_HOME:-$HOME/.local/share}/plasma/plasmoids/$plugin"
backup="$(mktemp -d "$HOME/focus-tasks-backup.XXXXXX")"
cp -a -- "$installed" "$backup/package" && ./scripts/install-user.sh --package-only
printf 'Backup: %s\n' "$backup/package"
```

Nếu widget đang hiển thị giao diện trước đó, đăng xuất rồi đăng nhập để Plasma nạp lại QML. Giữ instance hiện tại để Plasma giữ ID widget, kích thước, vị trí và cấu hình. Script cập nhật package ở chế độ `--package-only` bỏ qua bước bố trí Desktop.

## Lưu trữ và rollback

Plasma lưu `tasksJson` và `themeMode` trong KConfig theo từng instance. File thường là `${XDG_CONFIG_HOME:-$HOME/.config}/plasma-org.kde.plasma.desktop-appletsrc`. Bản 1.1 dùng cùng ID, khóa và cấu trúc JSON với bản 1.0, thêm thuộc tính `description` tùy chọn.

Để rollback, dùng đường dẫn backup đã in ra ở bước cập nhật, hoặc một bản sao package 1.0 khác cùng ID. Giữ nguyên instance trên Desktop. Chạy trong Konsole:

```bash
plugin=io.github.nhattam3101.focustasks
installed="${XDG_DATA_HOME:-$HOME/.local/share}/plasma/plasmoids/$plugin"
old_package="$HOME/focus-tasks-backup.XXXXXX/package" # Thay bằng đường dẫn đã lưu
rollback_copy="$(mktemp -d "$HOME/focus-tasks-rollback.XXXXXX")"

if test -f "$old_package/metadata.json" && mv -- "$installed" "$rollback_copy/replaced"; then
    if ! kpackagetool6 --type Plasma/Applet --install "$old_package"; then
        if ! test -e "$installed" || mv -- "$installed" "$rollback_copy/failed"; then
            mv -- "$rollback_copy/replaced" "$installed"
        fi
    fi
fi
```

Đăng xuất rồi đăng nhập để nạp bản cũ. Bản 1.0 đọc được task do bản 1.1 lưu, nhưng khi sửa và lưu lại task bằng form 1.0, Description của task đó có thể bị bỏ. Nếu cần giữ Description, sao lưu file KConfig trước khi thử rollback. Xóa instance khỏi Desktop có thể làm mất cấu hình của instance đó.

## Kiểm thử

Trên Fedora, `qmltestrunner` có trong gói `qt6-qtdeclarative-devel`. Bộ test dùng runtime QML của Qt Quick Controls và Kirigami.

```bash
qt_bin="$(qtpaths6 --query QT_INSTALL_BINS)"
"$qt_bin/qmllint" plasmoid/contents/ui/*.qml
QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software \
  "$qt_bin/qmltestrunner" -input tests
QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software QT_SCALE_FACTOR=2 \
  "$qt_bin/qmltestrunner" -input tests
```

Bộ test kiểm tra CRUD, Description nhiều dòng tiếng Việt, hạn không hợp lệ, hiển thị task 1.0, tiến độ, ngữ cảnh xóa, thao tác bàn phím, trạng thái trống, thu gọn nhóm, theme và ba kích thước 260 × 280, 340 × 440 và 400 × 620.

Để kiểm tra trong phiên Desktop, thử thay đổi kích thước, cuộn danh sách, thử mở dropdown và menu trong cả Light lẫn Dark, rồi đăng xuất và đăng nhập để kiểm tra task, giao diện, vị trí và kích thước vẫn được Plasma giữ. Nếu có màn hình mật độ điểm ảnh khác nhau, kéo widget hoặc Desktop thử sang từng màn hình để kiểm tra font, icon và popup.

Tài liệu định dạng gói và cấu hình Plasma. [Plasma widget setup](https://develop.kde.org/docs/plasma/widget/setup/), [widget configuration](https://develop.kde.org/docs/plasma/widget/configuration/), [Plasma scripting API](https://develop.kde.org/docs/plasma/scripting/api/).
# focus-widget
# focus-widget
