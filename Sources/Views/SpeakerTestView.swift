import SwiftUI

struct SpeakerTestView: View {
    let profile: DeviceHardwareProfile
    @ObservedObject var speakerService: SpeakerTestService
    @ObservedObject var store: DiagnosticStore
    @ObservedObject var loc: LocalizationManager

    var body: some View {
        NavigationView {
            List {
                Section(header: Text(loc.text("Speaker Configuration", "Cấu hình loa máy này"))) {
                    HStack {
                        Image(systemName: profile.speakerConfig == .stereo ? "hifispeaker.2.fill" : "speaker.wave.3.fill")
                            .foregroundColor(.blue)
                        Text(profile.speakerConfig.label(loc))
                            .font(.subheadline)
                            .fontWeight(.medium)
                    }
                    if let err = speakerService.lastError {
                        Text("Error: \(err)")
                            .font(.caption)
                            .foregroundColor(.red)
                    }
                }

                // Core Call & Media Speakers
                Section(header: Text(loc.text("Earpiece & Loudspeaker Tests", "Test Loa thoại & Loa ngoài"))) {
                    playButton(
                        mode: .earpieceReceiver,
                        title: loc.text("Play Earpiece Receiver (Hold to Ear)", "Phát Loa thoại (Áp tai nghe)"),
                        subtitle: loc.text("660 Hz call-mode tone via receiver", "Tín hiệu 660 Hz qua chế độ gọi thoại")
                    )
                    TestStatusRow(
                        title: loc.text("Earpiece Result", "Kết quả Loa thoại"),
                        outcome: $store.earpieceStatus,
                        loc: loc
                    )

                    playButton(
                        mode: .bottomSpeaker,
                        title: loc.text("Play Bottom Loudspeaker", "Phát Loa ngoài phía dưới"),
                        subtitle: loc.text("440 Hz tone via main media speaker", "Tín hiệu 440 Hz qua loa phát nhạc")
                    )
                    TestStatusRow(
                        title: loc.text("Bottom Speaker Result", "Kết quả Loa ngoài"),
                        outcome: $store.bottomSpeakerStatus,
                        loc: loc
                    )
                }

                // Stereo Separation (Only applicable for 2-speaker devices: iPhone 7 -> 8 Plus)
                Section(header: Text(loc.text("Stereo Channel Isolation (2-Speaker Models)", "Tách kênh Stereo (Máy 2 loa 7 → 8 Plus)"))) {
                    if profile.speakerConfig == .stereo {
                        playButton(
                            mode: .stereoLeftUpper,
                            title: loc.text("Left Channel Only (Upper Speaker)", "Chỉ kênh Trái (Loa trên / Loa thoại)"),
                            subtitle: loc.text("Tests Upper Speaker Amp independently (523 Hz)", "Test riêng IC khuếch đại loa trên (523 Hz)")
                        )
                        TestStatusRow(
                            title: loc.text("Upper Stereo Result", "Kết quả Loa trên (Stereo)"),
                            outcome: $store.stereoUpperStatus,
                            loc: loc
                        )

                        playButton(
                            mode: .stereoRightLower,
                            title: loc.text("Right Channel Only (Lower Speaker)", "Chỉ kênh Phải (Loa dưới)"),
                            subtitle: loc.text("Tests Lower Speaker Amp independently (392 Hz)", "Test riêng IC khuếch đại loa dưới (392 Hz)")
                        )
                        TestStatusRow(
                            title: loc.text("Lower Stereo Result", "Kết quả Loa dưới (Stereo)"),
                            outcome: $store.stereoLowerStatus,
                            loc: loc
                        )
                    } else {
                        Text(loc.text(
                            "\(profile.modelName) has a single Mono loudspeaker. Stereo channel separation is not applicable.",
                            "\(profile.modelName) chỉ có 1 loa ngoài Mono nên không hỗ trợ tách kênh Stereo."
                        ))
                        .font(.caption)
                        .foregroundColor(.secondary)
                    }
                }

                // Frequency Sweep
                Section(header: Text(loc.text("Distortion & Dust Check (200 Hz – 8 kHz)", "Kiểm tra loa rè / nghẹt bụi (200 Hz – 8 kHz)"))) {
                    playButton(
                        mode: .frequencySweep,
                        title: loc.text("Run Frequency Sweep", "Chạy quét tần số"),
                        subtitle: loc.text("Listen for rattling, buzzing, or sudden volume drops", "Lắng nghe xem có tiếng rè, vỡ âm hoặc hụt tiếng không")
                    )
                    TestStatusRow(
                        title: loc.text("Sweep Quality", "Chất lượng âm thanh"),
                        outcome: $store.sweepStatus,
                        loc: loc
                    )
                }
            }
            .listStyle(InsetGroupedListStyle())
            .navigationBarTitle(loc.text("Speakers", "Test Loa"), displayMode: .inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    if speakerService.activeMode != nil {
                        Button(loc.text("Stop", "Dừng")) {
                            speakerService.stop()
                        }
                        .foregroundColor(.red)
                    }
                }
            }
            .onDisappear {
                speakerService.stop()
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private func playButton(mode: SpeakerTestMode, title: String, subtitle: String) -> some View {
        let isPlaying = speakerService.activeMode == mode
        return Button(action: {
            speakerService.play(mode: mode)
        }) {
            HStack {
                Image(systemName: isPlaying ? "stop.circle.fill" : "play.circle.fill")
                    .font(.title2)
                    .foregroundColor(isPlaying ? .red : .blue)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(.primary)
                    Text(subtitle)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                Spacer()
            }
            .padding(.vertical, 2)
        }
    }
}
