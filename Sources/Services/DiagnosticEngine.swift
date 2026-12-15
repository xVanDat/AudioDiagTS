import Foundation
import SwiftUI
import UIKit

enum TestOutcome: String, CaseIterable, Identifiable {
    case untested
    case pass
    case degraded
    case fail

    var id: String { rawValue }

    func label(_ loc: LocalizationManager) -> String {
        switch self {
        case .untested: return loc.text("Untested", "Chưa test")
        case .pass: return loc.text("Pass", "Tốt")
        case .degraded: return loc.text("Weak/Static", "Nhỏ/Rè")
        case .fail: return loc.text("Dead/Fail", "Lỗi/Tịt")
        }
    }

    var color: Color {
        switch self {
        case .untested: return .gray
        case .pass: return .green
        case .degraded: return .orange
        case .fail: return .red
        }
    }
}

enum DiagnosticSeverity: Int, Comparable {
    case info = 0
    case warning = 1
    case critical = 2

    static func < (lhs: DiagnosticSeverity, rhs: DiagnosticSeverity) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    var color: Color {
        switch self {
        case .info: return .green
        case .warning: return .orange
        case .critical: return .red
        }
    }
}

struct DiagnosticFinding: Identifiable {
    let id = UUID()
    let severity: DiagnosticSeverity
    let confidencePercent: Int
    let titleEN: String
    let titleVI: String
    let explanationEN: String
    let explanationVI: String
    let actionEN: String
    let actionVI: String

    func title(_ loc: LocalizationManager) -> String { loc.text(titleEN, titleVI) }
    func explanation(_ loc: LocalizationManager) -> String { loc.text(explanationEN, explanationVI) }
    func action(_ loc: LocalizationManager) -> String { loc.text(actionEN, actionVI) }
}

final class DiagnosticStore: ObservableObject {
    @Published var earpieceStatus: TestOutcome = .untested
    @Published var bottomSpeakerStatus: TestOutcome = .untested
    @Published var stereoUpperStatus: TestOutcome = .untested
    @Published var stereoLowerStatus: TestOutcome = .untested
    @Published var sweepStatus: TestOutcome = .untested

    @Published var bottomMicStatus: TestOutcome = .untested
    @Published var frontMicStatus: TestOutcome = .untested
    @Published var rearMicStatus: TestOutcome = .untested

    @Published var proximityStatus: TestOutcome = .untested
    @Published var motionStatus: TestOutcome = .untested
    @Published var hapticStatus: TestOutcome = .untested

    func resetAll() {
        earpieceStatus = .untested
        bottomSpeakerStatus = .untested
        stereoUpperStatus = .untested
        stereoLowerStatus = .untested
        sweepStatus = .untested
        bottomMicStatus = .untested
        frontMicStatus = .untested
        rearMicStatus = .untested
        proximityStatus = .untested
        motionStatus = .untested
        hapticStatus = .untested
    }

