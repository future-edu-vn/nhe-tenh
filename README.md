<img src="logo.svg" width="96" alt="Logo Nhẹ Tênh">

# Nhẹ Tênh

Giúp điện thoại Android và máy tính Windows cũ chạy nhẹ hơn. Miễn phí, không quảng cáo.

| | Nhẹ Tênh Mobile | Nhẹ Tênh PC |
|---|---|---|
| Chạy trên | Android 7 trở lên | Windows 10, 11 |
| Tải về | Tệp `NheTenh.apk` ở mục [Releases](../../releases) | Tệp `NheTenhPC.zip`, giải nén rồi mở `Nhe Tenh PC.bat` |
| Làm được | Tắt ứng dụng rác của hãng, hạn chế ứng dụng ít dùng, giảm hiệu ứng | Dọn tệp rác, gỡ ứng dụng ít dùng, 35 thiết lập tăng tốc và riêng tư, xem app tốn RAM, quản lý khởi động cùng Windows |

Cả hai bản có 5 giao diện để chọn: Phiếu khám, Chữ to, Đồng hồ xe, Trò chuyện, Khối màu; và 13 ngôn ngữ, tự theo ngôn ngữ của máy.

## Nguyên tắc
- Quét chỉ xem. Chỉ xử lý những mục bạn đã tick và xác nhận.
- Có danh sách bảo vệ cho thành phần hệ thống.
- Hoàn tác được: ứng dụng Android đã tắt; mục tự khởi động, tác vụ, ngủ đông và các thiết lập tăng tốc trên PC (trả về đúng giá trị trước khi đổi). **Không** hoàn tác được: tệp đã xóa và ứng dụng đã gỡ.

## Quyền riêng tư
Lần mở đầu, ứng dụng hỏi bạn có đồng ý tự gửi báo lỗi không, và đổi lại được trong Cài đặt.
- **Có gửi:** nội dung lỗi, vị trí lỗi trong mã, đời máy (bản Mobile), phiên bản hệ điều hành và ứng dụng.
- **Không gửi:** danh sách ứng dụng, tài khoản, tên máy, tên người dùng, đường dẫn tệp, vị trí.

Ứng dụng kết nối GitHub để kiểm tra bản mới. Có thể tắt tự cập nhật trong Cài đặt.

## Nhà phát triển
Nhẹ Tênh do **Đặng Ngọc Sơn**, nhà phát triển cá nhân tại Việt Nam, xây dựng. Liên hệ: sondn3105@gmail.com. Đây là dự án cá nhân, không thuộc hãng điện thoại, Microsoft hay công ty nào.

Nơi tải chính thức duy nhất là trang [Releases](../../releases) của kho này. Cách nhận biết bản giả: xem [SECURITY.md](SECURITY.md).

Mã nguồn được công khai để ai cũng kiểm chứng được. Tên "Nhẹ Tênh" và logo chỉ dành cho bản chính thức; bản sửa đổi phải dùng tên và logo khác.

## Dành cho người phát triển
- `mobile/` ứng dụng Android, Java thuần. `pc/` ứng dụng Windows, PowerShell và WPF.
- `thu-log/` mã Google Apps Script nhận báo lỗi. `TU-SUA-LOI.md` quy trình tự sửa lỗi.
- Phát hành: tăng `VERSION`, sửa `GHI-CHU.txt`, đẩy lên `main`, rồi bấm Actions > Nhẹ Tênh > Run workflow.

Chế độ tự động trên Android dùng [Shizuku-API](https://github.com/RikkaApps/Shizuku-API) (giấy phép MIT).

Trang Công cụ của bản PC tham khảo ý tưởng tính năng từ [optimizerDuck](https://github.com/itsfatduck/optimizerDuck); mã nguồn được viết riêng, không dùng mã của dự án đó.
