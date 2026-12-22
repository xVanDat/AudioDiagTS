# AudioDiagTS

> **Language / Ngôn ngữ:** **English** | [Tiếng Việt](README.vi.md)

**iOS Audio & Sensor Hardware Diagnostic App for TrollStore (iPhone 6s – iPhone 8 Plus)**

`AudioDiagTS` is a lightweight native SwiftUI/AVFoundation diagnostic utility designed for **TrollStore** (iOS 14.0 – 17.0) and built automatically via **GitHub Actions** (`macos-15-intel`). It detects the exact iPhone model (focusing on **iPhone 6s through iPhone 8 Plus**), maps its audio hardware architecture (1-speaker Mono vs. 2-speaker Stereo, 3 microphones, 3.5mm jack vs. Lightning, Audio Codec & Speaker Amp layout), runs live `AVAudioSession` + `IOKit` probes, provides interactive speaker/microphone/sensor tests, and diagnoses likely hardware faults.

> **Language:** English (default) & Vietnamese (`Tiếng Việt`) — switchable live via the globe icon (`EN` / `VI`) in the top-right corner of the Overview tab.

---

## Features (English)

1. **Automatic Device & Audio Hardware Detection (`iPhone 6s` → `iPhone 8 Plus`)**
   - **1-Speaker Mono models (with 3.5mm jack):** iPhone 6s (`iPhone8,1`), iPhone 6s Plus (`iPhone8,2`), iPhone SE 1st gen (`iPhone8,4`).
   - **2-Speaker Stereo models (no 3.5mm jack):** iPhone 7 (`iPhone9,1`/`9,3`), iPhone 7 Plus (`iPhone9,2`/`9,4`), iPhone 8 (`iPhone10,1`/`10,4`), iPhone 8 Plus (`iPhone10,2`/`10,5`).
   - Displays Audio Codec chip details, Speaker Amplifier topology, microphone positions, and model-specific common hardware failures (including the infamous **iPhone 7/7 Plus Audio IC U3101 C12 trace fracture**).

2. **Live System Audio Probe (`AVAudioSession` + `AVAudioEngine` + `IOKit`)**
   - Measures audio session activation latency and checks `AVAudioEngine` input format (`sampleRate == 0` / channel loss).
   - Enumerates all built-in microphone data sources (`Bottom`, `Front`, `Back`) and live audio routes.
   - Uses **TrollStore unsandboxed entitlements** (`platform-application`, `com.apple.private.security.no-sandbox`) to dynamically query `IOKit.framework` for loaded kernel audio drivers (`AppleEmbeddedAudioDevice`, `IOAudio2Device`, `AppleCS42L*`, `AppleCS35L*`).

3. **Interactive Hardware Tests**
   - **Speakers:** Earpiece receiver (call mode), Bottom loudspeaker, **Left/Right Stereo Channel Isolation** (Upper Speaker Amp vs. Lower Speaker Amp on 2-speaker devices), and a **200 Hz – 8 kHz Frequency Sweep** for rattle/dust detection.
   - **Microphones:** Individually select and test **Bottom**, **Front**, and **Rear** microphones with a live dBFS VU meter, peak hold, and 3-second record + playback.
   - **Audio-Related Sensors:** Proximity sensor (shares the front flex cable with the earpiece and front mic), Accelerometer & Gyroscope (stereo orientation routing), physical Volume button monitor, and Taptic Engine vibration test.

4. **Rule-Based Fault Analysis Engine**
   - Cross-references your device model, Auto-Probe anomalies, and manual test results to pinpoint likely faults with confidence scores:
     - **Audio Codec IC Failure (e.g. iPhone 7/7 Plus U3101 C12)** — including why stereo music still plays while mics/calls/Siri/Shazam are dead.
     - **Front Sensor / Earpiece Flex Cable Fault** (Earpiece + Front Mic + Proximity failing together).
     - **Charging Port Flex / Bottom Mic Fault** (Bottom Mic dead while Front/Rear mics work).
     - **Upper or Lower Stereo Speaker / Amplifier Fault**.
     - **Dust Clogging or Damaged Speaker Diaphragm**.
   - One-tap **Copy Full Diagnostic Report** to share with a repair technician.

### Installation (TrollStore)
1. Go to the **Actions** tab of this repository → open the latest **Build TrollStore TIPA** workflow run.
2. Download the `AudioDiagTS-TrollStore` artifact and extract `AudioDiagTS.tipa`.
3. AirDrop or transfer `AudioDiagTS.tipa` to your iPhone and open it with **TrollStore** to install.

### Build Pipeline
- Uses **XcodeGen** (`project.yml`) + **xcodebuild** (`Release`, `iphoneos`, unsigned) + **`ldid -Sentitlements.plist`** on **`macos-15-intel`**.

---

## Tiếng Việt (Tóm tắt)

**AudioDiagTS** là ứng dụng chẩn đoán phần cứng âm thanh & cảm biến cho iPhone cài **TrollStore** (iOS 14.0 – 17.0), tối ưu cho dải thiết bị từ **iPhone 6s đến iPhone 8 Plus** và hỗ trợ build tự động ra file `.tipa` / `.ipa` bằng **GitHub Actions (`macos-15-intel`)**.

### Tính năng chính
- **Nhận diện đời máy & cấu hình loa:** Tự động phân biệt máy **1 loa Mono** (`6s`, `6s Plus`, `SE 1`) và máy **2 loa Stereo** (`7`, `7 Plus`, `8`, `8 Plus`), hiển thị chi tiết IC Audio Codec, IC khuếch đại loa, 3 micro và các bệnh đặc trưng từng đời máy.
- **Quét nhanh hệ thống (Auto-Probe + IOKit):** Kiểm tra tốc độ kích hoạt `AVAudioSession`, lỗi đầu vào `AVAudioEngine` (`sampleRate == 0`), danh sách DataSource micro và tra cứu driver âm thanh trong kernel qua IOKit nhờ quyền nâng cao của TrollStore.
- **Test loa chuyên sâu:** Test riêng Loa thoại, Loa ngoài, **tách kênh Stereo Trái/Phải** (kiểm tra riêng Loa trên & Loa dưới trên máy 2 loa) và quét tần số `200 Hz – 8 kHz` tìm loa rè/tắc bụi.
- **Test từng Micro độc lập:** Chọn riêng **Micro dưới**, **Micro trước**, **Micro sau**, xem mức dB thời gian thực, ghi thử 3 giây và phát lại.
- **Test cảm biến liên quan & Chẩn đoán lỗi:** Kiểm tra cảm biến tiệm cận (chung cáp với loa thoại & micro trước), gia tốc kế/con quay, nút âm lượng, rung Taptic Engine và tự động phân tích khoanh vùng lỗi (**lỗi IC âm thanh U3101 chân C12**, **đứt cáp cảm biến trước**, **hỏng cáp chân sạc/mic dưới**, **hỏng 1 kênh loa stereo**...).
- **Chuyển đổi ngôn ngữ:** Nhấn biểu tượng quả cầu (`EN` / `VI`) ở góc trên bên phải tab Tổng quan để chuyển đổi giữa Tiếng Anh và Tiếng Việt.

### Cách cài đặt
1. Vào tab **Actions** trên GitHub → chọn lần chạy mới nhất của workflow **Build TrollStore TIPA**.
2. Tải artifact `AudioDiagTS-TrollStore`, giải nén lấy file `AudioDiagTS.tipa`.
3. Gửi file `.tipa` sang iPhone và mở bằng **TrollStore** để cài đặt.
