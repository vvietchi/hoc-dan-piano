# App Học đàn cho iPad (cài qua TestFlight)

App này bọc trang Học đàn trong một ứng dụng iPad riêng, để nối thẳng đàn piano điện qua **cáp USB hoặc Bluetooth MIDI** mà không cần app trình duyệt khác. Trang được tải từ `https://vvietchi.github.io/hoc-dan-piano/`, nên khi trang web được cập nhật thì app cũng có bản mới. Khi không có mạng, app mở bản trang kèm sẵn trong app.

## Cần có

- Máy Mac có Xcode 15 trở lên.
- Tài khoản Apple Developer (gói trả phí của Apple) để tải lên App Store Connect và mời người thử qua TestFlight.
- XcodeGen để tạo file dự án: `brew install xcodegen`.

## Các bước

1. Tải kho này về Mac: `git clone https://github.com/vvietchi/hoc-dan-piano` rồi `cd hoc-dan-piano/ios/HocDan`.
2. Chạy `xcodegen` để tạo `HocDan.xcodeproj`, rồi mở file đó bằng Xcode.
3. Chọn target **HocDan** > **Signing & Capabilities**, chọn **Team** là tài khoản Apple Developer. Nếu mã app `vn.vvietchi.hocdan` đã có người dùng, đổi sang mã khác.
4. Cắm iPad vào Mac, chọn iPad làm đích, bấm **Run** để thử trực tiếp (không cần TestFlight).
5. Để phát qua TestFlight: tạo app mới trong App Store Connect với cùng mã app, rồi trong Xcode chọn đích **Any iOS Device**, vào **Product > Archive**, sau đó **Distribute App > App Store Connect > Upload**.
6. Khi bản tải lên xử lý xong (thường vài chục phút), vào App Store Connect > TestFlight, thêm email người thử. Người thử cài app **TestFlight** trên iPad và bấm lời mời.

## App làm gì

- `MIDIBridge.swift` nghe mọi đàn MIDI đang nối (USB hoặc Bluetooth) bằng CoreMIDI.
- `web/midi-shim.js` cho trang dùng `navigator.requestMIDIAccess` như trên Chrome, nên nút **Kết nối đàn** của trang chạy bình thường.
- Mục **Trình độ > Ghép đàn** mở màn hình ghép Bluetooth MIDI của iPad.
- Micro vẫn dùng được khi không nối dây.

Khi sửa trang web, chép `index.html` mới vào `ios/HocDan/web/` để bản không có mạng cũng được cập nhật.
