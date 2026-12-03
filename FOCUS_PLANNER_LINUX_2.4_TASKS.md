# Focus Planner Linux 2.4 — Implementation Tasks & Windows Parity

## 1. Mission / phạm vi đã chốt

Triển khai trực tiếp trên Fedora KDE Plasma sau khi phiên Windows 2.4 hoàn tất. Mục tiêu là đồng bộ chất lượng UI và tính năng của Windows sang Linux, **chỉ giữ hai Plasmoid: Focus Tasks và Weekly Planner**. Không port Focus Board/Corkboard, không tạo widget thứ ba, không đưa toolbar, board layout, note resize, Polaroid Board hoặc board settings vào UI Linux. Không xóa source/asset Corkboard của Windows khỏi repository chung.

- Workspace dự kiến: `~/dev/focus-widget` (xác nhận bằng `pwd`).
- Repository: `https://github.com/nhattam3101/focus-widget`.
- Stack: C++/Qt 6, QML, JS, CMake, KDE Plasma 6/Kirigami, Wayland; dùng toolchain Fedora đã có, không áp phiên bản SDK/MinGW Windows lên Linux.
- Target đề xuất: `2.4.0-beta.1` hoặc version thống nhất với Windows đã hoàn thiện; kiểm tra quy ước metadata thực tế.
- Windows 2.4 là nguồn tham chiếu, **chưa được xác nhận hoàn tất hoặc push tại thời điểm viết file này**. Không giả định mọi feature trong plan Windows đã hoạt động.
- Không audit toàn bộ, không rewrite, không full regression suite, không tự commit/push/merge/publish.

## 2. P0 — Nhận source mới an toàn

- [ ] Đọc `HANDOFF.md` hiện tại và nếu có `FOCUS_PLANNER_2.4_MASTER_HANDOFF.md` để biết những phần đã hoàn thành; chỉ đọc source liên quan.
- [ ] Kiểm tra `git status --short --branch`, remotes, tags/branches và commit Windows mới nhất. `git fetch origin` nếu cần; không reset hard, không ghi đè thay đổi local, không merge mù toàn bộ nhánh Windows. Nhánh Windows trước đây là `feat/windows-support`, xác nhận nhánh/tag thực tế.
- [ ] Tái sử dụng shared core, theme registry, QML, SVG, sticker và poster implementation từ Windows đã hoàn thành; tích hợp có chọn lọc, giữ Linux adapter và CMake targets. Nếu Windows chưa push, triển khai các phần độc lập có thể làm từ nguồn Linux hiện có; ghi rõ feature nào chưa có source để port. Không giả mạo parity.
- [ ] Giữ nguyên hai plugin ID đang dùng (`io.github.nhattam3101.focustasks`, `io.github.nhattam3101.weeklycalendar`, xác nhận metadata), instance IDs và vị trí widget; giữ KDE native move/resize và panel/desktop behavior. Không port Win32 hit testing, frameless window adapter, tray, Inno Setup hay Windows installer.
- [ ] Không chạy agent khác cùng ghi workspace/build; không cài lại toolchain nếu build hiện có hoạt động.

## 3. P0 — Dữ liệu và đồng bộ

- [ ] Xác định kho dữ liệu Linux thực tế từ repository/config, không dùng đường dẫn AppData Windows. Giữ dữ liệu task, schedule, category, priority, settings, theme, recurrence exceptions, completion, poster refs và geometry.
- [ ] Nếu Linux còn schema 2, port migration schema 3 đã có hoặc schema mới thực tế từ Windows nếu cần. Backup timestamped trước migration thật, xác minh nội dung/hash, atomic write, locking, idempotent migration; thử trên profile tạm trước. Không reset dữ liệu để demo. Không cho instance cũ ghi vào kho schema mới.
- [ ] Hai widget đọc/ghi chung repository; Quick Add tạo một task duy nhất và xuất hiện ở Unscheduled nếu chưa có lịch. Sửa tên/category, gán lịch, tick Done, xóa task phải phản ánh ở cả hai.
- [ ] Nếu storage chung có board-only fields, bảo toàn dữ liệu/forward compatibility theo thiết kế repository; không expose chúng trên Linux và không xóa dữ liệu vô cớ.
- [ ] Shared storage chỉ đồng bộ giữa widget trên cùng máy; không triển khai cloud hoặc Windows–Linux live sync trong đợt này.

