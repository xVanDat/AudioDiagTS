import Foundation
import AVFoundation

struct AudioProbeResult {
    let timestamp: Date
    let sessionActivationMs: Double
    let sessionActivationError: String?
    let micPermissionStatus: String
    let isInputAvailable: Bool
    let availableInputNames: [String]
    let builtInMicDataSources: [String]
    let currentOutputRoutes: [String]
    let outputChannelCount: Int
    let hardwareSampleRate: Double
    let engineInputSampleRate: Double
    let engineInputChannelCount: UInt32
    let engineStartError: String?
    let iokitReport: IOKitAudioReport

    var hasAudioCodecAnomaly: Bool {
        if sessionActivationError != nil { return true }
        if !isInputAvailable { return true }
        if builtInMicDataSources.isEmpty && availableInputNames.isEmpty { return true }
        if engineInputSampleRate == 0 || engineInputChannelCount == 0 { return true }
        if engineStartError != nil { return true }
        if sessionActivationMs > 1200 { return true }
        return false
    }
}

final class AudioProbeService: ObservableObject {
    @Published var lastResult: AudioProbeResult?
    @Published var isProbing: Bool = false
    @Published var currentRouteSummary: String = ""

    private var routeObserver: NSObjectProtocol?

    init() {
        updateCurrentRouteSummary()
        routeObserver = NotificationCenter.default.addObserver(
            forName: AVAudioSession.routeChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.updateCurrentRouteSummary()
        }
    }

    deinit {
        if let obs = routeObserver {
            NotificationCenter.default.removeObserver(obs)
        }
    }

    func updateCurrentRouteSummary() {
        let route = AVAudioSession.sharedInstance().currentRoute
        let outputs = route.outputs.map { "\($0.portName) (\($0.portType.rawValue))" }
        let inputs = route.inputs.map { "\($0.portName)" }
        let outStr = outputs.isEmpty ? "None" : outputs.joined(separator: ", ")
        let inStr = inputs.isEmpty ? "None" : inputs.joined(separator: ", ")
        currentRouteSummary = "Out: \(outStr) | In: \(inStr)"
    }

    func runProbe(completion: ((AudioProbeResult) -> Void)? = nil) {
        guard !isProbing else { return }
        isProbing = true

        let session = AVAudioSession.sharedInstance()
        session.requestRecordPermission { [weak self] _ in
            DispatchQueue.global(qos: .userInitiated).async {
                let result = self?.executeProbeSync()
                DispatchQueue.main.async {
                    self?.isProbing = false
                    if let result = result {
                        self?.lastResult = result
                        self?.updateCurrentRouteSummary()
                        completion?(result)
                    }
                }
            }
        }
    }

    private func executeProbeSync() -> AudioProbeResult {
        let session = AVAudioSession.sharedInstance()
        let permissionStr: String
        switch session.recordPermission {
        case .granted: permissionStr = "Granted"
        case .denied: permissionStr = "Denied"
        case .undetermined: permissionStr = "Undetermined"
        @unknown default: permissionStr = "Unknown"
        }

        let startTime = CFAbsoluteTimeGetCurrent()
        var activationError: String? = nil
        do {
            try session.setCategory(.playAndRecord, mode: .measurement, options: [.defaultToSpeaker, .allowBluetooth])
            try session.setActive(true)
        } catch {
            activationError = error.localizedDescription
        }
        let elapsedMs = (CFAbsoluteTimeGetCurrent() - startTime) * 1000.0

        let inputs = session.availableInputs ?? []
        let inputNames = inputs.map { "\($0.portName) (\($0.portType.rawValue))" }

        var dataSourceNames: [String] = []
        if let builtInMic = inputs.first(where: { $0.portType == .builtInMic }) {
            let sources = builtInMic.dataSources ?? []
            dataSourceNames = sources.map { source in
                let loc = source.location?.rawValue ?? "Unknown"
                return "\(source.dataSourceName) [\(loc)]"
            }
        }

        let outputs = session.currentRoute.outputs.map { "\($0.portName) (\($0.portType.rawValue))" }
        let outputChannels = session.outputNumberOfChannels
        let hwSampleRate = session.sampleRate

        var engineInputRate: Double = 0
        var engineInputChannels: UInt32 = 0
        var engineError: String? = nil

        let engine = AVAudioEngine()
        let inputNode = engine.inputNode
        let format = inputNode.outputFormat(forBus: 0)
        engineInputRate = format.sampleRate
        engineInputChannels = format.channelCount

        if engineInputRate > 0 && engineInputChannels > 0 {
            do {
                inputNode.installTap(onBus: 0, bufferSize: 1024, format: format) { _, _ in }
                try engine.start()
                Thread.sleep(forTimeInterval: 0.08)
                inputNode.removeTap(onBus: 0)
                engine.stop()
            } catch {
                engineError = error.localizedDescription
                inputNode.removeTap(onBus: 0)
                engine.stop()
            }
        } else {
            engineError = "Input format invalid (sampleRate=\(engineInputRate), ch=\(engineInputChannels))"
        }

        let iokit = IOKitAudioInspector.inspect()

        return AudioProbeResult(
            timestamp: Date(),
            sessionActivationMs: elapsedMs,
            sessionActivationError: activationError,
            micPermissionStatus: permissionStr,
            isInputAvailable: session.isInputAvailable,
            availableInputNames: inputNames,
            builtInMicDataSources: dataSourceNames,
            currentOutputRoutes: outputs,
            outputChannelCount: outputChannels,
            hardwareSampleRate: hwSampleRate,
            engineInputSampleRate: engineInputRate,
            engineInputChannelCount: engineInputChannels,
            engineStartError: engineError,
            iokitReport: iokit
        )
    }
}
