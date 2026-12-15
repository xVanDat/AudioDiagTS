import SwiftUI
import UIKit

struct SensorAndReportView: View {
    let profile: DeviceHardwareProfile
    @ObservedObject var sensorService: SensorTestService
    @ObservedObject var probeService: AudioProbeService
    @ObservedObject var store: DiagnosticStore
    @ObservedObject var loc: LocalizationManager

    @State private var copiedBanner: Bool = false

    var body: some View {
        NavigationView {
            List {
                // Automated Fault Analysis Report
                Section(header: Text(loc.text("Fault Analysis & Diagnosis", "Phân tích & Chẩn đoán lỗi"))) {
                    let findings = store.analyze(profile: profile, probe: probeService.lastResult)
                    ForEach(findings) { finding in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Image(systemName: iconFor(finding.severity))
                                    .foregroundColor(finding.severity.color)
                                Text(finding.title(loc))
                                    .font(.subheadline)
                                    .fontWeight(.bold)
                                    .foregroundColor(finding.severity.color)
                                Spacer()
                                Text("\(finding.confidencePercent)%")
                                    .font(.caption)
                                    .fontWeight(.bold)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(finding.severity.color.opacity(0.15))
                                    .foregroundColor(finding.severity.color)
                                    .cornerRadius(4)
                            }
                            Text(finding.explanation(loc))
                                .font(.caption)
                                .foregroundColor(.primary)
                            Text("\(loc.text("Recommendation:", "Hướng xử lý:")) \(finding.action(loc))")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .padding(.vertical, 4)
                    }

                    Button(action: {
                        let report = store.exportTextReport(profile: profile, probe: probeService.lastResult, loc: loc)
                        UIPasteboard.general.string = report
                        copiedBanner = true
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                            copiedBanner = false
                        }
                    }) {
                        HStack {
                            Image(systemName: copiedBanner ? "checkmark.circle.fill" : "doc.on.doc")
                            Text(copiedBanner
                                 ? loc.text("Report Copied to Clipboard!", "Đã sao chép báo cáo!")
                                 : loc.text("Copy Full Diagnostic Report", "Sao chép báo cáo chẩn đoán"))
                        }
                        .foregroundColor(copiedBanner ? .green : .blue)
                    }
                }

                // Proximity Sensor (Crucial for Front Flex diagnosis)
                Section(header: Text(loc.text("Proximity Sensor (Shares Front Flex with Earpiece)", "Cảm biến tiệm cận (Chung cáp với Loa trên)"))) {
                    Button(action: {
                        sensorService.toggleProximity()
                    }) {
                        HStack {
                            Image(systemName: "hand.raised.fill")
                            Text(sensorService.isProximityMonitoring
                                 ? loc.text("Stop Proximity Test", "Dừng test tiệm cận")
                                 : loc.text("Start Proximity Test (Cover Top Bezel)", "Bắt đầu test (Lấy tay che cạnh trên)"))
                        }
                    }

                    if sensorService.isProximityMonitoring {
                        HStack {
                            Text(loc.text("State:", "Trạng thái:"))
                            Spacer()
                            Text(sensorService.isProximityNear ? loc.text("COVERED (Near)", "ĐANG CHE (Gần)") : loc.text("CLEAR (Far)", "KHÔNG CHE (Xa)"))
                                .fontWeight(.bold)
                                .foregroundColor(sensorService.isProximityNear ? .green : .secondary)
                        }
                        Text("\(loc.text("Triggers detected:", "Số lần nhận diện:")) \(sensorService.proximityTriggerCount)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }

                    TestStatusRow(
                        title: loc.text("Proximity Sensor Result", "Kết quả Cảm biến tiệm cận"),
                        outcome: $store.proximityStatus,
                        loc: loc
                    )
                }

                // Motion Sensors (Accelerometer / Gyroscope -> Stereo Rotation)
                Section(header: Text(loc.text("Motion Sensors (Stereo Orientation)", "Cảm biến chuyển động (Xoay kênh Stereo)"))) {
                    Button(action: {
                        sensorService.toggleMotion()
                    }) {
                        HStack {
                            Image(systemName: "gyroscope")
                            Text(sensorService.isMotionActive
                                 ? loc.text("Stop Motion Sensors", "Dừng cảm biến chuyển động")
                                 : loc.text("Start Accelerometer & Gyroscope", "Bật Gia tốc kế & Con quay"))
                        }
                    }

                    if sensorService.isMotionActive {
                        Text(String(format: "Accel: X=%.2f  Y=%.2f  Z=%.2f", sensorService.accelX, sensorService.accelY, sensorService.accelZ))
                            .font(.caption)
                        Text(String(format: "Gyro:  X=%.2f  Y=%.2f  Z=%.2f", sensorService.gyroX, sensorService.gyroY, sensorService.gyroZ))
                            .font(.caption)
                    }

                    TestStatusRow(
                        title: loc.text("Motion Sensors Result", "Kết quả Gia tốc / Con quay"),
                        outcome: $store.motionStatus,
                        loc: loc
                    )
                }

                // Hardware Volume Buttons & Taptic Engine
                Section(header: Text(loc.text("Volume Buttons & Taptic Engine", "Nút âm lượng & Rung (Taptic Engine)"))) {
                    HStack {
                        Text(loc.text("System Volume", "Âm lượng hệ thống"))
                        Spacer()
                        Text("\(Int(sensorService.outputVolume * 100))% (\(sensorService.volumeChangeCount) Δ)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    Text(loc.text("Press physical Volume Up/Down buttons to verify change count increases.", "Bấm thử nút Tăng/Giảm âm lượng vật lý để kiểm tra số lần thay đổi (Δ)."))
                        .font(.caption)
                        .foregroundColor(.secondary)

                    Button(action: {
                        sensorService.triggerHapticTest()
                    }) {
                        HStack {
                            Image(systemName: "waveform")
                            Text(loc.text("Trigger Haptic / Vibration Pulse", "Thử rung (Taptic Engine)"))
                        }
                    }

                    TestStatusRow(
                        title: loc.text("Haptic / Vibration Result", "Kết quả Rung / Taptic"),
                        outcome: $store.hapticStatus,
                        loc: loc
                    )
                }
            }
            .listStyle(InsetGroupedListStyle())
            .navigationBarTitle(loc.text("Sensors & Report", "Cảm biến & Chẩn đoán"), displayMode: .inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(loc.text("Reset", "Đặt lại")) {
                        store.resetAll()
                    }
                }
            }
            .onDisappear {
                sensorService.stopProximity()
                sensorService.stopMotion()
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private func iconFor(_ severity: DiagnosticSeverity) -> String {
        switch severity {
        case .info: return "checkmark.circle.fill"
        case .warning: return "exclamationmark.triangle.fill"
        case .critical: return "xmark.circle.fill"
        }
    }
}