    func analyze(profile: DeviceHardwareProfile, probe: AudioProbeResult?) -> [DiagnosticFinding] {
        var findings: [DiagnosticFinding] = []

        let allMicsDead = (bottomMicStatus == .fail && frontMicStatus == .fail && rearMicStatus == .fail)
        let multipleMicsDead = [bottomMicStatus, frontMicStatus, rearMicStatus].filter { $0 == .fail }.count >= 2
        let mediaSpeakersWorking = (bottomSpeakerStatus == .pass || stereoLowerStatus == .pass || stereoUpperStatus == .pass)
        let probeAnomaly = probe?.hasAudioCodecAnomaly ?? false

        // 1. Audio IC / Audio Codec failure (Classic iPhone 7/7 Plus U3101 C12 trace fracture)
        if probeAnomaly || allMicsDead || (multipleMicsDead && earpieceStatus == .fail) {
            let confidence: Int
            if profile.hasAudioICLoopDiseaseRisk && (probeAnomaly || allMicsDead) {
                confidence = 95
            } else if probeAnomaly && allMicsDead {
                confidence = 90
            } else if profile.hasAudioICLoopDiseaseRisk && multipleMicsDead {
                confidence = 85
            } else {
                confidence = 75
            }

            let mediaNoteEN = mediaSpeakersWorking
                ? " Notably, music/media speakers still work because iOS routes media playback directly to the dedicated Speaker Amplifier ICs, bypassing the fractured Audio Codec lines."
                : ""
            let mediaNoteVI = mediaSpeakersWorking
                ? " Đáng chú ý là loa phát nhạc vẫn kêu vì tín hiệu nhạc đi thẳng tới các IC khuếch đại loa riêng, không phụ thuộc vào đường mạch đang bị đứt trên Audio Codec."
                : ""

            let chipHintEN = profile.hasAudioICLoopDiseaseRisk
                ? "On \(profile.modelName), this is the well-known Audio IC (U3101) C12 pad fracture ('Loop Disease')."
                : "This indicates a motherboard Audio Codec IC communication failure on \(profile.modelName)."
            let chipHintVI = profile.hasAudioICLoopDiseaseRisk
                ? "Trên \(profile.modelName), đây là bệnh kinh niên đứt chân mạch C12 của IC âm thanh (Audio Codec U3101)."
                : "Đây là dấu hiệu mất kết nối ở IC âm thanh chính (Audio Codec) trên mainboard \(profile.modelName)."

            findings.append(DiagnosticFinding(
                severity: .critical,
                confidencePercent: confidence,
                titleEN: "Suspected Audio Codec IC Failure (Motherboard)",
                titleVI: "Nghi ngờ lỗi IC Âm thanh (Audio Codec trên Mainboard)",
                explanationEN: "\(chipHintEN) Multiple microphones or the audio input engine failed to initialize.\(mediaNoteEN)",
                explanationVI: "\(chipHintVI) Toàn bộ/nhiều micro hoặc bộ máy thu âm không thể khởi tạo.\(mediaNoteVI)",
                actionEN: "Back up your data immediately (severe cases can cause boot loops). Requires microsoldering repair (jumper C12 trace + reball/replace Audio Codec). Use Bluetooth headset as temporary workaround.",
                actionVI: "Sao lưu dữ liệu ngay (để lâu dễ treo logo Táo). Cần thợ sửa main câu dây gia cố chân C12 và đóng lại/thay IC âm thanh. Có thể dùng tai nghe Bluetooth chữa cháy tạm thời."
            ))
        }

        // 2. Front Flex Cable failure (Earpiece + Front Mic + Proximity Sensor share one flex on 6s - 8 Plus)
        let upperAudioFail = (earpieceStatus == .fail || stereoUpperStatus == .fail)
        if (proximityStatus == .fail && (upperAudioFail || frontMicStatus == .fail))
            || (upperAudioFail && frontMicStatus == .fail && bottomMicStatus == .pass) {
            findings.append(DiagnosticFinding(
                severity: .critical,
                confidencePercent: 88,
                titleEN: "Front Sensor / Earpiece Flex Cable Fault",
                titleVI: "Hỏng cụm cáp cảm biến trước / loa thoại",
                explanationEN: "On \(profile.modelName), the Earpiece/Upper Speaker, Front Mic, and Proximity Sensor share the same front flex assembly. Their simultaneous failure while the Bottom Mic works points to a torn/loose flex cable.",
                explanationVI: "Trên \(profile.modelName), Loa trên/Loa thoại, Micro trước và Cảm biến tiệm cận dùng chung cụm cáp trước. Việc chúng cùng lỗi trong khi Micro dưới vẫn tốt cho thấy cáp trước bị đứt hoặc lỏng.",
                actionEN: "Inspect or replace the front camera/proximity sensor flex cable and earpiece contacts.",
                actionVI: "Kiểm tra lại socket hoặc thay cụm cáp cảm biến tiệm cận / loa trên."
            ))
        }

        // 3. Charging Port Flex failure (Bottom Mic only)
        if bottomMicStatus == .fail && (frontMicStatus == .pass || rearMicStatus == .pass) && !probeAnomaly {
            findings.append(DiagnosticFinding(
                severity: .warning,
                confidencePercent: 85,
                titleEN: "Charging Port Flex / Bottom Microphone Fault",
                titleVI: "Lỗi Micro dưới / Cụm cáp chân sạc",
                explanationEN: "Only the Bottom Microphone failed while Front/Rear mics still work. On \(profile.modelName), the Bottom Mic is integrated on the lower charging port flex.",
                explanationVI: "Chỉ riêng Micro dưới bị lỗi trong khi Micro trước/sau vẫn thu tốt. Trên \(profile.modelName), Micro dưới nằm trên cụm cáp chân sạc phía dưới.",
                actionEN: "Clean the bottom microphone mesh first; if still dead, replace the charging port flex assembly.",
                actionVI: "Vệ sinh lưới micro cạnh cổng sạc trước; nếu vẫn tịt thì cần thay cụm cáp chân sạc."
            ))
        }

        // 4. Stereo Speaker imbalance (2-speaker models: iPhone 7 -> 8 Plus)
        if profile.speakerConfig == .stereo {
            if stereoUpperStatus == .fail && stereoLowerStatus == .pass {
                findings.append(DiagnosticFinding(
                    severity: .warning,
                    confidencePercent: 82,
                    titleEN: "Upper Stereo Speaker / Upper Amp Failure",
                    titleVI: "Hỏng Loa Stereo trên hoặc IC khuếch đại trên",
                    explanationEN: "Left/Upper stereo channel is silent while the Lower speaker works normally.",
                    explanationVI: "Kênh loa trên (Trái) bị tịt hoàn toàn trong khi loa dưới (Phải) vẫn phát tốt.",
                    actionEN: "Check earpiece speaker module, front flex contacts, or upper speaker amplifier circuit.",
                    actionVI: "Kiểm tra củ loa trên, chân tiếp xúc cáp màn hình hoặc mạch khuếch đại loa trên."
                ))
            } else if stereoLowerStatus == .fail && stereoUpperStatus == .pass {
                findings.append(DiagnosticFinding(
                    severity: .warning,
                    confidencePercent: 85,
                    titleEN: "Lower Loudspeaker / Lower Amp Failure",
                    titleVI: "Hỏng Loa ngoài dưới hoặc IC khuếch đại dưới",
                    explanationEN: "Right/Lower stereo channel is silent while the Upper speaker works normally.",
                    explanationVI: "Kênh loa dưới (Phải) bị tịt hoàn toàn trong khi loa trên vẫn phát tốt.",
                    actionEN: "Replace the bottom loudspeaker module or inspect the lower speaker amplifier on the logic board.",
                    actionVI: "Thay cụm loa ngoài dưới hoặc kiểm tra IC khuếch đại loa dưới trên main."
                ))
            }
        } else if bottomSpeakerStatus == .fail {
            findings.append(DiagnosticFinding(
                severity: .warning,
                confidencePercent: 85,
                titleEN: "Mono Bottom Speaker / Amp Failure",
                titleVI: "Hỏng Loa ngoài đơn (Mono) hoặc IC loa",
                explanationEN: "\(profile.modelName) uses a single bottom speaker for media playback and it failed the test.",
                explanationVI: "\(profile.modelName) chỉ có 1 loa ngoài dưới để phát nhạc và loa này không hoạt động.",
                actionEN: "Check if 3.5mm jack is stuck in headphone mode; otherwise replace the bottom speaker module.",
                actionVI: "Kiểm tra xem jack 3.5mm có bị kẹt chế độ tai nghe không; nếu không thì cần thay cụm loa ngoài."
            ))
        }

        // 5. Dust / Mechanical distortion
        let anyDegraded = [earpieceStatus, bottomSpeakerStatus, stereoUpperStatus, stereoLowerStatus, sweepStatus, bottomMicStatus, frontMicStatus, rearMicStatus].contains(.degraded)
        if anyDegraded {
            findings.append(DiagnosticFinding(
                severity: .warning,
                confidencePercent: 70,
                titleEN: "Muffled / Crackling Audio (Dust or Worn Diaphragm)",
                titleVI: "Âm thanh nhỏ hoặc rè (Tắc bụi hoặc rách màng loa)",
                explanationEN: "One or more speakers/mics still produce audio but sound weak or distorted.",
                explanationVI: "Một hoặc nhiều loa/micro vẫn có tín hiệu nhưng bị nhỏ, nghẹt hoặc rè tiếng.",
                actionEN: "Gently clean the speaker/mic mesh with a soft dry brush or isopropyl alcohol. If crackling persists during frequency sweep, replace the speaker module.",
                actionVI: "Vệ sinh nhẹ lưới loa/mic bằng bàn chải mềm khô. Nếu quét tần số vẫn rè thì màng loa đã rách, cần thay củ loa."
            ))
        }

        // 6. All tested & healthy
        let testedItems = [earpieceStatus, bottomSpeakerStatus, stereoUpperStatus, stereoLowerStatus, bottomMicStatus, frontMicStatus, rearMicStatus, proximityStatus]
        let anyTested = testedItems.contains { $0 != .untested }
        if findings.isEmpty {
            if anyTested {
                findings.append(DiagnosticFinding(
                    severity: .info,
                    confidencePercent: 90,
                    titleEN: "No Major Audio Hardware Faults Detected",
                    titleVI: "Chưa phát hiện lỗi phần cứng âm thanh nghiêm trọng",
                    explanationEN: "All tested speakers, microphones, and sensors responded normally.",
                    explanationVI: "Tất cả các loa, micro và cảm biến đã kiểm tra đều hoạt động bình thường.",
                    actionEN: "Complete any remaining untested items for a full checkup.",
                    actionVI: "Hoàn thành các mục còn lại (nếu có) để kiểm tra toàn diện hơn."
                ))
            } else {
                findings.append(DiagnosticFinding(
                    severity: .info,
                    confidencePercent: 50,
                    titleEN: "Awaiting Test Results",
                    titleVI: "Chưa có đủ dữ liệu test",
                    explanationEN: "Run the Auto-Probe on Overview and mark Pass/Weak/Fail on Speakers, Microphones, and Sensors tabs to generate a fault analysis.",
                    explanationVI: "Hãy chạy Auto-Probe ở tab Tổng quan và đánh dấu kết quả ở các tab Loa, Micro, Cảm biến để hệ thống phân tích lỗi.",
                    actionEN: "Start with Overview -> Run Auto-Probe, then test Speakers and Microphones.",
                    actionVI: "Bắt đầu bằng nút Quét nhanh (Auto-Probe) ở tab Tổng quan, sau đó test Loa và Micro."
                ))
            }
        }

        return findings.sorted { $0.severity > $1.severity }
    }

