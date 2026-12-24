import SwiftUI
import TorahInspectorCore

/// The detailed typography used by the inspector. Kept apart from
/// `TorahInspectorTextRole`, whose cases existing hosts switch over exhaustively.
/// Hosts should keep a `default` branch; `role` gives the closest coarse role.
public enum TorahInspectorTextStyle: CaseIterable, Sendable {
    case navigationTitle
    case panelTitle
    case heading
    case rowTitle
    case body
    case sourceBody
    case expandedSource
    case commentary
    case message
    case notice
    case caption
    case captionStrong
    case footnote
    case footnoteStrong
    case button
    /// A plain text button such as Retry.
    case action
    case emptyTitle
    case emptyMessage

    public var role: TorahInspectorTextRole {
        switch self {
        case .navigationTitle, .panelTitle, .heading, .rowTitle, .emptyTitle: .heading
        case .body, .message, .emptyMessage: .body
        case .sourceBody, .expandedSource, .commentary: .sourceBody
        case .notice, .caption, .captionStrong, .footnote, .footnoteStrong: .caption
        case .button, .action: .button
        }
    }

    /// The system font of the native look. Nil inherits the surrounding font.
    var nativeFont: Font? {
        switch self {
        case .navigationTitle, .action, .emptyTitle, .emptyMessage: nil
        case .panelTitle: .title3.weight(.semibold)
        case .heading: .headline
        case .rowTitle: .subheadline.weight(.semibold)
        case .body, .expandedSource: .body
        case .sourceBody: .system(size: 18)
        case .commentary: .system(size: 15)
        case .message: .subheadline
        case .notice: .callout
        case .caption: .caption
        case .captionStrong: .caption.weight(.semibold)
        case .footnote: .caption2
        case .footnoteStrong: .caption2.weight(.semibold)
        case .button: .body.weight(.medium)
        }
    }
}

/// The color travels with the text because a design-system label may set its own
/// default color, which an outer `foregroundStyle` cannot override.
public struct TorahInspectorTextContext {
    public let value: String
    public let style: TorahInspectorTextStyle
    public let color: Color
}

/// Hosts should return nil for icons they do not supply, including future cases.
public enum TorahInspectorIcon: Hashable, Sendable {
    case add
    case close
    case search
    case showTools
    case fullSource
    case enlarge
    case expand
    case collapse
    case reference
    case topic
    case document(TorahRelatedDocument)
    case openInNewTab
    case viewDetails
    case info
    case warning
    case libraryReady
    case library

    var systemName: String {
        switch self {
        case .add: "plus"
        case .close: "xmark"
        case .search: "magnifyingglass"
        case .showTools: "slider.horizontal.3"
        case .fullSource, .reference: "book.closed"
        case .enlarge: "arrow.up.left.and.arrow.down.right"
        case .expand: "chevron.down"
        case .collapse: "chevron.up"
        case .topic: "tag"
        case .document(let document): document.iconName ?? (document.kind == .note ? "note.text" : "doc.text")
        case .openInNewTab: "arrow.up.right.square"
        case .viewDetails: "chevron.forward"
        case .info: "info.circle"
        case .warning: "exclamationmark.circle"
        case .libraryReady: "checkmark.circle"
        case .library: "books.vertical"
        }
    }
}

public struct TorahInspectorToolTabsContext {
    public struct Item: Identifiable, Equatable, Sendable {
        public let id: TorahStudyToolID
        public let title: String
    }

    public let items: [Item]
    public let selection: Binding<TorahStudyToolID>
}

public struct TorahInspectorButtonContext {
    public enum Prominence: Sendable {
        case primary
        case secondary
    }

    public let title: String
    public let icon: TorahInspectorIcon?
    public let prominence: Prominence
    public let action: @MainActor () -> Void
}

public struct TorahInspectorContainerContext {
    public enum Kind: Sendable {
        case commentaryGroup
        case source
        case relatedDocument
        case note
        case searchResult
        case topic
        case notice
        case selectedSegment
    }

    public let kind: Kind
    /// True for an expanded source.
    public let isHighlighted: Bool
    /// True for a source inside a commentary group that draws its own container.
    public let isNested: Bool
    /// Unpadded and undecorated: the host owns padding, fill, shape and divider.
    public let content: AnyView
}

public struct TorahInspectorSearchFieldContext {
    public let text: Binding<String>
    public let placeholder: String
    /// Apply this to the text field itself, so automation still finds the field.
    public let accessibilityIdentifier: String
}

