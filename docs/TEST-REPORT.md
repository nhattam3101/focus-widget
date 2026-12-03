# Báo cáo kiểm thử Focus Planner 1.3.0

## Môi trường và kết quả

Fedora 45, KDE Plasma 6.8.3, KDE Frameworks 6.32 và Qt 6.11.2. Phiên Plasma đang chạy Wayland với hai màn hình 2021 × 1263 pixel logic.

| Kiểm tra | Kết quả |
| --- | --- |
| Focus Tasks 1.1 trước khi sửa | 12 mục Qt Quick Test đạt |
| QML build và lint | Cả hai package build thành công. `qmllint` không báo lỗi hoặc cảnh báo trên QML đóng gói |
| Qt Quick Test | 16 ca chức năng đạt ở mỗi mức scale 1, 1,25, 1,5 và 2. Bao gồm CRUD, bulk/Undo, theme, kích thước compact/standard/expanded, liên kết hai view, lịch trùng, All Day, ranh giới tháng/năm, năm nhuận, menu task và kéo/resize |
| Kho và migration | 11 lượt kiểm thử kho đạt. Bao gồm KConfig đa instance, Done và mô tả tiếng Việt, restart không nhân đôi, legacy lỗi, bản sao cấu hình thật, file hỏng và phục hồi. Hai tiến trình ghi tạo đủ 24 ID khác nhau, và tiến trình đọc nhận đủ 24 qua watcher |
| LibPlasma | Đã tải full representation của cả hai applet từ gói cài, tạo task từ Focus Tasks và từ Calendar, và tải thêm một instance Focus Tasks nhận đủ dữ liệu. Đạt cả hai chế độ offscreen và Wayland với profile cô lập |
| Cài và rollback thử | Nâng cấp 1.1.0 → 1.3.0, cài lại, rollback về 1.1.0, cài riêng Calendar và gỡ từng gói trong profile tách biệt. Dữ liệu chung và tệp cấu hình thử vẫn còn |
| Cài tài khoản KDE | Đã xác nhận metadata 1.3.0 của cả hai gói và backup user-level. Trên Desktop, một Calendar 1.3.0 ở trái một Focus Tasks đang chạy 1.1.0 trên màn hình 0. Lệnh đặt widget phát hiện Calendar có sẵn và dừng trước khi thêm instance |

Qt Quick Test tổng cộng báo **113 mục đạt, 0 lỗi**, tính cả các mục setup và cleanup. Có thể chạy lại bằng `./scripts/test.sh`. LibPlasma harness nằm trong `tests/plasma_smoke.cpp`. Bật `-DFOCUS_PLANNER_PLASMA_TEST=ON` khi cấu hình CMake cho harness. Cài các gói stage vào profile thử nghiệm và chạy harness với `XDG_DATA_HOME`, `XDG_CONFIG_HOME` tách riêng.

Kiểm tra branding 1.3.0 trong profile thử nghiệm cho thấy cả hai PNG đã cài trùng byte với ảnh gốc. Model KDE Add Widgets trên Plasma 6.8.3 phân giải đúng icon của từng widget và Qt tải được cả hai. LibPlasma render cả Light và Dark ở scale 1, 1,25, 1,5 và 2.

## Dữ liệu thật và Desktop

Gói và cấu hình 1.1 đã được sao lưu trước khi chỉnh sửa. Bản sao cấu hình thật có một Focus Tasks instance và 0 khóa task đã lưu. Migration trên bản sao tạo kho schema 1 với 0 task và 0 schedule. Kho thật do Calendar khởi tạo có cùng kết quả và file được giới hạn quyền đọc/ghi chủ sở hữu. Mọi task dùng trong kiểm thử và ảnh đều thuộc profile cô lập.

Desktop báo Focus Tasks ID 1221 tại `1600,52`, kích thước `384 × 560`, và Calendar ID 1222 tại `592,52`, kích thước `720 × 480`. Focus Tasks cần đăng xuất và đăng nhập để dùng QML 1.3 đã cài. Phiên Plasma đang chạy được giữ nguyên. Đã xác minh viewport ở bốn scale offscreen và hai Plasmoid thật trên Wayland. Chưa thao tác thủ công kéo widget giữa hai màn hình vật lý hoặc kiểm tra đồng bộ giữa hai widget trong Desktop của người dùng sau lần đăng nhập lại.

Ảnh từ cửa sổ harness trên Wayland. [Light có lịch](screenshots/planner-light.png), [Dark có lịch](screenshots/planner-dark.png), [trạng thái trống](screenshots/planner-empty.png).

## Giới hạn

Kéo thả trực tiếp từ Focus Tasks sang Calendar chưa được triển khai. Dùng Schedule Editor từ menu của Focus Tasks. Kéo trong Calendar hoạt động trong vùng đang hiển thị và dùng chuột hoặc touchpad. Khi cần chuyển ra ngoài vùng đang nhìn hoặc sang tuần khác, dùng Edit Schedule.

## Tệp triển khai

- Lưu trữ và plugin. `CMakeLists.txt`, `core/{repository.h,repository.cpp,plugin.cpp,qmldir,plugins.qmltypes}`.
- Focus Tasks. `plasmoid/metadata.json`, `plasmoid/contents/ui/{main.qml,FocusView.qml,TaskEditor.qml,TaskRow.qml,Tasks.js,Theme.qml,Glyph.qml,CalendarDates.js,ScheduleEditor.qml}`.
- Weekly Calendar. `calendar-plasmoid/metadata.json`, `calendar-plasmoid/contents/config/main.xml`, `calendar-plasmoid/contents/ui/{main.qml,CalendarView.qml}`.
- Đóng gói, cài và kiểm thử. `scripts/{install-user.sh,stage-packages.sh,place-on-desktop.js,test.sh}`, `tests/{tst_focus.qml,tst_calendar.qml,tst_storage.qml,plasma_smoke.cpp}`.
- Tài liệu và ảnh. `.gitignore`, `README.md`, `SPEC.md`, `CHANGELOG.md`, `docs/{IMPLEMENTATION-PLAN,ARCHITECTURE,CALENDAR-DESIGN,DATA-MIGRATION,TEST-REPORT}.md`, và ba ảnh mới `docs/screenshots/planner-*.png`.
- Thay đổi có sẵn trước khi bắt đầu được giữ, bao gồm `GroupHeader.qml` và `UiMenuItem.qml`.