## 4. P1 — Recurring Schedule parity

- [ ] Tái sử dụng shared recurrence engine và API đã có; hỗ trợ Does not repeat, Daily, Weekly, Weekdays, Monthly, Custom; interval N, Mon–Sun, Never/Until date/After N.
- [ ] Sinh occurrence theo date range, stable IDs, không materialize vô hạn record. Giữ lịch đơn, nhiều lịch cho một task, all-day, overnight; monthly missing day skip nếu đó là behavior hiện có.
- [ ] Mỗi occurrence Done độc lập; Focus Tasks hiển thị occurrence theo scope ngày hợp lý, không tick cả series và không liệt kê vô hạn task tương lai.
- [ ] Edit/delete scope This event / This and following / All events; bảo toàn history, exceptions, Undo khi có; bulk actions không vô tình xóa series. Không làm mất exceptions khi sửa ngày nếu có thể tránh; nếu còn giới hạn, ghi rõ.
- [ ] Schedule Editor có repeat picker, capsule weekdays, end options, recurrence summary, wheel time picker, 15-minute slider, date picker, duration presets; popup scroll/responsive, contrast và UTF-8 đúng.

## 5. P1 — Calendar Drag-to-Create

- [ ] Week/Day View: nhấn giữ chuột trái ở vùng timeline trống 01:00, kéo đến 09:00, thả mở editor đúng ngày và giờ (8h). Chỉ ghi task/schedule khi Save.
- [ ] Hỗ trợ kéo ngược, snap 15 phút, min 15 phút, live preview có start/end/duration, auto-scroll gần mép trên/dưới dùng content coordinates, giữ ngày bắt đầu, xử lý 24:00.
- [ ] Double-click ô trống tạo mặc định 60 phút (clamp cuối ngày); single-click không tạo; Esc/Cancel không ghi record.
- [ ] Phân biệt gesture: timeline trống=create, event body=move event, event edge=resize, wheel=scroll; không chặn event/checkbox/menu; không chiếm gesture di chuyển widget của KDE Plasma.
- [ ] Tái sử dụng editor và repository, hỗ trợ recurrence/category/poster và đồng bộ Focus Tasks.

## 6. P1 — Solid Event Cards & Task Accents

- [ ] Mặc định Solid: fill category opaque, radius 6–8 logical px, title semibold, time rõ, icon category/repeat, poster thumbnail nếu đủ chỗ. Timeline nền nhẹ nhưng event nổi bật.
- [ ] Palette default đề xuất: Daily `#D97706`, University `#7C3AED`, Code `#2563EB`, Sport `#16834A`; Custom dùng màu người dùng chọn. Không ghi đè registry/màu custom hiện có; nếu không phân biệt được default/custom, giữ màu hiện có và tăng độ rõ.
- [ ] Text trắng/đen theo contrast (mục tiêu WCAG AA 4.5:1 cho chữ thường), hover/selected rõ; Done giữ màu với check/strikethrough, không làm mờ cả card. Event ngắn ưu tiên title/time, clip metadata hợp lý.
- [ ] Appearance Studio Settings: Solid (default), Pastel, Outline, Liquid Glass; live preview, lưu/reload, Week/Day, Light/Dark/System và mọi theme. Không đổi category colors khi đổi theme.
- [ ] Focus Tasks: category accent rõ, text contrast, không biến toàn bộ list thành các khối màu đặc; giữ Quick Add, filters, progress ring, bulk actions.

## 7. P1 — Appearance Studio & 8 theme identities

- [ ] Đồng bộ toàn bộ 20 theme từ Windows hoàn thiện, giữ Automatic/Manual, Light/Dark/Follow System, Minimal/Standard/Festive, greeting, seasonal decorations và animation mặc định off. Giữ Go to Date nếu source mới đã có; không giảm chất lượng theme đã đẹp như Christmas/Tết.
- [ ] Tám theme dưới đây phải có bản sắc riêng thực tế trong cả hai widget, không chỉ thay màu/preview:

