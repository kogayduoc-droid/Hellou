# Dịch Bàn Phím — bản thử nghiệm iOS

Một dự án SwiftUI + custom keyboard extension, lấy cảm hứng từ trải nghiệm dịch và bàn phím của Translate Now; không dùng thương hiệu hay mã nguồn của ứng dụng đó.

## Cần có
- Máy Mac, Xcode 16 trở lên, iPhone/iPad chạy iOS 18 trở lên và tài khoản Apple để ký ứng dụng.
- XcodeGen: `brew install xcodegen`.
- Thử dịch trên thiết bị thật; Translation framework có thể không hoạt động trên Simulator.

## Tạo và chạy
1. Trong Terminal, vào thư mục dự án, chạy `xcodegen generate`.
2. Mở `DichBanPhim.xcodeproj`. Trong Signing & Capabilities chọn Team cho cả target DichBanPhim và Keyboard. Đổi bundle identifier của cả hai thành ID duy nhất, trong đó ID của Keyboard có tiền tố là ID app, ví dụ `com.tenban.DichBanPhim` và `com.tenban.DichBanPhim.Keyboard`.
3. Chạy scheme DichBanPhim trên iPhone. Trong app chọn cặp ngôn ngữ và thử dịch; chấp nhận tải dữ liệu khi iOS yêu cầu. Việc tải ban đầu cần Internet.
4. Mở Cài đặt → Cài đặt chung → Bàn phím → Bàn phím → Thêm bàn phím mới → Dịch Bàn Phím. Trong một ô nhập của ứng dụng khác, chuyển sang bàn phím mới bằng phím hình quả địa cầu.
5. Gõ vào vùng nháp trên bàn phím → Dịch → Chèn. Bản dịch chỉ được chèn khi nhấn Chèn. Nút 🌐 chuyển sang bàn phím tiếp theo.

## Giới hạn quan trọng
- Apple Translation dùng mô hình trên thiết bị sau khi tải, nhưng Apple quyết định danh sách ngôn ngữ/cặp hỗ trợ theo hệ điều hành và thiết bị. Các lựa chọn trong giao diện không đảm bảo cặp tương ứng khả dụng; đặc biệt cần kiểm tra tiếng Việt. Nếu không hỗ trợ thì phải tích hợp bộ máy dịch offline khác để đạt yêu cầu tiếng Việt.
- Bàn phím là bản thử nghiệm QWERTY cơ bản, chưa có bộ gõ tiếng Việt có dấu, số/ký hiệu đầy đủ, tự sửa, giữ phím 🌐 để hiện menu bàn phím, hay khả năng thay thế văn bản đã nhập trong ứng dụng. Bạn có thể dùng ứng dụng chính nhập tiếng Việt bằng bàn phím hệ thống để thử dịch.
- Phần dịch trong keyboard extension và hộp thoại tải ngôn ngữ phải kiểm thử trên thiết bị thật; nếu iOS không trình bày được hộp thoại trong extension, hãy chuẩn bị cặp ngôn ngữ trong app chính trước. Không đảm bảo hoạt động trên mọi thiết bị.
- iOS có thể thay bàn phím bên thứ ba bằng bàn phím hệ thống trong trường mật khẩu, trường số điện thoại hoặc ứng dụng từ chối bàn phím tùy chỉnh.
- Dịch ngoại tuyến không cần Full Access. Dịch trực tuyến trong bàn phím cần bật Full Access (Cài đặt → Bàn phím → Dịch Bàn Phím → Allow Full Access) vì extension cần mạng; khi ngoại tuyến lỗi, bàn phím tự thử online. Không có máy chủ, tài khoản hay theo dõi do dự án này triển khai ngoài MyMemory khi bật Online. Apple quản lý mô hình dịch và việc tải chúng.
- Chưa có dịch camera, giọng nói, lịch sử, mua hàng, hay tính năng thương mại như ứng dụng tham khảo. Chưa được build hoặc kiểm thử trên Xcode/thiết bị trong môi trường tạo mã này.

## Tạo IPA bằng GitHub Actions
1. Tạo repository GitHub mới. Tải **nội dung bên trong** thư mục `DichBanPhim` lên thư mục gốc repository, bao gồm `.github/workflows/build.yml` (thư mục `.github` có thể bị ẩn). Ở gốc phải có `project.yml`, `App`, `Keyboard` và `.github`.
2. Push lên nhánh `main`, hoặc vào **Actions → Build unsigned iOS IPA → Run workflow** để chạy thủ công. Nếu Actions bị tắt, bật trong Settings → Actions.
3. Chờ workflow thành công, vào **Releases** ở cột phải repository và tải thẳng file `DichBanPhim-unsigned.ipa` (không cần giải nén zip). Cách cũ vẫn dùng được: mở lần chạy và tải artifact **DichBanPhim-unsigned-ipa** ở cuối trang, giải nén để lấy IPA.
4. IPA này **chưa ký**. Không thể cài trực tiếp hoặc đưa lên App Store: cần ký cả app và keyboard extension bằng chứng chỉ và provisioning profile phù hợp, với bundle ID hợp lệ. Có thể dùng công cụ ký/sideload tương thích và tài khoản Apple của bạn; khả năng ký extension phụ thuộc công cụ và profile. Phân phối TestFlight/App Store cần archive/export có ký qua Xcode và tài khoản Apple Developer phù hợp.

Workflow chưa được chạy thử trong môi trường này. Nếu build thất bại, mở bước Build unsigned app trong Actions và gửi log lỗi để sửa. GitHub thay đổi ảnh máy chủ theo thời gian; nếu Xcode 16.4 không còn ở đường dẫn cố định, chọn phiên bản Xcode khác có sẵn trên runner.

## Giao diện và LiveContainer
Giao diện app và bàn phím tự đổi nền, thẻ và màu chữ theo chế độ sáng/tối của iOS; bàn phím dùng màu giống bàn phím hệ thống (nền xám/đen, phím trắng/xám đậm). Bản dịch có nút Sao chép ở góc phải. LiveContainer là môi trường chạy không chính thức: không đảm bảo Translation framework hoặc keyboard extension hoạt động; extension thường cần được cài và ký như một phần của app iOS thông thường. Tính tương thích chưa được thử trong LiveContainer. Không cần Full Access để dùng nút sao chép trong app chính; chỉ cần khi dịch online trong bàn phím.

## Nhiều ngôn ngữ và chế độ trực tuyến
Ứng dụng có danh sách 32 lựa chọn ngôn ngữ, không phải tất cả ngôn ngữ trên thế giới. Chọn công tắc MyMemory để thử dịch trực tuyến, kể cả tiếng Việt. Văn bản được gửi đến máy chủ MyMemory (Translated); không nhập thông tin nhạy cảm. Dịch vụ bên thứ ba có hạn mức và tối đa 500 byte mỗi yêu cầu, có thể thay đổi hoặc không hỗ trợ một số cặp; kiểm tra chính sách và điều khoản của nhà cung cấp trước khi sử dụng/phát hành. Dữ liệu cần Internet. Chế độ ngoại tuyến vẫn dùng Apple Translation và không đảm bảo các ngôn ngữ trong danh sách đều được hỗ trợ. Chưa kiểm thử thực tế trong LiveContainer. Bàn phím mở rộng cũ vẫn nằm trong dự án nhưng không cần dùng để dịch trong app.
