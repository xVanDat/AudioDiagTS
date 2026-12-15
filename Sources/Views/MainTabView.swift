import SwiftUI

struct MainTabView: View {
    private let profile = DeviceHardwareProfile.current()
    @StateObject private var loc = LocalizationManager.shared
    @StateObject private var probeService = AudioProbeService()
    @StateObject private var speakerService = SpeakerTestService()
    @StateObject private var micService = MicrophoneTestService()
    @StateObject private var sensorService = SensorTestService()
    @StateObject private var store = DiagnosticStore()

    var body: some View {
        TabView {
            OverviewView(profile: profile, probeService: probeService, loc: loc)
                .tabItem {
                    Image(systemName: "cpu")
                    Text(loc.text("Overview", "Tổng quan"))
                }

            SpeakerTestView(profile: profile, speakerService: speakerService, store: store, loc: loc)
                .tabItem {
                    Image(systemName: profile.speakerConfig == .stereo ? "hifispeaker.2.fill" : "speaker.wave.3.fill")
                    Text(loc.text("Speakers", "Loa"))
                }

            MicrophoneTestView(micService: micService, store: store, loc: loc)
                .tabItem {
                    Image(systemName: "mic.fill")
                    Text(loc.text("Mics", "Micro"))
                }

            SensorAndReportView(
                profile: profile,
                sensorService: sensorService,
                probeService: probeService,
                store: store,
                loc: loc
            )
            .tabItem {
                Image(systemName: "waveform.path.ecg")
                Text(loc.text("Diagnosis", "Chẩn đoán"))
            }
        }
    }
}
