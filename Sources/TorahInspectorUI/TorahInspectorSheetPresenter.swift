import SwiftUI
import TorahInspectorCore

public enum TorahInspectorSheetDetent: String, CaseIterable, Identifiable, Sendable {
    case peek
    case medium
    case large

    public var id: Self { self }

    var presentationDetent: PresentationDetent {
        switch self {
        case .peek: .height(155)
        case .medium: .medium
        case .large: .large
        }
    }

    init(presentationDetent: PresentationDetent) {
        if presentationDetent == .height(155) {
            self = .peek
        } else if presentationDetent == .large {
            self = .large
        } else {
            self = .medium
        }
    }
}

public struct TorahInspectorSheetPresenter: ViewModifier {
    @Binding private var selection: TorahInspectorSelection?
    @Binding private var selectedTool: TorahStudyToolID
    @Binding private var selectedDetent: TorahInspectorSheetDetent

    private let repository: TorahInspectorRepository
    private let entryMode: TorahInspectorEntryMode
    private let configuration: TorahInspectorConfiguration
    private let actions: TorahInspectorHostActions

    @Environment(\.layoutDirection) private var layoutDirection

    public init(
        selection: Binding<TorahInspectorSelection?>,
        repository: TorahInspectorRepository,
        entryMode: TorahInspectorEntryMode = .sourceReader,
        selectedTool: Binding<TorahStudyToolID>,
        selectedDetent: Binding<TorahInspectorSheetDetent>,
        configuration: TorahInspectorConfiguration = .legacy,
        actions: TorahInspectorHostActions = TorahInspectorHostActions()
    ) {
        self._selection = selection
        self.repository = repository
        self.entryMode = entryMode
        self._selectedTool = selectedTool
        self._selectedDetent = selectedDetent
        self.configuration = configuration
        self.actions = actions
    }

    public init(
        selection: Binding<TorahInspectorSelection?>,
        repository: TorahInspectorRepository,
        entryMode: TorahInspectorEntryMode = .sourceReader,
        selectedTool: Binding<TorahStudyTool>,
        selectedDetent: Binding<TorahInspectorSheetDetent>,
        actions: TorahInspectorHostActions = TorahInspectorHostActions()
    ) {
        let toolID = Binding<TorahStudyToolID>(
            get: { selectedTool.wrappedValue.toolID },
            set: { value in
                if let legacy = TorahStudyTool(rawValue: value.rawValue) {
                    selectedTool.wrappedValue = legacy
                }
            }
        )
        self.init(
            selection: selection,
            repository: repository,
            entryMode: entryMode,
            selectedTool: toolID,
            selectedDetent: selectedDetent,
            configuration: .legacy,
            actions: actions.legacyToolActions
        )
    }

    public func body(content: Content) -> some View {
        content.sheet(item: $selection, onDismiss: actions.onClose) { presentedSelection in
            TorahInspectorSheetContent(
                selection: presentedSelection,
                repository: repository,
                entryMode: entryMode,
                selectedTool: $selectedTool,
                selectedDetent: $selectedDetent,
                configuration: configuration,
                actions: presentedActions
            )
            .presentationDetents(
                [.height(155), .medium, .large],
                selection: presentationDetent
            )
            .presentationDragIndicator(.visible)
            .presentationBackgroundInteraction(.enabled)
            .modifier(TorahInspectorNativeSheetPlacement(layoutDirection: layoutDirection))
        }
    }

    private var presentationDetent: Binding<PresentationDetent> {
        Binding(
            get: { selectedDetent.presentationDetent },
            set: { selectedDetent = TorahInspectorSheetDetent(presentationDetent: $0) }
        )
    }

    private var presentedActions: TorahInspectorHostActions {
        var presentedActions = actions
        presentedActions.onClose = { selection = nil }
        presentedActions.showsCloseButton = true
        return presentedActions
    }
}

public extension View {
    func torahInspectorSheet(
        selection: Binding<TorahInspectorSelection?>,
        repository: TorahInspectorRepository,
        entryMode: TorahInspectorEntryMode = .sourceReader,
        selectedTool: Binding<TorahStudyTool>,
        selectedDetent: Binding<TorahInspectorSheetDetent>,
        actions: TorahInspectorHostActions = TorahInspectorHostActions()
    ) -> some View {
        let toolID = Binding<TorahStudyToolID>(
            get: { selectedTool.wrappedValue.toolID },
            set: { value in
                if let legacy = TorahStudyTool(rawValue: value.rawValue) {
                    selectedTool.wrappedValue = legacy
                }
            }
        )
        return modifier(TorahInspectorSheetPresenter(
            selection: selection,
            repository: repository,
            entryMode: entryMode,
            selectedTool: toolID,
            selectedDetent: selectedDetent,
            configuration: .legacy,
            actions: actions.legacyToolActions
        ))
    }


