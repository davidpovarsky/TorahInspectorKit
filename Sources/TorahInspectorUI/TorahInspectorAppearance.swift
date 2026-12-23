import SwiftUI

public enum TorahInspectorTextRole: Sendable {
    case heading
    case body
    case sourceBody
    case caption
    case button
}

@MainActor
public struct TorahInspectorTheme {
    public var primaryText: Color
    public var secondaryText: Color
    public var accent: Color
    public var background: Color
    public var elevatedSurface: Color
    public var divider: Color
    /// Optional host components; the default keeps the native look.
    public var components: TorahInspectorComponents
    /// Only the native theme draws `TorahInspectorTextStyle` with system fonts.
    /// Other themes without a text component fall back to their own renderer.
    private(set) var usesSystemText = false
    private let textRenderer: (String, TorahInspectorTextRole) -> AnyView

    public init(
        primaryText: Color,
        secondaryText: Color,
        accent: Color,
        background: Color,
        elevatedSurface: Color,
        divider: Color,
        components: TorahInspectorComponents = TorahInspectorComponents(),
        textRenderer: @escaping (String, TorahInspectorTextRole) -> AnyView
    ) {
        self.primaryText = primaryText
        self.secondaryText = secondaryText
        self.accent = accent
        self.background = background
        self.elevatedSurface = elevatedSurface
        self.divider = divider
        self.components = components
        self.textRenderer = textRenderer
    }

    public func text(_ value: String, role: TorahInspectorTextRole) -> AnyView {
        textRenderer(value, role)
    }

    static let nativeDivider = Color.secondary.opacity(0.25)

    public static let native: TorahInspectorTheme = {
        var theme = TorahInspectorTheme(
            primaryText: .primary,
            secondaryText: .secondary,
            accent: .accentColor,
            background: .torahSystemBackground,
            elevatedSurface: .torahSecondarySystemBackground,
            divider: nativeDivider
        ) { value, role in
            AnyView(Text(value).font(role.font))
        }
        theme.usesSystemText = true
        return theme
    }()
}

private extension TorahInspectorTextRole {
    var font: Font {
        switch self {
        case .heading: .headline
        case .body: .body
        case .sourceBody: .system(size: 18)
        case .caption: .caption
        case .button: .body.weight(.medium)
        }
    }
}

enum TorahInspectorAppearance {
    static let referenceSymbol = "book.closed"
    static let topicSymbol = "tag"
}