    func exportTextReport(profile: DeviceHardwareProfile, probe: AudioProbeResult?, loc: LocalizationManager) -> String {
        let findings = analyze(profile: profile, probe: probe)
        var lines: [String] = []
        lines.append("=== AudioDiagTS Diagnostic Report ===")
        lines.append("Device: \(profile.modelName) [\(profile.machineId)] (\(profile.chipName))")
        lines.append("iOS: \(UIDevice.current.systemVersion)")
        lines.append("Speakers: \(profile.speakerConfig.label(loc))")
        lines.append("Audio Codec: \(profile.audioCodecChip)")
        if let p = probe {
            lines.append("--- Auto-Probe ---")
            lines.append(String(format: "Session Activation: %.0f ms (Error: %@)", p.sessionActivationMs, p.sessionActivationError ?? "None"))
            lines.append("Input Available: \(p.isInputAvailable ? "Yes" : "No") | Engine Input: \(Int(p.engineInputSampleRate)) Hz / \(p.engineInputChannelCount) ch")
            lines.append("Built-In Mic Sources: \(p.builtInMicDataSources.isEmpty ? "None" : p.builtInMicDataSources.joined(separator: ", "))")
            lines.append("IOKit: \(p.iokitReport.notes)")
        }
        lines.append("--- Manual Test Marks ---")
        lines.append("Earpiece: \(earpieceStatus.rawValue) | Bottom Speaker: \(bottomSpeakerStatus.rawValue)")
        if profile.speakerConfig == .stereo {
            lines.append("Stereo Upper(L): \(stereoUpperStatus.rawValue) | Stereo Lower(R): \(stereoLowerStatus.rawValue)")
        }
        lines.append("Mics -> Bottom: \(bottomMicStatus.rawValue), Front: \(frontMicStatus.rawValue), Rear: \(rearMicStatus.rawValue)")
        lines.append("Sensors -> Proximity: \(proximityStatus.rawValue), Motion: \(motionStatus.rawValue), Haptic: \(hapticStatus.rawValue)")
        lines.append("--- Diagnosis ---")
        for f in findings {
            lines.append("[\(f.confidencePercent)%] \(f.title(loc))")
            lines.append("  Cause: \(f.explanation(loc))")
            lines.append("  Action: \(f.action(loc))")
        }
        return lines.joined(separator: "\n")
    }
}