    func torahInspectorSheet(
        selection: Binding<TorahInspectorSelection?>,
        repository: TorahInspectorRepository,
        entryMode: TorahInspectorEntryMode = .sourceReader,
        selectedTool: Binding<TorahStudyToolID>,
        selectedDetent: Binding<TorahInspectorSheetDetent>,
        configuration: TorahInspectorConfiguration,
        actions: TorahInspectorHostActions = TorahInspectorHostActions()
    ) -> some View {
        modifier(TorahInspectorSheetPresenter(
            selection: selection,
            repository: repository,
            entryMode: entryMode,
            selectedTool: selectedTool,
            selectedDetent: selectedDetent,
            configuration: configuration,
            actions: actions
        ))
    }
}

private struct TorahInspectorHasActionBarKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    /// The Mac's sheet has search and Close in a bar of its own, so the pages don't add theirs.
    var torahInspectorHasActionBar: Bool {
        get { self[TorahInspectorHasActionBarKey.self] }
        set { self[TorahInspectorHasActionBarKey.self] = newValue }
    }
}

struct TorahInspectorSheetContent: View {
    let selection: TorahInspectorSelection
    let repository: TorahInspectorRepository
    let entryMode: TorahInspectorEntryMode
    @Binding var selectedTool: TorahStudyToolID
    @Binding var selectedDetent: TorahInspectorSheetDetent
    let configuration: TorahInspectorConfiguration
    let actions: TorahInspectorHostActions
    @State private var hasExpanded = false
    @State private var pendingSearchRequest = false
    @State private var searchDetentState = TorahInspectorSearchDetentState()
    @Environment(\.locale) private var locale

    var body: some View {
        #if os(macOS)
        VStack(spacing: 0) {
            inspector
            configuration.theme.divider.frame(height: 1)
            actionBar
        }
        .background(configuration.theme.background)
        #else
        inspector
        #endif
    }

