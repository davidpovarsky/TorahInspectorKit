import SwiftUI

/// Optional host chrome preferences. Defaults preserve every existing consumer.
public struct TorahInspectorPresentationOptions: Equatable, Sendable {
    public var showsStudyToolsTitle: Bool
    public var showsSelectedSegmentTitle: Bool
    public var usesMinimalChrome: Bool
    /// For a panel beside a reader that has a navigation stack of its own. A stack
    /// inside that stack hands its pages to the outer one, which then covers the
    /// reader; such a panel shows its details in its own place instead.
    public var showsDetailsInPlace: Bool

    public init(showsStudyToolsTitle: Bool = true, showsSelectedSegmentTitle: Bool = true, usesMinimalChrome: Bool = false,
                showsDetailsInPlace: Bool = false) {
        self.showsStudyToolsTitle = showsStudyToolsTitle
        self.showsSelectedSegmentTitle = showsSelectedSegmentTitle
        self.usesMinimalChrome = usesMinimalChrome
        self.showsDetailsInPlace = showsDetailsInPlace
    }
}

private struct TorahInspectorPresentationOptionsKey: EnvironmentKey {
    static let defaultValue = TorahInspectorPresentationOptions()
}

extension EnvironmentValues {
    var torahInspectorPresentationOptions: TorahInspectorPresentationOptions {
        get { self[TorahInspectorPresentationOptionsKey.self] }
        set { self[TorahInspectorPresentationOptionsKey.self] = newValue }
    }
}

// Existing legacy entry points retain their header and selected-segment card.
// Configured tool-ID entry points keep the native navigation presentation.
private struct TorahInspectorLegacyDetailLayoutKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    var torahInspectorUsesLegacyDetailLayout: Bool {
        get { self[TorahInspectorLegacyDetailLayoutKey.self] }
        set { self[TorahInspectorLegacyDetailLayoutKey.self] = newValue }
    }
}

/// Opens a route in the panel's own place. Compared by its owner, so that passing
/// it down does not refresh the panel.
struct TorahInspectorDrillDown: Equatable {
    let owner: UUID
    let open: @MainActor (TorahInspectorRoute) -> Void

    static func == (lhs: Self, rhs: Self) -> Bool { lhs.owner == rhs.owner }
}

private struct TorahInspectorDrillDownKey: EnvironmentKey {
    static let defaultValue: TorahInspectorDrillDown? = nil
}

private struct TorahInspectorPushKey: EnvironmentKey {
    static let defaultValue: TorahInspectorDrillDown? = nil
}

/// The way back from a detail shown in the panel's own place.
struct TorahInspectorPanelBack: Equatable {
    let owner: UUID
    let title: String
    let action: @MainActor () -> Void

    static func == (lhs: Self, rhs: Self) -> Bool { lhs.owner == rhs.owner && lhs.title == rhs.title }
}

private struct TorahInspectorPanelBackKey: EnvironmentKey {
    static let defaultValue: TorahInspectorPanelBack? = nil
}

extension EnvironmentValues {
    var torahInspectorDrillDown: TorahInspectorDrillDown? {
        get { self[TorahInspectorDrillDownKey.self] }
        set { self[TorahInspectorDrillDownKey.self] = newValue }
    }
    /// Pushes a route on the inspector's own stack, for buttons a host draws.
    var torahInspectorPush: TorahInspectorDrillDown? {
        get { self[TorahInspectorPushKey.self] }
        set { self[TorahInspectorPushKey.self] = newValue }
    }
    /// Set only inside a detail; the panel's root keeps the bar buttons meanwhile.
    var torahInspectorPanelBack: TorahInspectorPanelBack? {
        get { self[TorahInspectorPanelBackKey.self] }
        set { self[TorahInspectorPanelBackKey.self] = newValue }
    }
}

/// Stands under the study tools, so that they stay where they were.
struct TorahInspectorPanelBackRow: View {
    let theme: TorahInspectorTheme
    @Environment(\.torahInspectorPanelBack) private var back
    @Environment(\.locale) private var locale

    var body: some View {
        if let back {
            Button(action: back.action) {
                HStack(spacing: 6) {
                    Image(systemName: "chevron.backward").font(.body.weight(.semibold))
                        .foregroundStyle(theme.primaryText)
                    theme.text(back.title, style: .heading, systemFont: .headline).lineLimit(1)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 16)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(TorahStrings.text("Back", locale: locale)), \(back.title)")
            .accessibilityIdentifier("torah-inspector-panel-back")
        }
    }
}

/// A link to a page of the inspector, pushed or shown in place as the panel needs.
struct TorahInspectorRouteLink<Label: View>: View {
    let route: TorahInspectorRoute
    @ViewBuilder let label: Label
    @Environment(\.torahInspectorDrillDown) private var drillDown

    var body: some View {
        if let drillDown {
            Button { drillDown.open(route) } label: { label }
        } else {
            NavigationLink(value: route) { label }
        }
    }
}