/// Optional host components. Every nil value keeps the package's native look.
/// The package keeps ownership of behaviour, gestures and accessibility.
@MainActor
public struct TorahInspectorComponents {
    public var text: ((TorahInspectorTextContext) -> AnyView)?
    public var icon: ((TorahInspectorIcon) -> AnyView?)?
    /// The host should mark the chosen item with the `.isSelected` trait.
    public var toolTabs: ((TorahInspectorToolTabsContext) -> AnyView)?
    public var button: ((TorahInspectorButtonContext) -> AnyView)?
    public var container: ((TorahInspectorContainerContext) -> AnyView)?
    public var searchField: ((TorahInspectorSearchFieldContext) -> AnyView)?
    /// The words for a document's date, for a host with a calendar setting of its own.
    public var date: ((Date) -> String)?
    /// Distance between rows. Flat rows with their own divider use zero.
    public var rowSpacing: CGFloat?
    /// Insets around the scrolling list of rows.
    public var contentInsets: EdgeInsets?

    public init(
        text: ((TorahInspectorTextContext) -> AnyView)? = nil,
        icon: ((TorahInspectorIcon) -> AnyView?)? = nil,
        toolTabs: ((TorahInspectorToolTabsContext) -> AnyView)? = nil,
        button: ((TorahInspectorButtonContext) -> AnyView)? = nil,
        container: ((TorahInspectorContainerContext) -> AnyView)? = nil,
        searchField: ((TorahInspectorSearchFieldContext) -> AnyView)? = nil,
        date: ((Date) -> String)? = nil,
        rowSpacing: CGFloat? = nil,
        contentInsets: EdgeInsets? = nil
    ) {
        self.text = text
        self.icon = icon
        self.toolTabs = toolTabs
        self.button = button
        self.container = container
        self.searchField = searchField
        self.date = date
        self.rowSpacing = rowSpacing
        self.contentInsets = contentInsets
    }
}

enum TorahInspectorTone {
    case primary
    case secondary
    /// A tappable label. The native look inherits the button's own tint.
    case action
    /// A small accent label on a light fill, natively darkened to stay readable.
    case smallAccent
    /// A label on top of the accent color.
    case onAccent
    /// Quoted words: the host's secondary text, natively a softer primary.
    case quote
}

// MARK: - Theme resolution

extension TorahInspectorTheme {
    /// For the reader's close button. Hierarchical styles are kept for the native
    /// look: in toolbars they do not render the same as the equivalent `Color`.
    var secondaryStyle: AnyShapeStyle {
        secondaryText == .secondary ? AnyShapeStyle(HierarchicalShapeStyle.secondary) : AnyShapeStyle(secondaryText)
    }

    var tertiaryStyle: AnyShapeStyle {
        secondaryText == .secondary ? AnyShapeStyle(HierarchicalShapeStyle.tertiary) : AnyShapeStyle(secondaryText)
    }

    func text(_ value: String, style: TorahInspectorTextStyle, tone: TorahInspectorTone = .primary) -> AnyView {
        if let text = components.text {
            let color = switch tone {
            case .primary: primaryText
            case .secondary, .quote: secondaryText
            case .action, .smallAccent: accent
            case .onAccent: background
            }
            return text(TorahInspectorTextContext(value: value, style: style, color: color))
        }
        let base: AnyView
        if usesSystemText {
            if let font = style.nativeFont {
                base = AnyView(Text(value).font(font))
            } else {
                base = AnyView(Text(value))
            }
        } else {
            base = text(value, role: style.role)
        }
        return colored(base, tone: tone)
    }

    /// For views that always used system fonts between the coarse text roles.
    /// Without a text component they keep that exact font in every theme, since
    /// the theme's own renderer cannot tell those sizes apart. Nil inherits.
    func text(
        _ value: String, style: TorahInspectorTextStyle, tone: TorahInspectorTone = .primary, systemFont: Font?
    ) -> AnyView {
        guard components.text == nil else { return text(value, style: style, tone: tone) }
        let plain = Text(value)
        return colored(AnyView(systemFont.map { plain.font($0) } ?? plain), tone: tone)
    }

    private func colored(_ base: AnyView, tone: TorahInspectorTone) -> AnyView {
        switch tone {
        case .primary:
            // An explicit color here would override the color a native button,
            // Label or ContentUnavailableView gives its own text.
            primaryText == .primary ? base : AnyView(base.foregroundStyle(primaryText))
        case .secondary:
            AnyView(base.foregroundStyle(secondaryText))
        case .action:
            accent == .accentColor ? base : AnyView(base.foregroundStyle(accent))
        case .smallAccent:
            AnyView(base.foregroundStyle(TorahStudyTint(base: accent)))
        case .onAccent:
            AnyView(base.foregroundStyle(background))
        case .quote:
            // Hierarchical natively: over the legacy material it is softer than `Color.primary`.
            primaryText == .primary
                ? AnyView(base.foregroundStyle(.primary.opacity(0.7)))
                : AnyView(base.foregroundStyle(primaryText.opacity(0.7)))
        }
    }

