import Foundation
import UIKit
import CoreMotion
import AVFoundation
import AudioToolbox

final class SensorTestService: ObservableObject {
    @Published var isProximityMonitoring: Bool = false
    @Published var isProximityNear: Bool = false
    @Published var proximityTriggerCount: Int = 0

    @Published var isMotionActive: Bool = false
    @Published var accelX: Double = 0
    @Published var accelY: Double = 0
    @Published var accelZ: Double = 0
    @Published var gyroX: Double = 0
    @Published var gyroY: Double = 0
    @Published var gyroZ: Double = 0
    @Published var isAccelerometerAvailable: Bool = false
    @Published var isGyroAvailable: Bool = false

    @Published var outputVolume: Float = AVAudioSession.sharedInstance().outputVolume
    @Published var volumeChangeCount: Int = 0

    private let motionManager = CMMotionManager()
    private var proximityObserver: NSObjectProtocol?
    private var volumeObservation: NSKeyValueObservation?

    init() {
        isAccelerometerAvailable = motionManager.isAccelerometerAvailable
        isGyroAvailable = motionManager.isGyroAvailable

        let session = AVAudioSession.sharedInstance()
        try? session.setActive(true)
        outputVolume = session.outputVolume
        volumeObservation = session.observe(\.outputVolume, options: [.new]) { [weak self] _, change in
            if let val = change.newValue {
                DispatchQueue.main.async {
                    self?.outputVolume = val
                    self?.volumeChangeCount += 1
                }
            }
        }
    }

    deinit {
        stopProximity()
        stopMotion()
        volumeObservation?.invalidate()
    }

    func toggleProximity() {
        if isProximityMonitoring {
            stopProximity()
        } else {
            startProximity()
        }
    }

    func startProximity() {
        UIDevice.current.isProximityMonitoringEnabled = true
        isProximityMonitoring = UIDevice.current.isProximityMonitoringEnabled
        isProximityNear = UIDevice.current.proximityState

        proximityObserver = NotificationCenter.default.addObserver(
            forName: UIDevice.proximityStateDidChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            let near = UIDevice.current.proximityState
            self?.isProximityNear = near
            if near {
                self?.proximityTriggerCount += 1
            }
        }
    }

    func stopProximity() {
        if let obs = proximityObserver {
            NotificationCenter.default.removeObserver(obs)
            proximityObserver = nil
        }
        UIDevice.current.isProximityMonitoringEnabled = false
        isProximityMonitoring = false
        isProximityNear = false
    }

    func toggleMotion() {
        if isMotionActive {
            stopMotion()
        } else {
            startMotion()
        }
    }

    func startMotion() {
        if motionManager.isAccelerometerAvailable {
            motionManager.accelerometerUpdateInterval = 0.15
            motionManager.startAccelerometerUpdates(to: .main) { [weak self] data, _ in
                guard let acc = data?.acceleration else { return }
                self?.accelX = acc.x
                self?.accelY = acc.y
                self?.accelZ = acc.z
            }
        }
        if motionManager.isGyroAvailable {
            motionManager.gyroUpdateInterval = 0.15
            motionManager.startGyroUpdates(to: .main) { [weak self] data, _ in
                guard let rot = data?.rotationRate else { return }
                self?.gyroX = rot.x
                self?.gyroY = rot.y
                self?.gyroZ = rot.z
            }
        }
        isMotionActive = true
    }

    func stopMotion() {
        motionManager.stopAccelerometerUpdates()
        motionManager.stopGyroUpdates()
        isMotionActive = false
    }

    func triggerHapticTest() {
        let generator = UIImpactFeedbackGenerator(style: .heavy)
        generator.prepare()
        generator.impactOccurred()
        AudioServicesPlaySystemSound(kSystemSoundID_Vibrate)
    }
}
