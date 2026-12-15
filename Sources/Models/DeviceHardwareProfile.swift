import Foundation
import UIKit

enum SpeakerConfiguration: String {
    case mono = "mono"
    case stereo = "stereo"

    func label(_ loc: LocalizationManager) -> String {
        switch self {
        case .mono:
            return loc.text("1 Speaker (Mono Bottom + Call Earpiece)", "1 Loa (Loa ngoài đơn + Loa thoại)")
        case .stereo:
            return loc.text("2 Speakers (Stereo Upper + Lower)", "2 Loa (Stereo Loa trên + Loa dưới)")
        }
    }

    var speakerCount: Int {
        self == .stereo ? 2 : 1
    }
}

struct AudioHardwareComponent: Identifiable {
    let id = UUID()
    let nameEN: String
    let nameVI: String
    let detailEN: String
    let detailVI: String
    let icon: String

    func name(_ loc: LocalizationManager) -> String { loc.text(nameEN, nameVI) }
    func detail(_ loc: LocalizationManager) -> String { loc.text(detailEN, detailVI) }
}

struct DeviceHardwareProfile {
    let machineId: String
    let modelName: String
    let chipName: String
    let inTargetRange6sTo8Plus: Bool
    let speakerConfig: SpeakerConfiguration
    let hasHeadphoneJack35mm: Bool
    let microphoneCount: Int
    let audioCodecChip: String
    let speakerAmpInfo: String
    let hasAudioICLoopDiseaseRisk: Bool
    let knownIssuesEN: [String]
    let knownIssuesVI: [String]
    let components: [AudioHardwareComponent]

    static func current() -> DeviceHardwareProfile {
        let machine = currentMachineIdentifier()
        return profile(for: machine)
    }

    static func currentMachineIdentifier() -> String {
        var systemInfo = utsname()
        uname(&systemInfo)
        let mirror = Mirror(reflecting: systemInfo.machine)
        let identifier = mirror.children.reduce("") { acc, element in
            guard let value = element.value as? Int8, value != 0 else { return acc }
            return acc + String(UnicodeScalar(UInt8(value)))
        }
        return identifier
    }

    static func profile(for machine: String) -> DeviceHardwareProfile {
        switch machine {
        case "iPhone8,1":
            return make6sFamily(machine: machine, modelName: "iPhone 6s")
        case "iPhone8,2":
            return make6sFamily(machine: machine, modelName: "iPhone 6s Plus")
        case "iPhone8,4":
            return make6sFamily(machine: machine, modelName: "iPhone SE (1st gen)")
        case "iPhone9,1", "iPhone9,3":
            return make7Family(machine: machine, modelName: "iPhone 7")
        case "iPhone9,2", "iPhone9,4":
            return make7Family(machine: machine, modelName: "iPhone 7 Plus")
        case "iPhone10,1", "iPhone10,4":
            return make8Family(machine: machine, modelName: "iPhone 8")
        case "iPhone10,2", "iPhone10,5":
            return make8Family(machine: machine, modelName: "iPhone 8 Plus")
        default:
            return makeFallback(machine: machine)
        }
    }

    private static func make6sFamily(machine: String, modelName: String) -> DeviceHardwareProfile {
        DeviceHardwareProfile(
            machineId: machine,
            modelName: modelName,
            chipName: "Apple A9",
            inTargetRange6sTo8Plus: true,
            speakerConfig: .mono,
            hasHeadphoneJack35mm: true,
            microphoneCount: 3,
            audioCodecChip: "Cirrus Logic 338S00105 (Audio Codec)",
            speakerAmpInfo: "1x Bottom Speaker Amp (Cirrus Logic 338S1285)",
            hasAudioICLoopDiseaseRisk: false,
            knownIssuesEN: [
                "3.5mm headphone jack stuck in headphone mode (lint/moisture in jack).",
                "Front flex cable tear causes simultaneous loss of Earpiece, Front Mic, and Proximity Sensor.",
                "Charging port flex failure disables Bottom Mic and 3.5mm jack."
            ],
            knownIssuesVI: [
                "Kẹt chế độ tai nghe 3.5mm do bụi bẩn hoặc ẩm trong jack.",
                "Đứt cáp cảm biến trước làm mất đồng thời Loa thoại, Micro trước và Cảm biến tiệm cận.",
                "Hỏng cụm cáp chân sạc làm mất Micro dưới và jack 3.5mm."
            ],
            components: [
                AudioHardwareComponent(
                    nameEN: "Bottom Loudspeaker (Mono)",
                    nameVI: "Loa ngoài phía dưới (Mono)",
                    detailEN: "Sole media speaker; earpiece does not play stereo music.",
                    detailVI: "Loa phát nhạc duy nhất; loa thoại không phát nhạc stereo.",
                    icon: "speaker.wave.3.fill"
                ),
                AudioHardwareComponent(
                    nameEN: "Earpiece Receiver",
                    nameVI: "Loa thoại (Loa trong)",
                    detailEN: "Call voice only; shares front flex with Front Mic & Proximity Sensor.",
                    detailVI: "Chỉ dùng nghe gọi; chung cáp trên với Micro trước & Cảm biến tiệm cận.",
                    icon: "ear"
                ),
                AudioHardwareComponent(
                    nameEN: "3 Built-In Microphones",
                    nameVI: "3 Micro tích hợp",
                    detailEN: "Bottom (calls/voice), Front (Siri/FaceTime), Rear (video/noise cancel).",
                    detailVI: "Dưới (nghe gọi), Trước (Siri/FaceTime), Sau (quay video/lọc ồn).",
                    icon: "mic.fill"
                ),
                AudioHardwareComponent(
                    nameEN: "3.5mm Headphone Jack",
                    nameVI: "Jack tai nghe 3.5mm",
                    detailEN: "Integrated on the lower charging port flex assembly.",
                    detailVI: "Nằm chung trên cụm cáp chân sạc phía dưới.",
                    icon: "headphones"
                )
            ]
        )
    }

