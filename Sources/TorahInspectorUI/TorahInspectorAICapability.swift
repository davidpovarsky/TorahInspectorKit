import SwiftUI
import TorahInspectorCore

/// The current source displayed by the original Inspector. This value describes
/// source content; it is not a tool grant, document-write authority or a
/// conversation namespace. Hosts retain their own session and consent checks.
@MainActor
public struct TorahInspectorAIContext: Identifiable {
    public let id: UUID
    public let focus: TorahInspectorFocus
    public let repository: TorahInspectorRepository
    private let lifetime: TorahInspectorAIContextLifetime

    init(focus: TorahInspectorFocus, repository: TorahInspectorRepository,
         lifetime: TorahInspectorAIContextLifetime) {
        id = lifetime.id
        self.focus = focus
        self.repository = repository
        self.lifetime = lifetime
    }

    /// Recheck before admission and after every suspension point. The host must
    /// additionally validate its own document revision, permissions and run.
    public func validate() throws {
        try lifetime.validate()
    }

    public var isCurrent: Bool { lifetime.isCurrent }

    func retire() { lifetime.retire() }
}

public enum TorahInspectorAIContextError: Error, Equatable, Sendable {
    case inactive
    case staleSource
}

/// Inject the existing Hanlin SDK surface at the application composition
/// boundary. No Hanlin product, model, engine or storage dependency is imposed
/// on hosts that do not use AI. The factory builds UI only: it must not start a
/// model turn or execute a tool while SwiftUI is evaluating the view.
///
/// Change id when replacing the host session/owner. onContextRetired lets the
/// host cancel its original owned work; the Kit makes no claim that a callback
/// has drained an async operation. Conversation state remains host-owned.
@MainActor
public struct TorahInspectorAICapability {
    public let id: String
    /// What the host calls its assistant, for the tool's tab. Nil is the kit's own "AI".
    public let title: String?
    private let contentFactory: (TorahInspectorAIContext) -> AnyView
    let onContextRetired: (UUID) -> Void

    public init<Content: View>(
        id: String,
        title: String? = nil,
        onContextRetired: @escaping (UUID) -> Void = { _ in },
        @ViewBuilder content: @escaping (TorahInspectorAIContext) -> Content
    ) {
        self.id = id
        self.title = title
        self.onContextRetired = onContextRetired
        contentFactory = { AnyView(content($0)) }
    }

    func content(context: TorahInspectorAIContext) -> AnyView {
        contentFactory(context)
    }
}

@MainActor
final class TorahInspectorAIContextLifetime {
    let id = UUID()
    private var active = true
    private var sourceIsCurrent: (() -> Bool)?
    private var onRetired: ((UUID) -> Void)?

    init(sourceIsCurrent: @escaping () -> Bool,
         onRetired: @escaping (UUID) -> Void = { _ in }) {
        self.sourceIsCurrent = sourceIsCurrent
        self.onRetired = onRetired
    }

    var isCurrent: Bool {
        guard active, sourceIsCurrent?() == true else { return false }
        return active
    }

    func validate() throws {
        guard active else { throw TorahInspectorAIContextError.inactive }
        guard sourceIsCurrent?() == true else { throw TorahInspectorAIContextError.staleSource }
        // The source predicate is supplied by original view state. Rechecking
        // active also rejects a reentrant host retirement during validation.
        guard active else { throw TorahInspectorAIContextError.inactive }
    }

    func retire() {
        guard active else { return }
        active = false
        let callback = onRetired
        sourceIsCurrent = nil
        onRetired = nil
        callback?(id)
    }
}

@MainActor
extension TorahInspectorConfiguration {
    /// AI is opt-in through a live capability. A stale/restored AI selection or
    /// a configuration entry alone cannot make a missing host executable.
    func availableTools(actions: TorahInspectorHostActions) -> [TorahStudyToolID] {
        var tools = availableTools.filter { $0 != .ai }
        if actions.ai != nil { tools.append(.ai) }
        return tools.isEmpty ? [.commentaries] : tools
    }
}

