import Foundation
import Darwin

struct IOKitAudioReport {
    let isIOKitAccessible: Bool
    let matchedAudioServices: [String]
    let codecDriverDetected: Bool
    let speakerAmpDriverDetected: Bool
    let notes: String
}

/// Dynamically loads IOKit.framework at runtime (no private headers needed for Xcode builds)
/// and inspects loaded kernel audio drivers using TrollStore's unsandboxed entitlements.
final class IOKitAudioInspector {
    private typealias IOServiceMatchingFn = @convention(c) (UnsafePointer<CChar>) -> CFMutableDictionary?
    private typealias IOServiceGetMatchingServicesFn = @convention(c) (UInt32, CFDictionary?, UnsafeMutablePointer<UInt32>) -> Int32
    private typealias IOIteratorNextFn = @convention(c) (UInt32) -> UInt32
    private typealias IORegistryEntryGetNameFn = @convention(c) (UInt32, UnsafeMutablePointer<CChar>) -> Int32
    private typealias IOObjectReleaseFn = @convention(c) (UInt32) -> Int32

    static func inspect() -> IOKitAudioReport {
        guard let handle = dlopen("/System/Library/Frameworks/IOKit.framework/IOKit", RTLD_LAZY) else {
            return IOKitAudioReport(
                isIOKitAccessible: false,
                matchedAudioServices: [],
                codecDriverDetected: false,
                speakerAmpDriverDetected: false,
                notes: "IOKit.framework could not be opened."
            )
        }
        defer { dlclose(handle) }

        guard
            let symMatching = dlsym(handle, "IOServiceMatching"),
            let symGetServices = dlsym(handle, "IOServiceGetMatchingServices"),
            let symNext = dlsym(handle, "IOIteratorNext"),
            let symGetName = dlsym(handle, "IORegistryEntryGetName"),
            let symRelease = dlsym(handle, "IOObjectRelease")
        else {
            return IOKitAudioReport(
                isIOKitAccessible: false,
                matchedAudioServices: [],
                codecDriverDetected: false,
                speakerAmpDriverDetected: false,
                notes: "IOKit symbols unavailable."
            )
        }

        let ioServiceMatching = unsafeBitCast(symMatching, to: IOServiceMatchingFn.self)
        let ioServiceGetMatchingServices = unsafeBitCast(symGetServices, to: IOServiceGetMatchingServicesFn.self)
        let ioIteratorNext = unsafeBitCast(symNext, to: IOIteratorNextFn.self)
        let ioRegistryEntryGetName = unsafeBitCast(symGetName, to: IORegistryEntryGetNameFn.self)
        let ioObjectRelease = unsafeBitCast(symRelease, to: IOObjectReleaseFn.self)

        let candidateClasses = [
            "AppleEmbeddedAudioDevice",
            "IOAudio2Device",
            "AppleCS42L71Audio",
            "AppleCS42L73Audio",
            "AppleCS42L75Audio",
            "AppleCS35L19Amp",
            "AppleCS35L26Amp",
            "AppleCS35L27Amp",
            "AppleARMIISAudio",
            "AppleMCA2Switch"
        ]

        var found: [String] = []
        var anyCallSucceeded = false

        for className in candidateClasses {
            guard let matchingDict = ioServiceMatching(className) else { continue }
            var iterator: UInt32 = 0
            let kr = ioServiceGetMatchingServices(0, matchingDict, &iterator)
            if kr == 0 {
                anyCallSucceeded = true
                var entry = ioIteratorNext(iterator)
                while entry != 0 {
                    var nameBuffer = [CChar](repeating: 0, count: 128)
                    if ioRegistryEntryGetName(entry, &nameBuffer) == 0 {
                        let entryName = String(cString: nameBuffer)
                        let label = "\(className) → \(entryName)"
                        if !found.contains(label) {
                            found.append(label)
                        }
                    }
                    _ = ioObjectRelease(entry)
                    entry = ioIteratorNext(iterator)
                }
                _ = ioObjectRelease(iterator)
            }
        }

        let lowerJoined = found.joined(separator: " ").lowercased()
        let codecDetected = lowerJoined.contains("cs42") || lowerJoined.contains("codec") || lowerJoined.contains("ioaudio2") || lowerJoined.contains("embeddedaudio")
        let ampDetected = lowerJoined.contains("cs35") || lowerJoined.contains("amp") || lowerJoined.contains("speaker")

        let note: String
        if !anyCallSucceeded {
            note = "IOKit access blocked (running sandboxed without TrollStore entitlements)."
        } else if found.isEmpty {
            note = "IOKit accessible, no standard audio service names matched."
        } else {
            note = "IOKit accessible (TrollStore unsandboxed): \(found.count) audio service(s) enumerated."
        }

        return IOKitAudioReport(
            isIOKitAccessible: anyCallSucceeded,
            matchedAudioServices: found,
            codecDriverDetected: codecDetected,
            speakerAmpDriverDetected: ampDetected,
            notes: note
        )
    }
}