    private static func make7Family(machine: String, modelName: String) -> DeviceHardwareProfile {
        DeviceHardwareProfile(
            machineId: machine,
            modelName: modelName,
            chipName: "Apple A10 Fusion",
            inTargetRange6sTo8Plus: true,
            speakerConfig: .stereo,
            hasHeadphoneJack35mm: false,
            microphoneCount: 3,
            audioCodecChip: "Cirrus Logic 338S00105 (U3101 - High C12 Pad Risk)",
            speakerAmpInfo: "2x Stereo Speaker Amps (Upper Earpiece Amp + Lower Bottom Amp)",
            hasAudioICLoopDiseaseRisk: true,
            knownIssuesEN: [
                "Audio IC Disease (U3101 pad C12 fracture): Greyed-out speaker button in calls, dead Voice Memos/Siri/Shazam, silent Messenger calls, slow boot — while stereo music playback still works via separate speaker amps!",
                "Front flex damage disables Upper Speaker/Earpiece, Front Mic, and Proximity Sensor together.",
                "Charging port flex failure disables Bottom Mic and Lightning audio."
            ],
            knownIssuesVI: [
                "Lỗi IC âm thanh (Audio Codec U3101 đứt chân C12): Mờ nút loa ngoài khi gọi, tịt Siri/Ghi âm/Shazam, gọi Messenger không tiếng, khởi động lâu — nhưng phát nhạc stereo vẫn kêu do đi qua 2 IC khuếch đại loa riêng!",
                "Đứt cáp trước làm lỗi đồng thời Loa trên/Loa thoại, Micro trước và Cảm biến tiệm cận.",
                "Hỏng cụm cáp chân sạc làm mất Micro dưới và âm thanh cổng Lightning."
            ],
            components: [
                AudioHardwareComponent(
                    nameEN: "Dual Stereo Speakers (Upper + Lower)",
                    nameVI: "Hệ thống 2 Loa Stereo (Trên + Dưới)",
                    detailEN: "Earpiece doubles as upper stereo speaker with its own amplifier.",
                    detailVI: "Loa thoại kiêm loa stereo trên, có IC khuếch đại riêng biệt với loa dưới.",
                    icon: "hifispeaker.2.fill"
                ),
                AudioHardwareComponent(
                    nameEN: "Audio Codec IC (U3101)",
                    nameVI: "IC Âm thanh chính (Audio Codec U3101)",
                    detailEN: "Handles all 3 mics & call routing. Prone to C12 trace fracture on 7/7 Plus.",
                    detailVI: "Xử lý cả 3 micro & định tuyến cuộc gọi. Rất dễ đứt chân C12 trên dòng 7/7 Plus.",
                    icon: "cpu"
                ),
                AudioHardwareComponent(
                    nameEN: "3 Built-In Microphones",
                    nameVI: "3 Micro tích hợp",
                    detailEN: "Bottom (charging flex), Front (earpiece flex), Rear (power/camera flex).",
                    detailVI: "Dưới (cáp sạc), Trước (cáp loa trên), Sau (cáp nguồn/camera).",
                    icon: "mic.fill"
                ),
                AudioHardwareComponent(
                    nameEN: "Lightning Digital Audio (No 3.5mm Jack)",
                    nameVI: "Âm thanh qua cổng Lightning (Không jack 3.5mm)",
                    detailEN: "Uses Lightning EarPods/adapter or Bluetooth for external audio.",
                    detailVI: "Dùng tai nghe Lightning, cáp chuyển hoặc Bluetooth.",
                    icon: "bolt.horizontal.fill"
                )
            ]
        )
    }