| Theme | Art direction |
|---|---|
| Monochrome | Núi grayscale, hình học tối giản, mèo đen trắng |
| Nord | Núi tuyết, rừng thông, cực quang, xanh băng |
| Matcha | Lá trà, tre, bát matcha, mèo uống trà |
| Cyberpunk | Skyline neon cyan/tím, circuit, digital grid |
| Developer | Terminal, code, laptop, mèo lập trình |
| Coffee | Cốc/hạt cà phê, sách, đèn bàn, kraft |
| Lavender | Hoa oải hương, bướm, đồi tím, mèo ngủ |
| Midnight Galaxy | Trăng, sao, hành tinh, chòm sao, mèo phi hành gia |

- [ ] Illustrated Header riêng, corner artwork, subtle background motif, empty state, theme stickers và gallery preview đúng artwork thực tế. Minimal chỉ trang trí nhỏ; Standard header + accent; Festive trang trí đầy đủ có kiểm soát. Không che chữ, control, timeline; không làm header quá cao ở Compact.
- [ ] Tái sử dụng registry/tokens/SeasonalHeader/Appearance Studio; SVG local, cache hợp lý. Không tạo Theme Engine mới. Giữ category identity độc lập với theme.
- [ ] Đồng bộ UI polish: dropdown/popup rounded, hover/selected/focus contrast, selected checkmark, spacing, responsive layout; sửa mojibake bằng UTF-8 hoặc SVG icons. Không rewrite các editor đang tốt.

## 8. P1 — Extended Cute Sticker Pack

- [ ] Tái sử dụng 50–60 sticker từ Windows (bao gồm 14 ID cũ); nếu chưa đủ, bổ sung asset riêng theo phong cách kawaii pastel, warm outline, transparent background, SVG local, không dùng emoji hệ điều hành thay cho artwork.
- Cats: ngủ, code, đọc sách, học, cà phê, matcha, tai nghe, vươn vai, vui, lười, trong hộp, ôm tim, phi hành gia, tốt nghiệp, cây xanh, cuộn len.
- Stationery: ghim, paperclip, binder clip, bút, highlighter, washi tape, giấy note, notebook, calendar, Polaroid, bookmark.
- Productivity: laptop, code, terminal, sách, graduation cap, university, tạ, bóng, target, trophy, clock, hourglass, checklist, bell, completion.
- Cozy/Nature: coffee, matcha, tea, cây chậu, lá, hoa, lavender, sakura, tim, sao, trăng, sparkle, chân mèo, mây, đèn bàn, hành tinh.
- [ ] Sticker Picker dùng trong Task/Schedule Editor hoặc menu task/event phù hợp: All/Cats/Stationery/Study/Productivity/Nature/Cozy, preview, chọn/đổi/xóa, lưu ID ổn định, fallback nếu asset thiếu. Hiển thị sticker nhỏ ở task/event khi đủ chỗ; theme decorations là visual-only; không tạo task giả. Không cần board để sử dụng sticker.
- [ ] Không nhúng nguyên sheet làm icon, không lấy asset không rõ license. Nếu có `design-reference/theme-gallery-concept.png`, `cute-stickers-collection.png`, `cute-cat-stickers.png` thì dùng làm tham chiếu; nếu thiếu vẫn tiếp tục từ source và mô tả.

## 9. P1 — Event Poster & Today Highlight (không phụ thuộc Board)

- [ ] Add/Change/Remove Poster trong Task Editor và Schedule Editor. Import local file bằng dialog phù hợp Plasma, copy vào kho assets riêng theo XDG/app data, dùng relative ID/path, thumbnail/cache; không phụ thuộc file nguồn. Kiểm tra định dạng/kích thước/giới hạn giải mã; fallback ảnh mất/hỏng. Không xóa asset còn tham chiếu.
- [ ] Focus Tasks hiển thị thumbnail nhẹ trên task card; Calendar Event có poster preview khi đủ kích thước, event ngắn ưu tiên title/time. Poster không làm chữ khó đọc.
- [ ] Today Highlight là banner nhỏ tùy bật/tắt trong Focus Tasks hoặc Weekly Planner theo bố cục phù hợp, chọn event có poster trong ngày (ưu tiên do user chọn nếu source có, fallback ổn định). Không có poster thì ẩn, không chiếm diện tích. Không cần tạo Focus Board để hiển thị.
- [ ] Poster riêng cho occurrence, fallback series/task; giữ scope chỉnh sửa/xóa và Done riêng. Lưu/reload và đồng bộ hai widget; không đóng gói ảnh cá nhân.

## 10. Execution order — một session, không audit dài

