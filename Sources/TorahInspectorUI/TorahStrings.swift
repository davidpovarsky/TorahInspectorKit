import Foundation
import TorahInspectorCore

public enum TorahStrings {
    public static var close: String { text("Close") }
    public static var insertIntoDocument: String { text("Insert into document") }
    public static var openInNewTab: String { text("Open in new tab") }
    public static var copy: String { text("Copy") }
    public static var viewDetails: String { text("View details") }
    public static var couldNotLoadRelatedSources: String { text("Could not load related sources") }
    public static var retry: String { text("Retry") }
    public static var studyTools: String { text("Study Tools") }
    public static var selectedSegment: String { text("Selected Segment") }
    public static var addNote: String { text("Add Note") }
    public static var expand: String { text("Expand") }

    public static func message(for error: Error, locale: Locale = .autoupdatingCurrent) -> String {
        if let provider = error as? TorahProviderError {
            switch provider {
            case .staleSource:
                return text("This source edition or library generation has changed.", locale: locale)
            case .staleProvider:
                return text("The source provider changed. Search again.", locale: locale)
            case .networkDisabled:
                return text("Online access is disabled.", locale: locale)
            case .unavailable:
                return text("This provider is unavailable.", locale: locale)
            case .capabilityUnavailable:
                return text("This source capability is unavailable.", locale: locale)
            default: return text("Could not load source", locale: locale)
            }
        }
        if let corpus = error as? TorahCorpusAccessError {
            switch corpus {
            case .missing: return corpusStatus(.missing, locale: locale)
            case .staleGeneration: return corpusStatus(.updating, locale: locale)
            case .corrupt: return corpusStatus(.corrupt, locale: locale)
            case .incompatible: return corpusStatus(.incompatible, locale: locale)
            default: return text("The local library could not be validated.", locale: locale)
            }
        }
        guard let torah = error as? TorahError else { return text("Could not load source", locale: locale) }
        switch torah {
        case .invalidReference: return text("The reference is not valid.", locale: locale)
        case .referenceTooBroad: return text("Choose a more specific source.", locale: locale)
        case .noText: return text("No text is available for this source.", locale: locale)
        case .missingProvider: return text("No Torah provider is available.", locale: locale)
        case .noResults: return text("No results", locale: locale)
        case .malformedResponse, .network: return text("Could not load source", locale: locale)
        case .storage: return text("Torah storage is unavailable.", locale: locale)
        }
    }

    public static func corpusStatus(_ status: TorahCorpusStatus, locale: Locale = .autoupdatingCurrent) -> String {
        let key: String
        switch status {
        case .missing: key = "Local library is not installed."
        case .installing: key = "Installing local library…"
        case .updating: key = "Updating local library…"
        case .incompatible: key = "Local library is incompatible."
        case .ready: key = "Local library is ready."
        case .corrupt: key = "Local library needs repair."
        }
        return text(key, locale: locale)
    }

    public static func text(_ key: String.LocalizationValue) -> String {
        String(localized: key, bundle: .module)
    }

    public static func text(_ key: String, locale: Locale) -> String {
        let rawLanguage = locale.identifier
            .split(whereSeparator: { $0 == "_" || $0 == "-" })
            .first
            .map(String.init)?
            .lowercased() ?? "en"
        let language = rawLanguage == "iw" ? "he" : rawLanguage
        guard let path = Bundle.module.path(forResource: language, ofType: "lproj"),
              let localizedBundle = Bundle(path: path) else {
            return NSLocalizedString(key, bundle: .module, comment: "")
        }
        return NSLocalizedString(key, bundle: localizedBundle, comment: "")
    }
}
