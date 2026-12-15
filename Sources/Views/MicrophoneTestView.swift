import SwiftUI

struct MicrophoneTestView: View {
    @ObservedObject var micService: MicrophoneTestService
    @ObservedObject var store: DiagnosticStore
    @ObservedObject var loc: LocalizationManager

    private var normalizedLevel: Double {
        let clamped = max(-80.0, min(0.0, Double(micService.currentDecibels)))
        return (clamped + 80.0) / 80.0
    }

    var body: some View {
        NavigationView {
            List {
                // Live Mic Selector & Meter
                Section(header: Text(loc.text("Select Built-In Microphone", "Chọn Micro để kiểm tra"))) {
                    Picker(loc.text("Microphone", "Micro"), selection: $micService.selectedPosition) {
                        ForEach(MicPosition.allCases) { pos in
                            Text(pos.rawValue).tag(pos)
                        }
                    }
                    .pickerStyle(SegmentedPickerStyle())
                    .onChange(of: micService.selectedPosition) { newPos in
                        if micService.isMonitoring {
                            micService.startMonitoring(position: newPos)
                        }
                    }

                    Text(micService.selectedPosition.title(loc))
                        .font(.subheadline)
                        .fontWeight(.medium)

                    Text("\(loc.text("Active Source:", "Nguồn thu đang chọn:")) \(micService.activeDataSourceName)")
                        .font(.caption)
                        .foregroundColor(.secondary)

                    // VU Meter
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(String(format: "Live: %.1f dB", micService.currentDecibels))
                                .font(.caption)
                            Spacer()
                            Text(String(format: "Peak: %.1f dB", micService.peakDecibels))
                                .font(.caption)
                                .fontWeight(.semibold)
                                .foregroundColor(micService.peakDecibels > -35 ? .green : .orange)
                        }
                        ProgressView(value: normalizedLevel)
                            .accentColor(normalizedLevel > 0.7 ? .green : (normalizedLevel > 0.25 ? .blue : .orange))
                    }
                    .padding(.vertical, 4)

                    if let err = micService.lastError {
                        Text("Error: \(err)")
                            .font(.caption)
                            .foregroundColor(.red)
                    }

                    HStack(spacing: 12) {
                        Button(action: {
                            if micService.isMonitoring {
                                micService.stopAll()
                            } else {
                                micService.startMonitoring(position: micService.selectedPosition)
                            }
                        }) {
                            HStack {
                                Image(systemName: micService.isMonitoring ? "stop.fill" : "mic.fill")
                                Text(micService.isMonitoring ? loc.text("Stop Meter", "Dừng đo") : loc.text("Live Meter", "Đo dB trực tiếp"))
                            }
                            .font(.subheadline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(micService.isMonitoring ? Color.red.opacity(0.15) : Color.blue.opacity(0.15))
                            .foregroundColor(micService.isMonitoring ? .red : .blue)
                            .cornerRadius(8)
                        }
                        .buttonStyle(PlainButtonStyle())

                        Button(action: {
                            micService.recordThreeSeconds(position: micService.selectedPosition)
                        }) {
                            HStack {
                                Image(systemName: "record.circle")
                                Text(micService.isRecording ? loc.text("Recording...", "Đang ghi...") : loc.text("Record 3s", "Ghi thử 3s"))
                            }
                            .font(.subheadline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(Color.orange.opacity(0.15))
                            .foregroundColor(.orange)
                            .cornerRadius(8)
                        }
                        .buttonStyle(PlainButtonStyle())
                        .disabled(micService.isRecording)
                    }

                    if micService.hasRecording {
                        Button(action: {
                            micService.playRecording()
                        }) {
                            HStack {
                                Image(systemName: micService.isPlayingBack ? "speaker.wave.3.fill" : "play.fill")
                                Text(micService.isPlayingBack
                                     ? loc.text("Playing Back...", "Đang phát lại...")
                                     : loc.text("Play Recorded Clip", "Nghe lại đoạn vừa ghi"))
                            }
                        }
                    }
                }

                // Mark Results per Mic
                Section(header: Text(loc.text("Mark Each Microphone Result", "Đánh dấu kết quả từng Micro"))) {
                    TestStatusRow(
                        title: loc.text("Bottom Mic (Calls / Charging Flex)", "Micro dưới (Nghe gọi / Cáp sạc)"),
                        outcome: $store.bottomMicStatus,
                        loc: loc
                    )
                    TestStatusRow(
                        title: loc.text("Front Mic (Siri / Front Flex)", "Micro trước (Siri / Cáp trên)"),
                        outcome: $store.frontMicStatus,
                        loc: loc
                    )
                    TestStatusRow(
                        title: loc.text("Rear Mic (Camera / Noise Cancel)", "Micro sau (Quay phim / Lọc ồn)"),
                        outcome: $store.rearMicStatus,
                        loc: loc
                    )
                }

                if !micService.availableSourceLabels.isEmpty {
                    Section(header: Text(loc.text("System Data Sources", "Danh sách DataSource từ iOS"))) {
                        ForEach(micService.availableSourceLabels, id: \.self) { label in
                            Text("• \(label)").font(.caption)
                        }
                    }
                }
            }
            .listStyle(InsetGroupedListStyle())
            .navigationBarTitle(loc.text("Microphones", "Test Micro"), displayMode: .inline)
            .onAppear {
                micService.refreshDataSources()
            }
            .onDisappear {
                micService.stopAll()
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
}