    func icon(_ icon: TorahInspectorIcon) -> AnyView {
        components.icon?(icon) ?? AnyView(Image(systemName: icon.systemName))
    }

    /// The font only sizes the fallback SF Symbol; the title carries its own font.
    @ViewBuilder
    func label(
        _ title: String, icon: TorahInspectorIcon,
        style: TorahInspectorTextStyle, tone: TorahInspectorTone
    ) -> some View {
        let label = Label { text(title, style: style, tone: tone) } icon: { colored(self.icon(icon), tone: tone) }
        if let font = style.nativeFont { label.font(font) } else { label }
    }

    func rowSpacing(_ native: CGFloat) -> CGFloat { components.rowSpacing ?? native }

    func contentInsets(_ native: CGFloat) -> EdgeInsets {
        components.contentInsets ?? EdgeInsets(top: native, leading: native, bottom: native, trailing: native)
    }

    /// Restores the breathing room that a tighter row spacing takes away from
    /// elements that are not rows, such as notices and buttons.
    func looseRowPadding(_ native: CGFloat) -> CGFloat {
        max(0, native - rowSpacing(native)) / 2
    }

    @ViewBuilder
    func container<Content: View>(
        _ kind: TorahInspectorContainerContext.Kind,
        isHighlighted: Bool = false,
        isNested: Bool = false,
        fill: Color? = nil,
        insets: EdgeInsets,
        shape: AnyShape,
        @ViewBuilder content: () -> Content
    ) -> some View {
        if let container = components.container {
            container(TorahInspectorContainerContext(
                kind: kind, isHighlighted: isHighlighted, isNested: isNested, content: AnyView(content())
            ))
        } else {
            content()
                .padding(insets)
                .background(fill ?? (isHighlighted ? accent.opacity(0.08) : elevatedSurface))
                .clipShape(shape)
        }
    }

    func container<Content: View>(
        _ kind: TorahInspectorContainerContext.Kind,
        isHighlighted: Bool = false,
        isNested: Bool = false,
        fill: Color? = nil,
        padding: CGFloat,
        cornerRadius: CGFloat,
        @ViewBuilder content: () -> Content
    ) -> some View {
        container(
            kind, isHighlighted: isHighlighted, isNested: isNested, fill: fill,
            insets: EdgeInsets(top: padding, leading: padding, bottom: padding, trailing: padding),
            shape: AnyShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)),
            content: content
        )
    }

    /// `native` is the button exactly as it looks without a host component.
    @ViewBuilder
    func button<Native: View>(
        _ title: String,
        icon: TorahInspectorIcon? = nil,
        prominence: TorahInspectorButtonContext.Prominence = .secondary,
        action: @escaping @MainActor () -> Void,
        @ViewBuilder native: () -> Native
    ) -> some View {
        if let button = components.button {
            button(TorahInspectorButtonContext(title: title, icon: icon, prominence: prominence, action: action))
        } else {
            native()
        }
    }

    func textButton(
        _ title: String, style: TorahInspectorTextStyle = .action, action: @escaping @MainActor () -> Void
    ) -> some View {
        button(title, action: action) {
            Button(action: action) { text(title, style: style, tone: .action) }
        }
    }
}

// MARK: - Shared views

/// A capsule that opens a page of the inspector. `NavigationLink` cannot be
/// triggered by a host's button, so with one the route is opened through the
/// inspector's own path; outside the inspector's stack the link stays.
struct TorahInspectorRouteButton: View {
    let title: String
    let route: TorahInspectorRoute
    let theme: TorahInspectorTheme
    @Environment(\.torahInspectorDrillDown) private var drillDown
    @Environment(\.torahInspectorPush) private var push

    var body: some View {
        if theme.components.button != nil, let opener = drillDown ?? push {
            theme.button(title, action: { opener.open(route) }) { EmptyView() }
        } else {
            TorahInspectorRouteLink(route: route) {
                theme.text(title, style: .button, tone: .smallAccent, systemFont: nil)
            }
            .buttonStyle(TorahStudyCapsuleStyle(theme: theme))
        }
    }
}

struct TorahInspectorToolTabs: View {
    let theme: TorahInspectorTheme
    let title: String
    let tools: [TorahStudyToolID]
    let actions: TorahInspectorHostActions
    @Binding var selection: TorahStudyToolID
    let accessibilityIdentifier: String
    @Environment(\.locale) private var locale