    private static func make8Family(machine: String, modelName: String) -> DeviceHardwareProfile {
        DeviceHardwareProfile(
            machineId: machine,
            modelName: modelName,
            chipName: "Apple A11 Bionic",
            inTargetRange6sTo8Plus: true,
            speakerConfig: .stereo,
            hasHeadphoneJack35mm: false,
            microphoneCount: 3,
            audioCodecChip: "Apple/Cirrus Logic Audio Codec (Reinforced vs iPhone 7)",
            speakerAmpInfo: "2x Enhanced Stereo Speaker Amps (Upper + Lower)",
            hasAudioICLoopDiseaseRisk: false,
            knownIssuesEN: [
                "Front flex cable failure affects Earpiece/Upper Stereo Speaker, Front Mic, and Proximity/Ambient Light Sensor.",
                "Charging port flex failure disables Bottom Mic and Lightning audio.",
                "Dust clogging in upper earpiece mesh causes muffled stereo sound."
            ],
            knownIssuesVI: [
                "Hỏng cáp trước ảnh hưởng đồng thời Loa trên/Loa thoại, Micro trước và Cảm biến tiệm cận/ánh sáng.",
                "Hỏng cụm cáp chân sạc làm mất Micro dưới và âm thanh cổng Lightning.",
                "Bụi bẩn tắc lưới loa trên làm âm thanh stereo bị nhỏ/nghẹt."
            ],
            components: [
                AudioHardwareComponent(
                    nameEN: "Dual Stereo Speakers (Upper + Lower)",
                    nameVI: "Hệ thống 2 Loa Stereo (Trên + Dưới)",
                    detailEN: "Louder stereo output with dedicated Upper and Lower speaker amplifiers.",
                    detailVI: "Loa kép stereo công suất lớn hơn 7/7 Plus với 2 IC khuếch đại riêng.",
                    icon: "hifispeaker.2.fill"
                ),
                AudioHardwareComponent(
                    nameEN: "Audio Codec IC",
                    nameVI: "IC Âm thanh chính (Audio Codec)",
                    detailEN: "Improved board reinforcement compared to iPhone 7/7 Plus.",
                    detailVI: "Mạch gia cố tốt hơn so với iPhone 7/7 Plus, ít bị bong chân hơn.",
                    icon: "cpu"
                ),
                AudioHardwareComponent(
                    nameEN: "3 Built-In Microphones",
                    nameVI: "3 Micro tích hợp",
                    detailEN: "Bottom (calls), Front (Siri/FaceTime), Rear (video/noise cancel).",
                    detailVI: "Dưới (gọi điện), Trước (Siri/FaceTime), Sau (quay video/lọc ồn).",
                    icon: "mic.fill"
                ),
                AudioHardwareComponent(
                    nameEN: "Lightning Digital Audio (No 3.5mm Jack)",
                    nameVI: "Âm thanh qua cổng Lightning (Không jack 3.5mm)",
                    detailEN: "Supports Lightning audio accessories and Bluetooth.",
                    detailVI: "Hỗ trợ tai nghe Lightning và Bluetooth.",
                    icon: "bolt.horizontal.fill"
                )
            ]
        )
    }

    private static func makeFallback(machine: String) -> DeviceHardwareProfile {
        let isLikelyStereo = !machine.hasPrefix("iPhone6") && !machine.hasPrefix("iPhone7") && !machine.hasPrefix("iPhone8")
        return DeviceHardwareProfile(
            machineId: machine,
            modelName: "\(UIDevice.current.model) (\(machine))",
            chipName: "Apple Silicon",
            inTargetRange6sTo8Plus: false,
            speakerConfig: isLikelyStereo ? .stereo : .mono,
            hasHeadphoneJack35mm: !isLikelyStereo,
            microphoneCount: 3,
            audioCodecChip: "Apple/Cirrus Logic Audio Codec",
            speakerAmpInfo: isLikelyStereo ? "Stereo Speaker Amplifiers" : "Mono Speaker Amplifier",
            hasAudioICLoopDiseaseRisk: false,
            knownIssuesEN: [
                "Device is outside the primary iPhone 6s – 8 Plus matrix; generic runtime audio diagnostics will still work."
            ],
            knownIssuesVI: [
                "Thiết bị nằm ngoài dải chính iPhone 6s – 8 Plus; các bài kiểm tra âm thanh và cảm biến vẫn hoạt động bình thường."
            ],
            components: [
                AudioHardwareComponent(
                    nameEN: isLikelyStereo ? "Stereo Speakers (Detected/Inferred)" : "Mono Speaker",
                    nameVI: isLikelyStereo ? "Loa Stereo (Dự đoán theo đời máy)" : "Loa đơn (Mono)",
                    detailEN: "Verified dynamically via AVAudioSession & speaker tests.",
                    detailVI: "Kiểm chứng thực tế qua AVAudioSession và bài test loa.",
                    icon: isLikelyStereo ? "hifispeaker.2.fill" : "speaker.wave.3.fill"
                ),
                AudioHardwareComponent(
                    nameEN: "Built-In Microphones",
                    nameVI: "Hệ thống Micro tích hợp",
                    detailEN: "Detected dynamically via AVAudioSession data sources.",
                    detailVI: "Tự động quét danh sách micro thực tế từ hệ thống.",
                    icon: "mic.fill"
                )
            ]
        )
    }
}
