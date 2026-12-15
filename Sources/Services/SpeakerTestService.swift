import Foundation
import AVFoundation

enum SpeakerTestMode: String, CaseIterable, Identifiable {
    case earpieceReceiver
    case bottomSpeaker
    case stereoLeftUpper
    case stereoRightLower
    case frequencySweep

    var id: String { rawValue }
}

final class SpeakerTestService: ObservableObject {
    @Published var activeMode: SpeakerTestMode? = nil
    @Published var currentFrequency: Double = 440
    @Published var lastError: String? = nil

    private var engine: AVAudioEngine?
    private var phase: Double = 0
    private var sweepElapsed: Double = 0

    func stop() {
        engine?.stop()
        engine = nil
        activeMode = nil
    }

    func play(mode: SpeakerTestMode) {
        if activeMode == mode {
            stop()
            return
        }
        stop()
        lastError = nil

        let session = AVAudioSession.sharedInstance()
        do {
            switch mode {
            case .earpieceReceiver:
                try session.setCategory(.playAndRecord, mode: .voiceChat, options: [])
                try session.overrideOutputAudioPort(.none)
                try session.setActive(true)
            case .bottomSpeaker, .stereoLeftUpper, .stereoRightLower, .frequencySweep:
                try session.setCategory(.playback, mode: .default, options: [])
                try session.setActive(true)
            }
        } catch {
            lastError = error.localizedDescription
            return
        }

        let audioEngine = AVAudioEngine()
        let mainMixer = audioEngine.mainMixerNode
        let outputFormat = audioEngine.outputNode.outputFormat(forBus: 0)
        let sampleRate = outputFormat.sampleRate > 0 ? outputFormat.sampleRate : 44100.0
        guard let stereoFormat = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 2) else {
            lastError = "Unable to create stereo audio format."
            return
        }

        phase = 0
        sweepElapsed = 0

        let leftGain: Float
        let rightGain: Float
        switch mode {
        case .stereoLeftUpper:
            leftGain = 0.55
            rightGain = 0.0
        case .stereoRightLower:
            leftGain = 0.0
            rightGain = 0.55
        case .earpieceReceiver:
            leftGain = 0.45
            rightGain = 0.45
        case .bottomSpeaker, .frequencySweep:
            leftGain = 0.50
            rightGain = 0.50
        }

        let sourceNode = AVAudioSourceNode(format: stereoFormat) { [weak self] _, _, frameCount, audioBufferList -> OSStatus in
            guard let self = self else { return noErr }
            let ablPointer = UnsafeMutableAudioBufferListPointer(audioBufferList)

            for frame in 0..<Int(frameCount) {
                let freq: Double
                switch mode {
                case .earpieceReceiver:
                    freq = 660.0
                case .bottomSpeaker:
                    freq = 440.0
                case .stereoLeftUpper:
                    freq = 523.25 // C5
                case .stereoRightLower:
                    freq = 392.00 // G4
                case .frequencySweep:
                    self.sweepElapsed += 1.0 / sampleRate
                    let cycle = self.sweepElapsed.truncatingRemainder(dividingBy: 5.0) / 5.0
                    freq = 200.0 * pow(40.0, cycle) // 200Hz -> 8000Hz log sweep
                }

                let sample = Float(sin(self.phase))
                self.phase += (2.0 * Double.pi * freq) / sampleRate
                if self.phase > 2.0 * Double.pi {
                    self.phase -= 2.0 * Double.pi
                }

                if ablPointer.count >= 2 {
                    if let leftBuf = ablPointer[0].mData?.assumingMemoryBound(to: Float.self) {
                        leftBuf[frame] = sample * leftGain
                    }
                    if let rightBuf = ablPointer[1].mData?.assumingMemoryBound(to: Float.self) {
                        rightBuf[frame] = sample * rightGain
                    }
                } else if ablPointer.count == 1,
                          let buf = ablPointer[0].mData?.assumingMemoryBound(to: Float.self) {
                    buf[frame] = sample * max(leftGain, rightGain)
                }
            }
            return noErr
        }

        audioEngine.attach(sourceNode)
        audioEngine.connect(sourceNode, to: mainMixer, format: stereoFormat)

        do {
            try audioEngine.start()
            self.engine = audioEngine
            self.activeMode = mode
        } catch {
            self.lastError = error.localizedDescription
            audioEngine.stop()
        }
    }
}