    #if os(macOS)
    /// One bar under every page. The Mac shows a sheet's toolbar at the bottom of the first page alone, so on a pushed
    /// one there was nothing to close the panel or to search with, and a sheet there can't be dragged away.
    private var actionBar: some View {
        HStack(spacing: 8) {
            if actions.search != nil {
                Button { pendingSearchRequest = true } label: {
                    Label { Text(TorahStrings.text("Search Torah sources", locale: locale)) } icon: {
                        configuration.theme.icon(.search)
                    }
                }
                .accessibilityIdentifier("torah-inspector-search-entry")
            }
            Spacer(minLength: 8)
            if let onClose = actions.onClose {
                Button(TorahStrings.text("Close", locale: locale), action: onClose)
                    .keyboardShortcut(.cancelAction)
                    .accessibilityIdentifier("torah-inspector-close")
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    private var pageActions: TorahInspectorHostActions {
        var pageActions = actions
        pageActions.showsCloseButton = false
        return pageActions
    }
    #else
    private var pageActions: TorahInspectorHostActions { actions }
    #endif

    private var inspector: some View {
        ZStack {
            if hasExpanded || selectedDetent != .peek {
                TorahInspectorView(
                    repository: repository,
                    selection: selection,
                    entryMode: entryMode,
                    chrome: .embeddedSheet,
                    selectedTool: $selectedTool,
                    configuration: configuration,
                    actions: pageActions,
                    pendingSearchRequest: $pendingSearchRequest,
                    onSearchPresentationChanged: searchPresentationChanged
                )
                .environment(\.torahInspectorAIVisible, selectedDetent != .peek)
                #if os(macOS)
                .environment(\.torahInspectorHasActionBar, true)
                #endif
                .opacity(selectedDetent == .peek ? 0 : 1)
                .allowsHitTesting(selectedDetent != .peek)
                .accessibilityHidden(selectedDetent == .peek)
            }

            if selectedDetent == .peek {
                TorahInspectorSheetPeekView(
                    selection: selection,
                    selectedTool: $selectedTool,
                    selectedDetent: $selectedDetent,
                    configuration: configuration,
                    actions: actions,
                    onSearch: requestSearchFromPeek
                )
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("torah-inspector-sheet-\(selectedDetent.rawValue)")
        .onChange(of: selectedDetent) { _, detent in
            if detent != .peek { hasExpanded = true }
        }
    }

    private func requestSearchFromPeek() {
        guard actions.search != nil else { return }
        pendingSearchRequest = true
        hasExpanded = true
        searchPresentationChanged(true)
    }

    private func searchPresentationChanged(_ isPresented: Bool) {
        if isPresented {
            selectedDetent = searchDetentState.beginSearch(from: selectedDetent)
        } else if let restoredDetent = searchDetentState.endSearch() {
            selectedDetent = restoredDetent
        }
    }
}

private struct TorahInspectorSheetPeekView: View {
    let selection: TorahInspectorSelection
    @Binding var selectedTool: TorahStudyToolID
    @Binding var selectedDetent: TorahInspectorSheetDetent
    let configuration: TorahInspectorConfiguration
    let actions: TorahInspectorHostActions
    let onSearch: () -> Void
    @Environment(\.locale) private var locale

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .center, spacing: 10) {
                configuration.theme.text(
                    TorahInspectorPresentation.reference(selection: selection, locale: locale),
                    style: .heading
                )
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)

                Button {
                    selectedDetent = .medium
                } label: {
                    configuration.theme.icon(.enlarge)
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(TorahStrings.text("Expand", locale: locale))
                .accessibilityIdentifier("torah-inspector-expand-medium")

                if actions.search != nil {
                    TorahInspectorSearchButton(
                        actions: peekSearchActions,
                        accessibilityIdentifier: "torah-inspector-search-entry-peek",
                        theme: configuration.theme
                    )
                }
                if let onClose = actions.onClose {
                    Button(action: onClose) {
                        configuration.theme.icon(.close)
                            .frame(width: 44, height: 44)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(TorahStrings.text("Close", locale: locale))
                    .accessibilityIdentifier("torah-inspector-peek-close")
                }
            }

            TorahInspectorToolTabs(
                theme: configuration.theme,
                title: TorahStrings.text("Study Tools", locale: locale),
                tools: configuration.availableTools(actions: actions),
                actions: actions,
                selection: $selectedTool,
                accessibilityIdentifier: "torah-inspector-peek-tools"
            )
            .onChange(of: selectedTool) { _, _ in selectedDetent = .medium }
            .simultaneousGesture(TapGesture().onEnded { selectedDetent = .medium })
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .onAppear(perform: ensureValidSelectedTool)
        .onChange(of: configuration.availableTools(actions: actions)) { _, _ in
            ensureValidSelectedTool()
        }
    }

    private func ensureValidSelectedTool() {
        if !configuration.availableTools(actions: actions).contains(selectedTool),
           let first = configuration.availableTools(actions: actions).first {
            selectedTool = first
        }
    }

    private var peekSearchActions: TorahInspectorHostActions {
        var peekSearchActions = actions
        peekSearchActions.onRequestSearch = onSearch
        return peekSearchActions
    }
}

struct TorahInspectorSearchDetentState: Equatable {
    private(set) var previousDetent: TorahInspectorSheetDetent?

    mutating func beginSearch(from currentDetent: TorahInspectorSheetDetent) -> TorahInspectorSheetDetent {
        if previousDetent == nil {
            previousDetent = currentDetent
        }
        return .large
    }

    mutating func endSearch() -> TorahInspectorSheetDetent? {
        defer { previousDetent = nil }
        return previousDetent
    }
}

enum TorahInspectorSheetPeekResolver {
    static func segment(
        in document: TorahTextDocument,
        selection: TorahInspectorSelection
    ) -> TorahTextSegment? {
        if let preferredSegmentRef = selection.preferredSegmentRef {
            return document.segments.first { $0.canonicalRef == preferredSegmentRef }
        }
        return document.segments.first
    }
}

enum TorahInspectorSheetPhysicalEdge: Equatable {
    case leading
    case trailing
}

enum TorahInspectorSheetPlacementResolver {
    static func physicalRightEdge(for layoutDirection: LayoutDirection) -> TorahInspectorSheetPhysicalEdge {
        // iPadOS 27's presentationPlacement edges are physical in the native
        // side-sheet presentation. Simulator evidence in Hebrew RTL confirms
        // that `.leading` is left and `.trailing` is right.
        _ = layoutDirection
        return .trailing
    }
}

private struct TorahInspectorNativeSheetPlacement: ViewModifier {
    let layoutDirection: LayoutDirection

    @ViewBuilder
    func body(content: Content) -> some View {
        #if os(iOS) && compiler(>=6.3)
        if #available(iOS 27.0, *) {
            switch TorahInspectorSheetPlacementResolver.physicalRightEdge(for: layoutDirection) {
            case .leading:
                content.presentationPlacement(.leading)
            case .trailing:
                content.presentationPlacement(.trailing)
            }
        } else {
            content
        }
        #else
        content
        #endif
    }
}