extension TorahInspectorHostActions {
    /// A tool's name as shown: the assistant goes by its host's name for it.
    func title(of tool: TorahStudyToolID, locale: Locale) -> String {
        if tool == .ai, let title = ai?.title { return title }
        return tool.localizedTitle(locale: locale)
    }

    /// The closed legacy enum cannot hold the new optional tool. Preserve that
    /// API's original behavior; AI hosts use the extensible TorahStudyToolID.
    var legacyToolActions: Self {
        var result = self
        result.ai = nil
        return result
    }
}

private struct TorahInspectorAIVisibleKey: EnvironmentKey {
    static let defaultValue = true
}

extension EnvironmentValues {
    var torahInspectorAIVisible: Bool {
        get { self[TorahInspectorAIVisibleKey.self] }
        set { self[TorahInspectorAIVisibleKey.self] = newValue }
    }
}

/// A mount in the existing detail panel, outside its source-results ScrollView.
/// The original Hanlin surface owns its transcript/composer scrolling.
@MainActor
struct TorahInspectorAISurface: View {
    let capability: TorahInspectorAICapability
    let focus: TorahInspectorFocus
    let repository: TorahInspectorRepository
    let theme: TorahInspectorTheme
    @Binding var selectedTool: TorahStudyToolID
    @Environment(\.torahInspectorNavigationScope) private var sourceScope
    @Environment(\.torahInspectorAIVisible) private var isVisible
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.locale) private var locale
    @State private var context: TorahInspectorAIContext?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            sourceHeader
            if let context, context.isCurrent {
                capability.content(context: context)
                    .id(context.id)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .accessibilityIdentifier("torah-inspector-ai-content")
            } else {
                ContentUnavailableView(
                    TorahStrings.text("AI is unavailable", locale: locale),
                    systemImage: "sparkles",
                    description: Text(TorahStrings.text("Source context is unavailable", locale: locale))
                )
            }
        }
        .accessibilityIdentifier("torah-inspector-ai")
        .onAppear(perform: activate)
        .onDisappear(perform: retire)
        .onChange(of: focus) { _, _ in activate() }
        .onChange(of: capability.id) { _, _ in activate() }
        .onChange(of: isVisible) { _, _ in activate() }
        .onChange(of: scenePhase) { _, _ in activate() }
        .onChange(of: selectedTool) { _, _ in activate() }
    }

    private var sourceHeader: some View {
        VStack(alignment: .leading, spacing: 4) {
            theme.text(TorahStrings.text("AI context", locale: locale), role: .caption)
            theme.text(
                TorahInspectorPresentation.reference(
                    canonical: focus.displayRef, hebrew: focus.hebrewDisplayRef, locale: locale
                ),
                role: .heading
            )
            .lineLimit(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(theme.elevatedSurface)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("torah-inspector-ai-context")
    }

    private func activate() {
        retire()
        guard isVisible, scenePhase == .active, selectedTool == .ai,
              let sourceScope, sourceScope.isCurrent(focus) else { return }
        let revision = sourceScope.lifetime.revision
        guard revision.isAvailable else { return }
        let tool = $selectedTool
        let retainedFocus = focus
        let lifetime = TorahInspectorAIContextLifetime(
            sourceIsCurrent: {
                let current = sourceScope.lifetime.revision
                return current.isAvailable
                    && current.identity == revision.identity
                    && current.tool == revision.tool
                    && tool.wrappedValue == .ai
                    && sourceScope.isCurrent(retainedFocus)
            },
            onRetired: capability.onContextRetired
        )
        context = TorahInspectorAIContext(
            focus: retainedFocus, repository: repository, lifetime: lifetime
        )
    }

    private func retire() {
        let previous = context
        context = nil
        previous?.retire()
    }
}
