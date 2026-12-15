import Foundation
import AVFoundation

enum MicPosition: String, CaseIterable, Identifiable {
    case bottom = "Bottom"
    case front = "Front"
    case back = "Back"

    var id: String { rawValue }

    var avLocation: AVAudioSession.Location {
        switch self {
        case .bottom: return .lower
        case .front: return .upper
        case .back: return .upper
        }
    }

    var preferredOrientation: AVAudioSession.Orientation {
        switch self {
        case .bottom: return .bottom
        case .front: return .front
        case .back: return .back
        }
    }

    func title(_ loc: LocalizationManager) -> String {
        switch self {
        case .bottom: return loc.text("Bottom Mic (Primary / Calls)", "Micro dưới (Chính / Nghe gọi)")
        case .front: return loc.text("Front Mic (Siri / FaceTime)", "Micro trước (Siri / FaceTime)")
        case .back: return loc.text("Rear Mic (Camera / Noise Cancel)", "Micro sau (Camera / Lọc ồn)")
        }
    }
}

final class MicrophoneTestService: NSObject, ObservableObject, AVAudioPlayerDelegate {
    @Published var isMonitoring: Bool = false
    @Published var isRecording: Bool = false
    @Published var isPlayingBack: Bool = false
    @Published var selectedPosition: MicPosition = .bottom
    @Published var activeDataSourceName: String = "—"
    @Published var availableSourceLabels: [String] = []
    @Published var currentDecibels: Float = -80.0
    @Published var peakDecibels: Float = -80.0
    @Published var hasRecording: Bool = false
    @Published var lastError: String? = nil

    private var engine: AVAudioEngine?
    private var recorder: AVAudioRecorder?
    private var player: AVAudioPlayer?
    private var meterTimer: Timer?

    private var recordingURL: URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("audiodiag_mic_test.m4a")
    }

    func refreshDataSources() {
        let session = AVAudioSession.sharedInstance()
        guard let builtInMic = session.availableInputs?.first(where: { $0.portType == .builtInMic }) else {
            availableSourceLabels = []
            activeDataSourceName = "No Built-In Mic Found"
            return
        }
        let sources = builtInMic.dataSources ?? []
        availableSourceLabels = sources.map { src in
            let orient = src.orientation?.rawValue ?? "?"
            return "\(src.dataSourceName) (\(orient))"
        }
    }

    private func configureSession(for position: MicPosition) throws {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playAndRecord, mode: .measurement, options: [.defaultToSpeaker])
        try session.setActive(true)

        guard let builtInMic = session.availableInputs?.first(where: { $0.portType == .builtInMic }) else {
            throw NSError(domain: "AudioDiagTS", code: -1, userInfo: [
                NSLocalizedDescriptionKey: "Built-In Microphone not available (possible Audio Codec failure)."
            ])
        }
        try session.setPreferredInput(builtInMic)

        let sources = builtInMic.dataSources ?? []
        availableSourceLabels = sources.map { "\($0.dataSourceName) (\($0.orientation?.rawValue ?? "?"))" }

        if let matched = sources.first(where: { $0.orientation == position.preferredOrientation })
            ?? sources.first(where: { $0.dataSourceName.lowercased().contains(position.rawValue.lowercased()) }) {
            try builtInMic.setPreferredDataSource(matched)
            activeDataSourceName = "\(matched.dataSourceName) (\(matched.orientation?.rawValue ?? "?"))"
        } else if let first = sources.first {
            try builtInMic.setPreferredDataSource(first)
            activeDataSourceName = "\(first.dataSourceName) (Fallback)"
        } else {
            activeDataSourceName = "Default (No DataSources)"
        }
    }

    func startMonitoring(position: MicPosition) {
        stopAll()
        selectedPosition = position
        lastError = nil
        peakDecibels = -80.0
        currentDecibels = -80.0

        do {
            try configureSession(for: position)
            let audioEngine = AVAudioEngine()
            let inputNode = audioEngine.inputNode
            let format = inputNode.outputFormat(forBus: 0)
            guard format.sampleRate > 0 && format.channelCount > 0 else {
                lastError = "Audio input format invalid (sampleRate=0). Likely Audio IC failure."
                return
            }

            inputNode.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak self] buffer, _ in
                guard let channelData = buffer.floatChannelData?[0] else { return }
                let frames = Int(buffer.frameLength)
                guard frames > 0 else { return }
                var sum: Float = 0
                for i in 0..<frames {
                    let s = channelData[i]
                    sum += s * s
                }
                let rms = sqrt(sum / Float(frames))
                let db = max(-80.0, 20.0 * log10(max(rms, 0.0001)))
                DispatchQueue.main.async {
                    self?.currentDecibels = db
                    if let currentPeak = self?.peakDecibels, db > currentPeak {
                        self?.peakDecibels = db
                    }
                }
            }

            try audioEngine.start()
            self.engine = audioEngine
            self.isMonitoring = true
        } catch {
            lastError = error.localizedDescription
        }
    }

    func recordThreeSeconds(position: MicPosition) {
        stopAll()
        selectedPosition = position
        lastError = nil
        peakDecibels = -80.0
        currentDecibels = -80.0

        do {
            try configureSession(for: position)
            let settings: [String: Any] = [
                AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
                AVSampleRateKey: 44100.0,
                AVNumberOfChannelsKey: 1,
                AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
            ]
            let rec = try AVAudioRecorder(url: recordingURL, settings: settings)
            rec.isMeteringEnabled = true
            guard rec.record(forDuration: 3.0) else {
                lastError = "Failed to start AVAudioRecorder (Audio Codec may be unresponsive)."
                return
            }
            recorder = rec
            isRecording = true

            meterTimer = Timer.scheduledTimer(withTimeInterval: 0.08, repeats: true) { [weak self] timer in
                guard let self = self, let rec = self.recorder else {
                    timer.invalidate()
                    return
                }
                if !rec.isRecording {
                    timer.invalidate()
                    self.isRecording = false
                    self.hasRecording = FileManager.default.fileExists(atPath: self.recordingURL.path)
                    return
                }
                rec.updateMeters()
                let power = max(-80.0, rec.averagePower(forChannel: 0))
                self.currentDecibels = power
                if power > self.peakDecibels {
                    self.peakDecibels = power
                }
            }
        } catch {
            lastError = error.localizedDescription
        }
    }

    func playRecording() {
        stopMonitoringAndRecording()
        guard FileManager.default.fileExists(atPath: recordingURL.path) else { return }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default)
            try session.setActive(true)
            let audioPlayer = try AVAudioPlayer(contentsOf: recordingURL)
            audioPlayer.delegate = self
            audioPlayer.play()
            self.player = audioPlayer
            self.isPlayingBack = true
        } catch {
            lastError = error.localizedDescription
        }
    }

    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        DispatchQueue.main.async {
            self.isPlayingBack = false
        }
    }

    private func stopMonitoringAndRecording() {
        meterTimer?.invalidate()
        meterTimer = nil
        recorder?.stop()
        recorder = nil
        isRecording = false

        if let eng = engine {
            eng.inputNode.removeTap(onBus: 0)
            eng.stop()
            engine = nil
        }
        isMonitoring = false
    }

    func stopAll() {
        stopMonitoringAndRecording()
        player?.stop()
        player = nil
        isPlayingBack = false
    }
}
