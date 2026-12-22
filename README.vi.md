# AudioDiagTS (Tiếng Việt)

> **Ngôn ngữ / Language:** [English](README.md) | **Tiếng Việt**

**Ứng dụng Chẩn đoán Phần cứng Âm thanh & Cảm biến iOS cho TrollStore (iPhone 6s – iPhone 8 Plus)**

`AudioDiagTS` là ứng dụng chẩn đoán SwiftUI/AVFoundation gọn nhẹ dành cho **TrollStore** (iOS 14.0 – 17.0), hỗ trợ build ra file `.tipa` / `.ipa` qua **GitHub Actions** (`macos-15-intel`). Ứng dụng tự nhận diện chính xác đời iPhone (tối ưu cho **iPhone 6s đến iPhone 8 Plus**), lập sơ đồ kiến trúc phần cứng âm thanh (1 loa Mono hay 2 loa Stereo, 3 micro, jack 3.5mm hay Lightning, bố cục IC Audio Codec & IC khuếch đại loa), chạy quét trực tiếp `AVAudioSession` + `IOKit`, cung cấp bài test tương tác cho loa/micro/cảm biến và chẩn đoán nguyên nhân lỗi phần cứng.

> **Ngôn ngữ trong app:** Tiếng Anh (mặc định) & Tiếng Việt — chuyển đổi trực tiếp qua biểu tượng quả cầu (`EN` / `VI`) ở góc trên bên phải tab Tổng quan.

## Tính năng chính

1. **Tự động nhận diện đời máy & phần cứng âm thanh (`iPhone 6s` → `iPhone 8 Plus`)**
   - **Máy 1 loa Mono (có jack 3.5mm):** iPhone 6s (`iPhone8,1`), iPhone 6s Plus (`iPhone8,2`), iPhone SE thế hệ 1 (`iPhone8,4`).
   - **Máy 2 loa Stereo (không có jack 3.5mm):** iPhone 7 (`iPhone9,1`/`9,3`), iPhone 7 Plus (`iPhone9,2`/`9,4`), iPhone 8 (`iPhone10,1`/`10,4`), iPhone 8 Plus (`iPhone10,2`/`10,5`).
   - Hiển thị chi tiết chip Audio Codec, cấu trúc khuếch đại loa, vị trí 3 micro và các bệnh đặc trưng từng đời máy (bao gồm lỗi kinh điển **đứt chân C12 IC Audio U3101 trên iPhone 7/7 Plus**).

2. **Quét nhanh hệ thống trực tiếp (`AVAudioSession` + `AVAudioEngine` + `IOKit`)**
   - Đo độ trễ kích hoạt phiên âm thanh và kiểm tra lỗi đầu vào `AVAudioEngine` (`sampleRate == 0` / mất kênh).
   - Liệt kê toàn bộ nguồn micro tích hợp (`Dưới`, `Trước`, `Sau`) và tuyến âm thanh đang hoạt động.
   - Tận dụng quyền mở rộng của **TrollStore** (`platform-application`, `com.apple.private.security.no-sandbox`) để truy vấn `IOKit.framework` kiểm tra các driver âm thanh trong kernel (`AppleEmbeddedAudioDevice`, `IOAudio2Device`, `AppleCS42L*`, `AppleCS35L*`).

3. **Bài test phần cứng tương tác**
   - **Loa:** Loa thoại (chế độ gọi), loa ngoài dưới, **tách kênh Stereo Trái/Phải** (kiểm tra riêng loa trên và loa dưới trên máy 2 loa) và **quét tần số 200 Hz – 8 kHz** để phát hiện loa rè/tắc bụi.
   - **Micro:** Chọn và test riêng từng **Micro dưới**, **Micro trước**, **Micro sau** với đồng hồ VU dBFS trực tiếp, giữ đỉnh âm và ghi thử 3 giây + phát lại.
   - **Cảm biến liên quan:** Cảm biến tiệm cận (dùng chung cáp cảm biến trước với loa thoại & micro trước), gia tốc kế & con quay hồi chuyển, theo dõi nút âm lượng vật lý và test rung Taptic Engine.

4. **Bộ phân tích khoanh vùng lỗi tự động**
   - Đối chiếu đời máy, bất thường từ Auto-Probe và kết quả test thủ công để chỉ ra lỗi khả nghi kèm mức độ tin cậy:
     - **Lỗi IC Audio Codec (ví dụ U3101 chân C12 trên iPhone 7/7 Plus)** — giải thích vì sao nhạc stereo vẫn phát được nhưng micro/gọi điện/Siri/Shazam mất tiếng.
     - **Lỗi cáp cảm biến trước / loa thoại** (Loa thoại + Micro trước + Cảm biến tiệm cận cùng lỗi).
     - **Lỗi cáp chân sạc / Micro dưới** (Micro dưới mất trong khi Micro trước/sau bình thường).
     - **Lỗi loa trên hoặc loa dưới / IC khuếch đại Stereo**.
     - **Tắc bụi hoặc rách màng loa**.
   - Sao chép nhanh **Báo cáo chẩn đoán đầy đủ** chỉ với 1 chạm để gửi kỹ thuật viên.

## Cài đặt (TrollStore)
1. Mở tab **Actions** của repository → chạy thủ công hoặc mở lần chạy mới nhất của workflow **Build TrollStore TIPA**.
2. Tải artifact `AudioDiagTS-TrollStore` và giải nén lấy `AudioDiagTS.tipa`.
3. Gửi `AudioDiagTS.tipa` sang iPhone và mở bằng **TrollStore** để cài đặt.

## Quy trình Build
- Sử dụng **XcodeGen** (`project.yml`) + **xcodebuild** (`Release`, `iphoneos`, unsigned) + **`ldid -Sentitlements.plist`** trên **`macos-15-intel`**.
