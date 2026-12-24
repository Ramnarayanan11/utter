import Foundation

// MARK: - Feature switch

/// 3.0 ships one on-device model (Whisper Small, English). The model picker stays in the
/// code, hidden, until a real need shows up.
enum FeatureFlags {
    static let localModelChoice = false
}

// MARK: - Choices

/// On-device Whisper models (Core ML builds from argmaxinc/whisperkit-coreml)
enum LocalModel: String, CaseIterable, Identifiable {
    case baseEn = "openai_whisper-base.en"
    case smallEn = "openai_whisper-small.en"
    case largeV3Turbo = "openai_whisper-large-v3-v20240930_turbo_632MB"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .baseEn: return "Fast (English)"
        case .smallEn: return "Balanced (English)"
        case .largeV3Turbo: return "Accurate (multilingual)"
        }
    }

    var detail: String {
        switch self {
        case .baseEn: return "Whisper Base, 147 MB. Quickest, less accurate."
        case .smallEn: return "Whisper Small, 487 MB. The default."
        case .largeV3Turbo: return "Whisper Large v3 Turbo, 646 MB. Best accuracy, 99 languages, slower on older Macs."
        }
    }

    /// Hugging Face repo WhisperKit looks for the tokenizer under
    var tokenizer: String {
        switch self {
        case .baseEn: return "openai/whisper-base.en"
        case .smallEn: return "openai/whisper-small.en"
        case .largeV3Turbo: return "openai/whisper-large-v3"
        }
    }

    static let defaultsKey = "localModel"
    static var current: LocalModel {
        guard FeatureFlags.localModelChoice else { return .smallEn }
        return LocalModel(rawValue: UserDefaults.standard.string(forKey: defaultsKey) ?? "") ?? .smallEn
    }
}