1. Kiểm tra branch/source và handoff liên quan; tích hợp Windows shared changes có chọn lọc.
2. Shared data/migration + recurrence parity nếu Linux thiếu.
3. Calendar Drag-to-Create + Solid Cards + style settings.
4. Appearance Studio + 8 theme artwork + Sticker Pack.
5. Poster + Today Highlight và UI consistency giữa hai widget.
6. Focused tests trên dữ liệu cô lập; build/package/install Linux một lần cuối (incremental build khi cần để sửa lỗi).
7. Cập nhật HANDOFF.md với phần hoàn thành/chưa hoàn thành.

Không đọc lặp source, không planning dài, không full suite, không benchmark/screenshot không cần thiết. Chỉ đọc module cần thiết rồi sửa trực tiếp. Nếu bị hạn mức, ưu tiên data safety, Calendar interaction, Solid Cards rồi theme/sticker/poster; giữ source buildable và ghi phần còn thiếu. Không dừng chỉ sau audit/backup. Nếu có blocker thực sự, báo cụ thể, không tắt security.

## 11. Focused acceptance checklist

- [ ] Migration giữ dữ liệu, idempotent, backup có thể phục hồi; không có instance cũ cùng ghi.
- [ ] Quick Add và Unscheduled đồng bộ; recurrence tuần sau xuất hiện, Done tuần này không tick tuần sau.
- [ ] Kéo 01:00–09:00, kéo ngược, Esc/Cancel, auto-scroll và double-click hoạt động; event move/resize không xung đột KDE move/resize.
- [ ] Solid card rõ nét, Done vẫn dễ đọc; bốn style lưu/reload; custom colors giữ nguyên.
- [ ] 20 theme có thể chọn, tám theme có artwork thực tế; preview đúng, Light/Dark/Compact không che control.
- [ ] Sticker picker có asset riêng, lựa chọn lưu/reload; poster import/thumbnail/Today Highlight/occurrence override hoạt động, fallback ảnh lỗi.
- [ ] Hai Plasmoid chạy trên Plasma/Wayland; không có Corkboard widget mới, không thay đổi layout Desktop ngoài phạm vi cài cập nhật.
- [ ] QML lint/runtime smoke và focused core tests thực chạy; không coi build pass là UI pass. Nếu không có GUI automation, ghi rõ manual checks cần user xác nhận.

## 12. Linux build & deployment

- Dùng CMake/Qt/KDE dependencies hiện có và script Linux của repository. Kiểm tra cách dùng script trước khi chạy; lệnh trước đây: `cd ~/dev/focus-widget && ./scripts/install-user.sh --package-only`. Nếu thay shared C++ module, phải build/install cả module cần thiết; không dùng package-only nếu nó bỏ qua binary mới.
- Backup packages/config/data trước cài theo cơ chế sẵn có; cài user scope, tránh sudo nếu không cần. Giữ plugin IDs và widget positions. Không reset Plasma config, không tự logout/restart shell khi user đang làm việc.
- Nếu Plasma vẫn giữ instance cũ, hướng dẫn user lưu công việc rồi logout/login để nạp package mới; xác minh installed version và live version sau reload. Không claim đã kiểm tra live nếu chưa làm được.
- Cung cấp lệnh update chính xác theo script hiện tại và lệnh rollback với đường dẫn backup thực tế; nêu hạn chế rollback schema nếu có. Không dùng đường dẫn giả.
- Không build Windows EXE/ZIP/Installer trên Linux trong task này. Không sửa hoặc phá Windows target. Không claim Windows build pass nếu chưa chạy.
- Không tự push/merge/publish; không commit SDK, build artifacts, private planner data, poster cá nhân hoặc backups.

## 13. Out of scope / backlog

Corkboard/Focus Board là Windows-only theo yêu cầu user. Check for Updates (2.5), reminders, monthly calendar, archive/history, Google Calendar Sync không thuộc task này. Không triển khai cloud sync hoặc thay đổi kiến trúc nền tảng.

## 14. Final report

Báo cáo ngắn: source branch/commit tham chiếu, features đã port và phần chưa có nguồn, files chính, migration/backup, tests đã chạy, Linux build/install/version, live version nếu xác minh, lệnh update/rollback thực tế, manual verification còn thiếu, blockers/known limitations. Cập nhật HANDOFF.md. Không tự push GitHub.

**Start implementation now. Không chỉ đọc file, lập plan rồi kết thúc.**
