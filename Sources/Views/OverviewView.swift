import SwiftUI
import UIKit

struct OverviewView: View {
    let profile: DeviceHardwareProfile
    @ObservedObject var probeService: AudioProbeService
    @ObservedObject var loc: LocalizationManager

    var body: some View {
        NavigationView {
            List {
                // Device Identity Section
                Section(header: Text(loc.text("Detected Device & Audio Architecture", "Thiết bị & Kiến trúc âm thanh"))) {
                    HStack {
                        Image(systemName: "iphone")
                            .font(.title2)
                            .foregroundColor(.blue)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(profile.modelName)
                                .font(.headline)
                            Text("\(profile.machineId) • \(profile.chipName) • iOS \(UIDevice.current.systemVersion)")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                        Text(profile.speakerConfig == .stereo ? "2x Stereo" : "1x Mono")
                            .font(.caption)
                            .fontWeight(.bold)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(profile.speakerConfig == .stereo ? Color.blue.opacity(0.15) : Color.orange.opacity(0.15))
                            .foregroundColor(profile.speakerConfig == .stereo ? .blue : .orange)
                            .cornerRadius(6)
                    }

                    detailRow(loc.text("Speaker Setup", "Cấu hình loa"), profile.speakerConfig.label(loc))
                    detailRow(loc.text("Microphones", "Số lượng Micro"), "\(profile.microphoneCount)")
                    detailRow(loc.text("3.5mm Jack", "Jack 3.5mm"), profile.hasHeadphoneJack35mm ? loc.text("Yes (Bottom)", "Có (Cạnh dưới)") : loc.text("No (Lightning Audio)", "Không (Dùng Lightning)"))
                    detailRow("Audio Codec", profile.audioCodecChip)
                    detailRow(loc.text("Speaker Amps", "IC khuếch đại loa"), profile.speakerAmpInfo)

                    if profile.hasAudioICLoopDiseaseRisk {
                        HStack(alignment: .top, spacing: 8) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundColor(.orange)
                            Text(loc.text(
                                "High-risk model for Audio IC (U3101 C12) failure. Run Auto-Probe below to check codec responsiveness.",
                                "Đời máy này rất dễ bị lỗi IC âm thanh (U3101 chân C12). Hãy bấm Quét nhanh bên dưới để kiểm tra."
                            ))
                            .font(.caption)
                            .foregroundColor(.orange)
                        }
                        .padding(.vertical, 4)
                    }
                }

                // Auto-Probe Section
                Section(header: Text(loc.text("Live System Audio Probe (AVAudio + IOKit)", "Quét hệ thống âm thanh trực tiếp"))) {
                    Button(action: {
                        probeService.runProbe()
                    }) {
                        HStack {
                            if probeService.isProbing {
                                ProgressView()
                                    .padding(.trailing, 4)
                            } else {
                                Image(systemName: "waveform.path.ecg")
                            }
                            Text(probeService.isProbing
                                 ? loc.text("Probing Audio Hardware...", "Đang quét phần cứng âm thanh...")
                                 : loc.text("Run Audio Auto-Probe", "Chạy quét nhanh (Auto-Probe)"))
                            .fontWeight(.semibold)
                        }
                    }

                    detailRow(loc.text("Current Route", "Đường âm thanh hiện tại"), probeService.currentRouteSummary)

                    if let res = probeService.lastResult {
                        HStack {
                            Image(systemName: res.hasAudioCodecAnomaly ? "xmark.circle.fill" : "checkmark.circle.fill")
                                .foregroundColor(res.hasAudioCodecAnomaly ? .red : .green)
                            Text(res.hasAudioCodecAnomaly
                                 ? loc.text("Audio Input / Codec Anomaly Detected!", "Phát hiện bất thường ở Audio Codec / Micro!")
                                 : loc.text("Audio Session & Input Engine Healthy", "Audio Session & Bộ thu âm hoạt động bình thường"))
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .foregroundColor(res.hasAudioCodecAnomaly ? .red : .green)
                        }

                        detailRow(loc.text("Session Activation", "Thời gian kích hoạt"), String(format: "%.0f ms", res.sessionActivationMs))
                        detailRow(loc.text("Mic Input Available", "Khả dụng Micro"), res.isInputAvailable ? "YES" : "NO")
                        detailRow("Engine Input Format", "\(Int(res.engineInputSampleRate)) Hz / \(res.engineInputChannelCount) ch")
                        detailRow(loc.text("Hardware Sample Rate", "Tần số lấy mẫu"), "\(Int(res.hardwareSampleRate)) Hz (\(res.outputChannelCount) out ch)")

                        if !res.builtInMicDataSources.isEmpty {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(loc.text("Detected Built-In Mics:", "Các Micro hệ thống nhận diện:"))
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                ForEach(res.builtInMicDataSources, id: \.self) { src in
                                    Text("• \(src)").font(.caption)
                                }
                            }
                        }

                        if let err = res.sessionActivationError ?? res.engineStartError {
                            Text("Error: \(err)")
                                .font(.caption)
                                .foregroundColor(.red)
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            Text("IOKit (TrollStore): \(res.iokitReport.notes)")
                                .font(.caption)
                                .foregroundColor(res.iokitReport.isIOKitAccessible ? .blue : .secondary)
                            ForEach(res.iokitReport.matchedAudioServices.prefix(6), id: \.self) { svc in
                                Text("• \(svc)")
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                }

                // Hardware Component Inventory
                Section(header: Text(loc.text("Audio Hardware Components on This Model", "Linh kiện âm thanh trên đời máy này"))) {
                    ForEach(profile.components) { comp in
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: comp.icon)
                                .foregroundColor(.blue)
                                .frame(width: 24)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(comp.name(loc)).font(.subheadline).fontWeight(.medium)
                                Text(comp.detail(loc)).font(.caption).foregroundColor(.secondary)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                }

                // Known Failure Modes
                Section(header: Text(loc.text("Common Failure Modes for This Model", "Các lỗi thường gặp trên đời máy này"))) {
                    let issues = loc.language == .en ? profile.knownIssuesEN : profile.knownIssuesVI
                    ForEach(issues, id: \.self) { issue in
                        Text("• \(issue)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }
            .listStyle(InsetGroupedListStyle())
            .navigationBarTitle("AudioDiagTS", displayMode: .inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        loc.language = (loc.language == .en) ? .vi : .en
                    }) {
                        HStack(spacing: 4) {
                            Image(systemName: "globe")
                            Text(loc.language == .en ? "EN" : "VI")
                                .font(.caption)
                                .fontWeight(.bold)
                        }
                    }
                }
            }
            .onAppear {
                if probeService.lastResult == nil {
                    probeService.runProbe()
                }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private func detailRow(_ key: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(key).font(.caption).foregroundColor(.secondary)
            Text(value).font(.subheadline)
        }
        .padding(.vertical, 1)
    }
}
