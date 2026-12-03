# Kế hoạch Focus Planner 1.4

1. Giữ nguyên workspace hiện có, sao lưu mã nguồn, hai gói và dữ liệu thật. Audit phát hiện Focus Tasks 1.1.0 vẫn chạy trong Plasma cùng Calendar 1.3.0, dù hai package trên đĩa đều là 1.3.0. Kho 1.3 trống và một task được ghi vào KConfig sau lần nhập đầu.
2. Nâng schema dưới khóa giao dịch hiện tại. Chuyển category cũ sang ID ổn định và nhập ID legacy đến muộn nếu có bản chụp ban đầu để đối chiếu.
3. Dùng registry chung trong filter, Task Editor, Schedule Editor và Calendar. Thêm quản lý category và chuyển task khi xóa.
4. Dùng Tumbler, slider cùng giá trị phút, lịch chọn ngày, preset và preview cho Schedule Editor. Giữ các giờ cũ chưa được sửa và kiểm tra layout compact.
5. Chạy lint, regression, migration và LibPlasma. Cài gói 1.4 tại user scope, xác minh riêng package đã cài và runtime Desktop.
