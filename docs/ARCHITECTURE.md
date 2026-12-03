# ADR 001 · Kho giao dịch chung cho Focus Planner

## Quyết định

Dùng JSON có phiên bản trong `${XDG_DATA_HOME:-$HOME/.local/share}/focus-planner/planner.json`, được quản lý bởi QML plugin Qt Core. Hai applet đóng gói riêng module và QML dùng chung. Mỗi applet tạo một Repository QObject với cùng đường dẫn XDG. Cùng một thiết kế hoạt động cho nhiều engine, màn hình và tiến trình. Không có dịch vụ chạy nền.

```mermaid
flowchart LR
  F[Focus Tasks] --> RF[Repository instance]
  C[Weekly Calendar] --> RC[Repository instance]
  RF <--> S[(planner.json)]
  RC <--> S
  S -. QFileSystemWatcher .-> RF
  S -. QFileSystemWatcher .-> RC
```

## Giao dịch và đồng bộ

Mỗi lệnh ghi lấy `QLockFile` theo đường dẫn kho, đọc lại ảnh chụp mới nhất, áp dụng patch theo ID và kiểm tra cả task lẫn schedule. `QSaveFile` ghi dữ liệu mới vào file tạm cùng thư mục và đổi tên khi commit. Một lần xóa task và schedule hoặc một lần tạo task và schedule vì vậy có chung điểm commit. Snapshot trước lần ghi gần nhất được lưu riêng. Nếu file hiện tại bị hỏng, repository giữ bản đọc gần nhất trong bộ nhớ và khóa ghi cho đến khi có file hợp lệ.

`QFileSystemWatcher` theo dõi thư mục và file. Theo dõi thư mục giúp nhận đổi tên atomic, rồi repository gắn lại watch vào file mới. Thông báo được gộp trong 30 ms, sau đó đọc lại nếu có sự kiện. Instance ghi publish thay đổi ngay sau commit. Task Editor gửi các trường người dùng đã đổi. Nếu hai edit cùng đổi một trường, giao dịch ghi sau quyết định giá trị. Với Complete All, Undo kiểm tra revision riêng của trạng thái để giữ lần chuyển trạng thái mới hơn.

JSON gom được quan hệ và metadata trong một commit đơn giản, phù hợp với tập task cá nhân. Chi phí đọc, xác thực và ghi toàn bộ ảnh chụp tăng theo số bản ghi. SQLite hữu ích nếu sau này kho cần truy vấn lớn hơn hoặc lịch sử dài. Hệ thống tệp phải hỗ trợ khóa và đổi tên atomic. Cách dùng XDG, Qt Core và API repository có thể tái sử dụng trên Windows, nhưng cần thay lựa chọn đường dẫn theo nền tảng, bỏ phụ thuộc KConfig migration khỏi build Windows và xây UI host riêng.

## Thành phần

- `core/` có repository, validation, khóa, persistence, thông báo và migration.
- `plasmoid/contents/ui/Tasks.js` giữ quy tắc trình bày task, filter, progress và patch từ form.
- `CalendarDates.js` dùng giờ địa phương để chia ngày, cắt khối qua nửa đêm và bố trí overlap.
- `Theme.qml`, `TaskEditor.qml`, `ScheduleEditor.qml` và các nút/menu dùng chung được sao chép vào Calendar khi stage. Gói đã cài không phụ thuộc đường dẫn checkout.
- KConfig chỉ tiếp tục lưu theme của từng instance. Khóa `tasksJson` được giữ để đọc migration và hỗ trợ rollback.

Tài liệu Qt và KDE. [QLockFile](https://doc.qt.io/qt-6/qlockfile.html), [QSaveFile](https://doc.qt.io/qt-6/qsavefile.html), [QFileSystemWatcher](https://doc.qt.io/qt-6/qfilesystemwatcher.html), [Plasma scripting API](https://develop.kde.org/docs/plasma/scripting/api/).

## Schema 2 và registry category

Snapshot 1.4 lưu thêm `categories`. `categoryId` tham chiếu một ID ổn định. Kho áp dụng khóa, đọc lại, kiểm tra tên/màu/icon và commit atomic giống task và schedule. Xóa category và chuyển các task sang ID còn lại là một giao dịch, giữ nguyên schedule ID. Undo khôi phục task vào category đầu tiên nếu category gốc đã bị xóa sau thao tác bulk. Hai view quan sát cùng snapshot và derive màu sự kiện từ category của task.

Migration schema 1 sang 2 giữ bản `planner.schema1.backup`. Nếu có bản KConfig ghi nhận lần nhập đầu, so ID của bản đó, KConfig hiện tại và task trong schema 1. Chỉ bản ghi legacy có ID vắng mặt ở cả hai tập được bổ sung. Kho mới tiếp tục hoạt động qua cùng watcher và không nhận ghi từ KConfig sau khi migration hoàn tất.

## Tùy chọn mùa 1.5

Cùng một snapshot schema 2 chứa object tùy chọn `seasonalPreferences`. Cập nhật chỉ patch các khóa thay đổi dưới lock hiện có. Signal riêng giúp thay mùa mà không phát thông báo thay danh sách task, category hay schedule. KConfig vẫn giữ appearance cho từng applet. Lần đầu nạp 1.5 ghi một mảng ID các applet 1.4 để giữ mặc định Light cũ, còn applet mới mặc định Follow System. Kho cũ dùng được với các khóa tùy chọn mới khi rollback package.

`Seasons.js` xác định mùa và palette. `LocalDay` dùng đồng hồ local, Linux realtime timer và watch timezone. QML nạp SVG ở header và Settings, hoàn toàn từ gói nội bộ.