    var body: some View {
        if let toolTabs = theme.components.toolTabs {
            toolTabs(TorahInspectorToolTabsContext(
                items: tools.map { .init(id: $0, title: actions.title(of: $0, locale: locale)) },
                selection: $selection
            ))
            .accessibilityElement(children: .contain)
            .accessibilityLabel(title)
            .accessibilityIdentifier(accessibilityIdentifier)
        } else {
            Picker(title, selection: $selection) {
                ForEach(tools) { tool in
                    Text(actions.title(of: tool, locale: locale)).tag(tool)
                }
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier(accessibilityIdentifier)
        }
    }
}

struct TorahInspectorDivider: View {
    let theme: TorahInspectorTheme
    let nativeOpacity: Double

    var body: some View {
        if theme.divider == TorahInspectorTheme.nativeDivider {
            Divider().opacity(nativeOpacity)
        } else {
            Divider().hidden().overlay(theme.divider)
        }
    }
}

struct TorahInspectorUnavailableView: View {
    let theme: TorahInspectorTheme
    let message: String
    let retry: @MainActor () -> Void
    @Environment(\.locale) private var locale

    var body: some View {
        ContentUnavailableView {
            Label {
                theme.text(TorahStrings.text("No text available", locale: locale), style: .emptyTitle)
            } icon: {
                theme.components.icon?(.warning) ?? AnyView(Image(systemName: "exclamationmark.triangle"))
            }
        } description: {
            // Without a host color the description keeps its system secondary color.
            theme.text(message, style: .emptyMessage, tone: theme.secondaryText == .secondary ? .primary : .secondary)
        } actions: {
            theme.button(TorahStrings.text("Retry", locale: locale), action: retry) {
                Button(TorahStrings.text("Retry", locale: locale), action: retry)
            }
        }
    }
}

/// Used only when the host supplies icons, because the system disclosure
/// triangle cannot be replaced. Reports the same expanded state to VoiceOver.
struct TorahInspectorDisclosureStyle: DisclosureGroupStyle {
    let theme: TorahInspectorTheme
    let locale: Locale

    func makeBody(configuration: Configuration) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation { configuration.isExpanded.toggle() }
            } label: {
                HStack(spacing: 8) {
                    configuration.label
                    theme.icon(configuration.isExpanded ? .collapse : .expand)
                        .foregroundStyle(theme.tertiaryStyle)
                        .accessibilityHidden(true)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityValue(TorahStrings.text(configuration.isExpanded ? "Expanded" : "Collapsed", locale: locale))
            if configuration.isExpanded { configuration.content }
        }
    }
}

private struct TorahInspectorHidesTitleKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    /// Set on a covered screen in the same stack, whose title would otherwise
    /// be drawn beside the title of the screen in front.
    var torahInspectorHidesTitle: Bool {
        get { self[TorahInspectorHidesTitleKey.self] }
        set { self[TorahInspectorHidesTitleKey.self] = newValue }
    }
}

private struct TorahInspectorNavigationTitle: ViewModifier {
    let title: String
    let theme: TorahInspectorTheme
    @Environment(\.torahInspectorHidesTitle) private var isHidden

    @ViewBuilder
    func body(content: Content) -> some View {
        // The system title stays set in both cases: it names the back button.
        if theme.components.text != nil {
            content
                .navigationTitle(title)
                .torahInlineNavigationTitle()
                .toolbar {
                    if !isHidden {
                        ToolbarItem(placement: .principal) {
                            theme.text(title, style: .navigationTitle)
                                .lineLimit(1)
                                .accessibilityAddTraits(.isHeader)
                        }
                    }
                }
        } else {
            content
                .navigationTitle(title)
                .torahInlineNavigationTitle()
        }
    }
}

extension View {
    func torahNavigationTitle(_ title: String, theme: TorahInspectorTheme) -> some View {
        modifier(TorahInspectorNavigationTitle(title: title, theme: theme))
    }

    /// The native accent is left unset so that a tint set by the host app wins.
    @ViewBuilder
    func torahTint(_ theme: TorahInspectorTheme) -> some View {
        if theme.accent == .accentColor { self } else { tint(theme.accent) }
    }

    @ViewBuilder
    func torahDisclosureStyle(_ theme: TorahInspectorTheme, locale: Locale) -> some View {
        if theme.components.icon == nil {
            self
        } else {
            disclosureGroupStyle(TorahInspectorDisclosureStyle(theme: theme, locale: locale))
        }
    }
}
