# Di chuyển và phục hồi dữ liệu

Lần đầu widget 1.3 khởi tạo kho, repository lấy lock và sao lưu nguyên bản tệp KConfig Plasma vào `legacy-appletsrc.backup`. Sau đó đọc `tasksJson` từ các nhóm applet có ID Focus Tasks, bao gồm các desktop, activity và màn hình nằm trong tệp đó. Migration giữ ID, các trường nội dung và trạng thái Done. Timestamp cũ chưa được ghi sẽ để trống. Deadline giữ nguyên và task nhập từ applet cũ bắt đầu với 0 schedule.

Hai bản ghi có cùng ID và các trường giống nhau được nhập một lần. Nếu các bản sao có cùng ID nhưng nội dung khác nhau, hoặc JSON trong instance không hợp lệ, migration báo lỗi và chưa tạo kho 1.3. File KConfig gốc và bản sao vẫn còn. Sau khi xử lý xung đột trên KConfig khi Plasma đã đóng, mở lại Plasmoid để chạy migration. Nếu kho 1.3 hợp lệ đã tồn tại, repository dùng kho đó khi chạy lại.

## Cập nhật an toàn

Installer in thư mục backup riêng trong `${XDG_STATE_HOME:-$HOME/.local/state}/focus-planner/backups`. Thư mục có các gói cũ, KConfig được dùng để kiểm tra và các file dữ liệu 1.3 đã tồn tại lúc sao lưu. Với phiên đang chạy Focus Tasks 1.1, đăng xuất rồi đăng nhập trước khi mở Weekly Calendar để lần import đầu đọc cấu hình đã được Plasma lưu. Không xóa instance cũ trong lúc cập nhật.

## Rollback package

Chạy `./scripts/install-user.sh --rollback /duong/dan/backup` rồi đăng xuất và đăng nhập. Lệnh sao lưu trạng thái package hiện tại trước khi quay lại bộ package cũ. Theme, vị trí và KConfig gốc không cần được phục hồi nếu vẫn giữ instance. Focus Tasks 1.1 đọc bản task theo KConfig tại thời điểm chuyển đổi. Các thay đổi mới và lịch 1.3 vẫn ở kho chung và xuất hiện khi cài lại 1.3.

## Phục hồi kho 1.3

Nếu applet báo kho không đọc được, đóng các instance ứng dụng đang dùng repo, giữ file lỗi để kiểm tra và thay bằng bản đã xác minh. Dùng `planner.previous.json` để khôi phục trạng thái trước giao dịch gần nhất, hoặc chọn một bản `planner.json` từ thư mục backup. Việc phục hồi có thể quay lại trước các thay đổi mới nhất.

```bash
umask 077
data="${XDG_DATA_HOME:-$HOME/.local/share}/focus-planner"
source="$data/planner.previous.json"
if test -s "$source"; then
    recovered="$(mktemp "$data/.recovered.XXXXXXXX")"
    cp -- "$source" "$recovered" &&
        { test ! -e "$data/planner.json" || cp -a -- "$data/planner.json" "$recovered.damaged"; } &&
        mv -- "$recovered" "$data/planner.json"
fi
```

Mở lại widget và kiểm tra task cùng lịch. Nếu dùng bản từ installer, thay `source` bằng đường dẫn `data/planner.json` trong backup. Tránh ghi đè toàn bộ tệp cấu hình Plasma vì tệp đó chứa các desktop và applet khác.

## Upgrade từ Focus Planner 1.3 sang 1.4

Lần đầu tải 1.4, cả hai widget dùng cùng khóa để chuyển schema 1 sang schema 2. Giữ ID task và schedule, nội dung, deadline và trạng thái. `Personal` thành Daily, `Study` thành University, `Work` thành Code. Tên khác được tạo thành category tùy chỉnh. Bản gốc nằm trong `planner.schema1.backup`.

Nếu Calendar 1.3 đã tạo kho trong khi Focus Tasks 1.1 vẫn ghi vào KConfig, lần nâng cấp sẽ dùng `legacy-appletsrc.backup` ban đầu để phân biệt ID đã nhập với ID mới. Các ID đã thấy ban đầu không được phục hồi vì người dùng có thể đã xóa chúng. Các ID đang có trong kho giữ phiên bản hiện tại. Bản sao KConfig lúc nâng cấp nằm trong `legacy-appletsrc.pre14.backup`. Nếu thiếu bản đối chiếu ở một kho 1.3 đã có, quá trình nâng cấp giữ kho 1.3 làm nguồn. Sau khi cài, đăng xuất và đăng nhập một lần để cả hai instance tải cùng bản 1.4.

### Quay lại schema 1

Lệnh `--rollback` phục hồi package. Nếu kho đã lên schema 2, Focus Planner 1.3 cần bản schema 1. Khi Plasma đã đăng xuất, chạy lệnh sau từ TTY. Lệnh giữ một bản sao schema 2 riêng, rồi mới khôi phục schema 1. Giữ bản sao schema 2 để lấy lại các thay đổi phát sinh trên 1.4.

```bash
umask 077
data="${XDG_DATA_HOME:-$HOME/.local/share}/focus-planner"
if test -s "$data/planner.schema1.backup"; then
    saved="$(mktemp "$data/planner.saved-v2.XXXXXXXX")" &&
        cp -- "$data/planner.json" "$saved" &&
        restore="$(mktemp "$data/.restore.XXXXXXXX")" &&
        cp -- "$data/planner.schema1.backup" "$restore" &&
        mv -- "$restore" "$data/planner.json"
fi
```

## Schema 3 và lịch lặp

Lần đầu nạp 2.1, repository lấy cùng khóa ghi để lưu bản schema 2 vào `planner.schema2.backup` và nâng `planner.json` bằng một lần commit atomic. ID, task, category, lịch cũ và tùy chọn theo mùa được giữ nguyên. Mỗi lịch lặp lưu một chuỗi, kèm ngoại lệ và trạng thái hoàn thành theo ngày gốc. Các lần xuất hiện trong lịch được tính từ dữ liệu đó.

Bản 1.4 và 1.5 cần schema 2. Khi quay lại, giữ một bản sao của `planner.json` schema 3 trước, rồi phục hồi `planner.schema2.backup` theo quy trình ở phần phục hồi JSON. Thực hiện khi các widget đã ngừng đọc và ghi kho. Bản schema 2 phản ánh dữ liệu tại thời điểm nâng cấp, vì vậy các thay đổi thực hiện sau lần nâng cấp vẫn nằm trong bản schema 3 đã giữ.
