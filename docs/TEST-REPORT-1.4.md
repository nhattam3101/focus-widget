# Báo cáo kiểm thử Focus Planner 1.4.0

Fedora 45, Plasma 6.8.3, Qt 6.11.2, Wayland. Nhánh `feat/weekly-planner`.

| Kiểm tra | Kết quả |
| --- | --- |
| QML lint | Sạch trên cả hai gói staging |
| Regression và UI | 10 ca Focus Tasks và 9 ca Calendar ở mỗi mức scale 1, 1,25, 1,5 và 2. Giữ CRUD, progress, theme, lịch chồng, All Day, resize lịch và Undo. Thêm category, UI wheel, slider, keyboard, preset, Date Picker, qua nửa đêm, thời gian cũ ngoài mốc và Cancel |
| Kho dữ liệu | 14 lượt. Authored fixtures xác minh legacy malformed, nhập muộn, restart không duplicate, giữ task đã xóa, giữ bản chỉnh sửa mới, registry persist, hai tiến trình tạo 24 ID khác nhau và tiến trình đọc nhận qua watcher, file hỏng và phục hồi |
| Bản sao dữ liệu tài khoản | Chạy migration hai lần. Giữ nguyên tất cả trường của hai task cũ ngoài cách biểu diễn category. Giữ nguyên hai schedule. Thêm đúng một task legacy vào Daily, không tạo schedule |
| LibPlasma | Harness tải full representation của hai gói và một instance Focus Tasks bổ sung. Quick Add thực qua control trên gói đóng gói và tạo task/lịch từ repo Calendar đều cập nhật qua watcher. Đạt trên offscreen và cửa sổ Wayland với dữ liệu thử cô lập |
| Cài đặt và rollback | Profile thử nâng hai gói 1.3 lên 1.4.0 và rollback về 1.3.0. So sánh kho dữ liệu trong profile trước/sau package rollback |
| Desktop tài khoản | Hai package 1.4.0 đã cài user scope. Plasma Shell vẫn báo cả hai runtime 1.3.0, ID 1221 và 1222 trên screen 0 với vị trí hiện tại. Migration thật và thao tác trên Desktop sẽ chạy khi cả hai instance nạp 1.4 sau đăng nhập lại |

Qt Quick Test báo **134 mục đạt, 0 lỗi**, tính cả setup/cleanup. Một số ca Focus Tasks có thông báo mức *info* khi test Loader hủy ngữ cảnh trong lúc Qt còn tạo delegate. Harness Native tải và chạy các widget với dữ liệu cô lập. Chưa thực hiện restart Plasma, kéo giữa hai màn hình thật, hoặc đo riêng touchpad trên từng màn hình.

## Audit sự cố đồng bộ

Khi lỗi xuất hiện, KConfig của Focus Tasks chứa một task legacy được ghi muộn mà `planner.json` chưa có. D-Bus báo Focus Tasks live 1.1.0 và Calendar live 1.3.0, mặc dù trên đĩa cả hai package là 1.3.0. Calendar đã tạo kho trước khi phiên bản cũ ghi thêm task. Bộ lọc Unscheduled chỉ đọc kho chung, vì vậy không có task để hiển thị. Kiểm thử 1.3 ban đầu dùng hai instance mới do LibPlasma nạp, không mô phỏng shell giữ QML 1.1 sau upgrade.

Fixture 1.4 kiểm tra quy tắc bảo toàn dữ liệu bằng cách đối chiếu KConfig lúc migration lần đầu, KConfig hiện tại và kho schema 1. Migration thực tế được dời tới lần cả hai widget nạp 1.4 để tránh thay schema khi runtime 1.3 đang hoạt động.

## Tài nguyên và ảnh

So sánh từng byte hai logo trong assets, trong package và với ảnh người dùng cung cấp trong Downloads. Ảnh UI được capture từ harness LibPlasma offscreen. [Calendar Light](screenshots/1.4/planner-light.png), [Calendar Dark](screenshots/1.4/planner-dark.png), [Schedule Editor Light](screenshots/1.4/schedule-editor-light.png), [Schedule Editor Dark](screenshots/1.4/schedule-editor-dark.png), [Category Editor](screenshots/1.4/category-editor-light.png).
