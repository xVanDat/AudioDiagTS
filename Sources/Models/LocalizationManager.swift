import Foundation
import SwiftUI

enum AppLanguage: String, CaseIterable, Identifiable {
    case en = "en"
    case vi = "vi"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .en: return "English"
        case .vi: return "Tiếng Việt"
        }
    }
}

final class LocalizationManager: ObservableObject {
    static let shared = LocalizationManager()

    @Published var language: AppLanguage {
        didSet {
            UserDefaults.standard.set(language.rawValue, forKey: "AudioDiagTS.language")
        }
    }

    init() {
        if let saved = UserDefaults.standard.string(forKey: "AudioDiagTS.language"),
           let lang = AppLanguage(rawValue: saved) {
            self.language = lang
        } else {
            self.language = .en
        }
    }

    func text(_ en: String, _ vi: String) -> String {
        language == .en ? en : vi
    }
}
