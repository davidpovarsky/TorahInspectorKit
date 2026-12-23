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

/// A bar as high as real text of `font`, for a list that is still loading.
struct TorahPlaceholderBar: View {
    let width: CGFloat
    var font: Font = .body
    var color: Color = .primary

    var body: some View {
        Text(verbatim: " ")
            .font(font)
            .hidden()
            .frame(maxWidth: .infinity, alignment: .leading)
            .overlay {
                GeometryReader { proxy in
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(color.opacity(0.12))
                        .frame(width: proxy.size.width * width, height: proxy.size.height * 0.6)
                        .frame(maxHeight: .infinity)
                }
            }
            .accessibilityHidden(true)
    }
}

/// Shows its placeholder only when loading takes longer than 300 ms.
struct TorahDelayedPlaceholder<Content: View>: View {
    @ViewBuilder let content: Content
    @State private var isShown = false

    var body: some View {
        content
            .opacity(isShown ? 1 : 0)
            .task {
                try? await Task.sleep(for: .milliseconds(300))
                guard !Task.isCancelled else { return }
                withAnimation(.easeOut(duration: 0.2)) { isShown = true }
            }
    }
}

/// One light band sweeping over the bars in reading direction, 1.4 s a pass.
private struct TorahShimmer: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.layoutDirection) private var layoutDirection
    @Environment(\.scenePhase) private var scenePhase
    @State private var isVisible = false

    func body(content: Content) -> some View {
        content
            .overlay {
                if !reduceMotion {
                    TimelineView(.animation(paused: !isVisible || scenePhase != .active)) { context in
                        let phase = context.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 1.4) / 1.4
                        GeometryReader { proxy in
                            LinearGradient(colors: [.clear, .white.opacity(colorScheme == .dark ? 0.16 : 0.55), .clear],
                                           startPoint: .leading, endPoint: .trailing)
                                .offset(x: proxy.size.width * (phase * 2 - 1))
                        }
                    }
                    .environment(\.layoutDirection, .leftToRight)
                    .scaleEffect(x: layoutDirection == .rightToLeft ? -1 : 1)
                    .mask { content }
                    .allowsHitTesting(false)
                }
            }
            .onAppear { isVisible = true }
            .onDisappear { isVisible = false }
    }
}

extension View {
    func torahShimmer() -> some View { modifier(TorahShimmer()) }
}
