import Observation
import SwiftUI
import TorahInspectorCore

@MainActor @Observable
public final class TorahInspectorModel {
    public private(set) var selection: TorahInspectorSelection
    public let repository: TorahInspectorRepository

    public init(repository: TorahInspectorRepository, selection: TorahInspectorSelection) {
        self.selection = selection
        self.repository = repository
    }
}

public struct TorahInspectorView: View {
    private let selection: TorahInspectorSelection
    private let repository: TorahInspectorRepository
    private let actions: TorahInspectorHostActions
    private let entryMode: TorahInspectorEntryMode
    private let chrome: TorahInspectorChrome
    private let configuration: TorahInspectorConfiguration
    private let presentationOptions: TorahInspectorPresentationOptions
    private let usesLegacyDetailLayout: Bool
    private let externalSelectedTool: Binding<TorahStudyTool>?
    private let externalSelectedToolID: Binding<TorahStudyToolID>?
    private let pendingSearchRequest: Binding<Bool>?
    private let onSearchPresentationChanged: (Bool) -> Void
    @State private var localSelectedToolID: TorahStudyToolID = .commentaries
    @State private var readerSession = TorahReaderSessionState()
    @State private var navigationLifetime = TorahInspectorNavigationLifetime()

    public init(
        repository: TorahInspectorRepository,
        selection: TorahInspectorSelection,
        entryMode: TorahInspectorEntryMode = .sourceReader,
        chrome: TorahInspectorChrome = .floatingPanel,
        selectedTool: Binding<TorahStudyTool>? = nil,
        presentationOptions: TorahInspectorPresentationOptions = .init(),
        configuration: TorahInspectorConfiguration = .legacy,
        actions: TorahInspectorHostActions = TorahInspectorHostActions()
    ) {
        self.repository = repository
        self.selection = selection
        self.entryMode = entryMode
        self.chrome = chrome
        self.configuration = configuration
        self.presentationOptions = presentationOptions
        self.externalSelectedTool = selectedTool
        self.usesLegacyDetailLayout = true
        self.externalSelectedToolID = nil
        self.pendingSearchRequest = nil
        self.onSearchPresentationChanged = { _ in }
        self.actions = actions.legacyToolActions
    }

    public init(
        repository: TorahInspectorRepository,
        selection: TorahInspectorSelection,
        entryMode: TorahInspectorEntryMode = .sourceReader,
        chrome: TorahInspectorChrome = .floatingPanel,
        selectedTool: Binding<TorahStudyToolID>,
        configuration: TorahInspectorConfiguration,
        presentationOptions: TorahInspectorPresentationOptions = .init(),
        actions: TorahInspectorHostActions = TorahInspectorHostActions()
    ) {
        self.repository = repository
        self.selection = selection
        self.entryMode = entryMode
        self.chrome = chrome
        self.configuration = configuration
        self.presentationOptions = presentationOptions
        self.externalSelectedTool = nil
        self.usesLegacyDetailLayout = false
        self.externalSelectedToolID = selectedTool
        self.pendingSearchRequest = nil
        self.onSearchPresentationChanged = { _ in }
        self.actions = actions
    }

    init(
        repository: TorahInspectorRepository,
        selection: TorahInspectorSelection,
        entryMode: TorahInspectorEntryMode,
        chrome: TorahInspectorChrome,
        selectedTool: Binding<TorahStudyToolID>,
        configuration: TorahInspectorConfiguration,
        presentationOptions: TorahInspectorPresentationOptions = .init(),
        actions: TorahInspectorHostActions,
        pendingSearchRequest: Binding<Bool>,
        onSearchPresentationChanged: @escaping (Bool) -> Void
    ) {
        self.repository = repository
        self.selection = selection
        self.entryMode = entryMode
        self.chrome = chrome
        self.configuration = configuration
        self.presentationOptions = presentationOptions
        self.externalSelectedTool = nil
        self.usesLegacyDetailLayout = false
        self.externalSelectedToolID = selectedTool
        self.pendingSearchRequest = pendingSearchRequest
        self.onSearchPresentationChanged = onSearchPresentationChanged
        self.actions = actions
    }

    public init(
        repository: TorahInspectorRepository,
        selection: TorahInspectorSelection,
        entryMode: TorahInspectorEntryMode = .sourceReader,
        chrome: TorahInspectorChrome = .floatingPanel,
        selectedTool: Binding<TorahStudyTool>? = nil,
        presentationOptions: TorahInspectorPresentationOptions = .init(),
        configuration: TorahInspectorConfiguration = .legacy,
        onClose: (() -> Void)? = nil,
        onInsertSegment: ((TorahSourceTransfer) -> Void)? = nil,
        onOpenInNewTab: ((TorahInspectorSelection) -> Void)? = nil,
        onAddNote: ((TorahInspectorSelection, @escaping TorahInspectorHostActions.NotesDidChange) -> Void)? = nil,
        onOpenNote: ((TorahInspectorNote, TorahInspectorSelection, @escaping TorahInspectorHostActions.NotesDidChange) -> Void)? = nil,
        onDeleteNote: ((TorahInspectorNote, TorahInspectorSelection, @escaping TorahInspectorHostActions.NotesDidChange) -> Void)? = nil,
        showsCloseButton: Bool? = nil
    ) {
        self.init(
            repository: repository,
            selection: selection,
            entryMode: entryMode,
            chrome: chrome,
            selectedTool: selectedTool,
            presentationOptions: presentationOptions,
            configuration: configuration,
            actions: TorahInspectorHostActions(
                onClose: onClose,
                onInsertSegment: onInsertSegment,
                onOpenInNewTab: onOpenInNewTab,
                onAddNote: onAddNote,
                onOpenNote: onOpenNote,
                onDeleteNote: onDeleteNote,
                showsCloseButton: showsCloseButton
            )
        )
    }

    public var body: some View {
        Group {
            switch entryMode {
            case .sourceReader:
                _InspectorSourceReaderEntry(
                    selection: selection,
                    repository: repository,
                    selectedTool: selectedToolBinding,
                    chrome: chrome,
                    configuration: configuration,
                    readerSession: readerSession,
                    pendingSearchRequest: pendingSearchRequest,
                    onSearchPresentationChanged: onSearchPresentationChanged,
                    actions: actions
                )
            case .relationships, .segmentRelationships:
                _InspectorRelationshipsEntry(
                    selection: selection,
                    repository: repository,
                    selectedTool: selectedToolBinding,
                    chrome: chrome,
                    configuration: configuration,
                    readerSession: readerSession,
                    pendingSearchRequest: pendingSearchRequest,
                    onSearchPresentationChanged: onSearchPresentationChanged,
                    actions: actions
                )
            }
        }
        .background {
            TorahInspectorCloseKeyboardShortcut(onClose: actions.onClose)
        }
        .environment(\.torahInspectorPresentationOptions, presentationOptions)
        .environment(\.torahInspectorUsesLegacyDetailLayout, usesLegacyDetailLayout)
        .environment(\.torahInspectorNavigationLifetime, navigationLifetime)
        .onDisappear { navigationLifetime.identityWillChange() }
    }

    private var selectedToolBinding: Binding<TorahStudyToolID> {
        Binding(
            get: {
                externalSelectedToolID?.wrappedValue
                    ?? externalSelectedTool?.wrappedValue.toolID
                    ?? localSelectedToolID
            },
            set: { newValue in
                navigationLifetime.toolWillChange()
                if let externalSelectedToolID {
                    externalSelectedToolID.wrappedValue = newValue
                } else if let externalSelectedTool,
                          let legacy = TorahStudyTool(rawValue: newValue.rawValue) {
                    externalSelectedTool.wrappedValue = legacy
                } else {
                    localSelectedToolID = newValue
                }
            }
        )
    }
}

// MARK: - Internal entry-point views

/// Shared navigationDestination builder (extracted to avoid duplication).
private struct _InspectorNavigationDestinations: ViewModifier {
    let selection: TorahInspectorSelection
    let repository: TorahInspectorRepository
    @Binding var selectedTool: TorahStudyToolID
    let chrome: TorahInspectorChrome
    let configuration: TorahInspectorConfiguration
    let readerSession: TorahReaderSessionState
    let actions: TorahInspectorHostActions
    @Binding var path: [TorahInspectorRoute]
    @State private var pushID = UUID()

    func body(content: Content) -> some View {
        content
            .environment(\.torahInspectorPush, push)
            .navigationDestination(for: TorahInspectorRoute.self) { route in
                _InspectorDestination(route: route, selection: selection, repository: repository,
                    selectedTool: $selectedTool, chrome: chrome, configuration: configuration,
                    readerSession: readerSession, actions: actions, path: $path)
                    // A destination does not inherit the environment of the page below it.
                    .environment(\.torahInspectorPush, push)
            }
    }

    private var push: TorahInspectorDrillDown {
        TorahInspectorDrillDown(owner: pushID) { path.append($0) }
    }
}

/// One page of the inspector, the same whether it is pushed or shown in place.
private struct _InspectorDestination: View {
    let route: TorahInspectorRoute
    let selection: TorahInspectorSelection
    let repository: TorahInspectorRepository
    @Binding var selectedTool: TorahStudyToolID
    let chrome: TorahInspectorChrome
    let configuration: TorahInspectorConfiguration
    let readerSession: TorahReaderSessionState
    let actions: TorahInspectorHostActions
    @Binding var path: [TorahInspectorRoute]
    @Environment(\.torahInspectorNavigationStack) private var navigationStack

    var body: some View {
            switch route {
            case .search:
                if let search = actions.search {
                  VStack(spacing: 0) {
                    TorahInspectorPanelBackRow(theme: configuration.theme)
                    search.destination(navigation: TorahInspectorSearchNavigation { nextSelection in
                        TorahInspectorSearchRouteCoordinator.navigateToFullSource(
                            nextSelection,
                            path: &path
                        )
                    })
                    .torahNavigationTitle(TorahStrings.text("Search Torah sources"), theme: configuration.theme)
                  }
                }
            case .segment(let segment):
                TorahSegmentDetailView(
                    focus: TorahInspectorFocus(
                        segment: segment,
                        providerID: selection.providerID,
                        sectionRef: selection.canonicalRef,
                        sourceContext: selection.expectedSource ?? selection.sourceContext
                    ),
                    repository: repository,
                    selectedTool: $selectedTool,
                    chrome: chrome,
                    configuration: configuration,
                    actions: destinationActions
                )
                .environment(\.torahInspectorNavigationScope, originalNavigationScope(for: route))
            case .resolvedSegment(let focus):
                TorahSegmentDetailView(focus: focus, repository: repository,
                    selectedTool: $selectedTool, chrome: chrome,
                    configuration: configuration, actions: destinationActions)
                .environment(\.torahInspectorNavigationScope, originalNavigationScope(for: route))
            case .source(let nextSelection):
                _InspectorLinkedSourceEntry(
                    selection: nextSelection,
                    repository: repository,
                    selectedTool: $selectedTool,
                    chrome: chrome,
                    configuration: configuration,
                    actions: destinationActions
                )
                .environment(\.torahInspectorNavigationScope, originalNavigationScope(for: route))
            case .fullSource(let nextSelection):
                VStack(spacing: 0) {
                    TorahInspectorPanelBackRow(theme: configuration.theme)
                    TorahSourceReaderView(
                        selection: nextSelection,
                        repository: repository,
                        actions: destinationActions,
                        session: readerSession,
                        theme: configuration.theme
                    )
                }
                .modifier(_InspectorNavigationDestinations(
                    selection: nextSelection,
                    repository: repository,
                    selectedTool: $selectedTool,
                    chrome: chrome,
                    configuration: configuration,
                    readerSession: readerSession,
                    actions: actions,
                    path: $path
                ))
            }
    }

    private func originalNavigationScope(for route: TorahInspectorRoute) -> TorahInspectorNavigationScope? {
        guard let navigationStack else { return nil }
        return TorahInspectorNavigationScope(lifetime: navigationStack.lifetime) { focus in
            guard navigationStack.isCurrentRoute(route) else { return false }
            switch route {
            case .segment(let segment):
                return focus == TorahInspectorFocus(segment: segment,
                    providerID: selection.providerID, sectionRef: selection.canonicalRef,
                    sourceContext: selection.expectedSource ?? selection.sourceContext)
            case .resolvedSegment(let originalFocus):
                return focus == originalFocus
            case .source:
                // The linked entry additionally binds its actual document-load
                // request and resolved original segment before it exposes a panel.
                return true
            case .search, .fullSource:
                return false
            }
        }
    }

    private var destinationActions: TorahInspectorHostActions {
        var destinationActions = actions
        destinationActions.onRequestSearch = nil
        destinationActions.showsCloseButton = false
        return destinationActions
    }
}

/// A relationship tap is a drill-down inside the inspector. Loading the
/// linked document is still necessary, but presenting its full source reader
/// makes a compact inspector look and behave like a replacement reader.
private struct _InspectorLinkedSourceEntry: View {
    let selection: TorahInspectorSelection
    let repository: TorahInspectorRepository
    @Binding var selectedTool: TorahStudyToolID
    let chrome: TorahInspectorChrome
    let configuration: TorahInspectorConfiguration
    let actions: TorahInspectorHostActions

    @State private var segment: TorahTextSegment?
    @State private var resolvedSource: TorahSourceReference?
    @State private var errorMessage: String?
    @State private var documentLoads = TorahDocumentLoadLifetime()
    @Environment(\.locale) private var locale
    @Environment(\.torahInspectorNavigationScope) private var inheritedNavigationScope

    var body: some View {
        Group {
            if let segment {
                TorahSegmentDetailView(
                    focus: TorahInspectorFocus(
                        segment: segment,
                        providerID: selection.providerID,
                        sectionRef: selection.canonicalRef,
                        sourceContext: resolvedSource ?? selection.expectedSource ?? selection.sourceContext
                    ),
                    repository: repository,
                    selectedTool: $selectedTool,
                    chrome: chrome,
                    configuration: configuration,
                    actions: actions
                )
                .environment(\.torahInspectorNavigationScope, originalDocumentScope)
            } else {
                VStack(spacing: 0) {
                    TorahInspectorPanelBackRow(theme: configuration.theme)
                    if let errorMessage {
                        TorahInspectorUnavailableView(
                            theme: configuration.theme, message: errorMessage, retry: retrySegment
                        )
                    } else {
                        ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                }
            }
        }
        .task(id: selection.id) {
            guard !Task.isCancelled else { return }
            let request = documentLoads.activate(selectionID: selection.id)
            await loadSegment(request)
        }
        .onDisappear { documentLoads.invalidate() }
    }

    private var originalDocumentScope: TorahInspectorNavigationScope? {
        guard let inheritedNavigationScope,
              let request = documentLoads.request(for: selection.id) else { return nil }
        return TorahInspectorNavigationScope(lifetime: inheritedNavigationScope.lifetime) { candidate in
            guard documentLoads.isCurrent(request), let segment,
                  inheritedNavigationScope.isCurrent(candidate) else { return false }
            let expected = TorahInspectorFocus(segment: segment,
                providerID: selection.providerID, sectionRef: selection.canonicalRef,
                sourceContext: resolvedSource ?? selection.expectedSource ?? selection.sourceContext)
            return candidate == expected && documentLoads.isCurrent(request)
        }
    }

    private func retrySegment() {
        guard let request = documentLoads.restart(for: selection.id) else { return }
        Task { await loadSegment(request) }
    }

    private func loadSegment(_ request: TorahDocumentLoadLifetime.Request) async {
        guard documentLoads.isCurrent(request), !Task.isCancelled else { return }
        segment = nil
        resolvedSource = nil
        errorMessage = nil
        do {
            let document = try await documentLoads.load(for: request) {
                try await repository.document(for: selection)
            }
            guard documentLoads.isCurrent(request), !Task.isCancelled else { return }
            guard let resolved = TorahInspectorSegmentResolver.segment(
                in: document,
                preferredReference: selection.preferredSegmentRef ?? selection.canonicalRef
            ) else {
                throw TorahError.noText
            }
            segment = resolved
            resolvedSource = document.resolvedSource
        } catch is CancellationError {
        } catch {
            guard documentLoads.isCurrent(request), !Task.isCancelled else { return }
            errorMessage = TorahStrings.message(for: error, locale: locale)
        }
    }
}

/// Entry at the scrollable source-reader (default behaviour).
private struct _InspectorSourceReaderEntry: View {
    let selection: TorahInspectorSelection
    let repository: TorahInspectorRepository
    @Binding var selectedTool: TorahStudyToolID
    let chrome: TorahInspectorChrome
    let configuration: TorahInspectorConfiguration
    let readerSession: TorahReaderSessionState
    let pendingSearchRequest: Binding<Bool>?
    let onSearchPresentationChanged: (Bool) -> Void
    let actions: TorahInspectorHostActions
    @State private var path: [TorahInspectorRoute] = []
    @Environment(\.torahInspectorNavigationLifetime) private var navigationLifetime
    @Environment(\.torahInspectorHasActionBar) private var hasActionBar

    var body: some View {
        NavigationStack(path: originalNavigationPath) {
            ZStack {
                // Retain the original reader and its viewport/load state while
                // the AI tool uses this same navigation stack.
                TorahSourceReaderView(
                    selection: selection,
                    repository: repository,
                    actions: readerActions,
                    session: readerSession,
                    theme: configuration.theme
                )
                .environment(\.torahInspectorHidesTitle, showsRootAI)
                .opacity(showsRootAI ? 0 : 1)
                .allowsHitTesting(!showsRootAI)
                .accessibilityHidden(showsRootAI)

                if showsRootAI {
                    TorahSegmentDetailView(
                        focus: rootAIFocus,
                        repository: repository,
                        selectedTool: $selectedTool,
                        chrome: chrome,
                        configuration: configuration,
                        actions: rootActions
                    )
                    .environment(\.torahInspectorNavigationScope, originalRootAIScope)
                }
            }
                .modifier(_InspectorNavigationDestinations(
                    selection: selection,
                    repository: repository,
                    selectedTool: $selectedTool,
                    chrome: chrome,
                    configuration: configuration,
                    readerSession: readerSession,
                    actions: actions,
                    path: originalNavigationPath
                ))
        }
        .environment(\.torahInspectorNavigationStack, originalNavigationStack)
        .onAppear(perform: ensureAvailableAITool)
        .onChange(of: actions.ai?.id) { _, _ in ensureAvailableAITool() }
        .onAppear(perform: consumePendingSearchRequest)
        .onChange(of: pendingSearchRequest?.wrappedValue ?? false) { _, requested in
            if requested { consumePendingSearchRequest() }
        }
        .onChange(of: path) { oldPath, newPath in
            searchPathDidChange(from: oldPath, to: newPath)
        }
    }

    private func ensureAvailableAITool() {
        guard selectedTool == .ai, actions.ai == nil else { return }
        selectedTool = configuration.availableTools(actions: actions).first ?? .commentaries
    }

    private var showsRootAI: Bool {
        path.isEmpty && selectedTool == .ai && actions.ai != nil
    }

    private var rootAIFocus: TorahInspectorFocus {
        // A source reference supplies scope without claiming text was fetched.
        // The host's explicit tools fetch and verify an edition before citation.
        TorahInspectorFocus(
            selection: selection,
            displayRef: selection.displayMetadata?.english ?? selection.canonicalRef,
            hebrewDisplayRef: selection.displayMetadata?.hebrew
        )
    }

    private var originalRootAIScope: TorahInspectorNavigationScope? {
        guard let navigationLifetime else { return nil }
        return TorahInspectorNavigationScope(lifetime: navigationLifetime) { candidate in
            showsRootAI && candidate == rootAIFocus
        }
    }

    private var readerActions: TorahInspectorHostActions {
        var result = rootActions
        if showsRootAI {
            result.showsCloseButton = false
            result.onRequestSearch = nil
        }
        return result
    }

    private var originalNavigationPath: Binding<[TorahInspectorRoute]> {
        Binding(get: { path }, set: { value in
            navigationLifetime?.identityWillChange()
            path = value
        })
    }

    private var originalNavigationStack: TorahInspectorNavigationStackSource? {
        guard let navigationLifetime else { return nil }
        return TorahInspectorNavigationStackSource(lifetime: navigationLifetime) { route in
            path.last == route
        }
    }

    private var rootActions: TorahInspectorHostActions {
        var rootActions = actions
        if actions.search != nil, !hasActionBar {
            rootActions.onRequestSearch = requestSearch
        }
        return rootActions
    }

    private func requestSearch() {
        guard actions.search != nil else { return }
        navigationLifetime?.identityWillChange()
        TorahInspectorSearchRouteCoordinator.showSearch(path: &path)
        onSearchPresentationChanged(true)
    }

    private func consumePendingSearchRequest() {
        guard let pendingSearchRequest, pendingSearchRequest.wrappedValue else { return }
        navigationLifetime?.identityWillChange()
        TorahInspectorSearchRouteCoordinator.showSearch(path: &path)
        pendingSearchRequest.wrappedValue = false
    }

    private func searchPathDidChange(
        from oldPath: [TorahInspectorRoute],
        to newPath: [TorahInspectorRoute]
    ) {
        if TorahInspectorSearchRouteCoordinator.didLeaveSearch(from: oldPath, to: newPath) {
            onSearchPresentationChanged(false)
        }
    }
}

/// Entry directly at the segment relationships view.
/// The root of the NavigationStack is the segment detail (relationships),
/// so the user sees relationships immediately without a source reader flash.
/// Tapping a related source pushes within the same stack.
private struct _InspectorRelationshipsEntry: View {
    let selection: TorahInspectorSelection
    let repository: TorahInspectorRepository
    @Binding var selectedTool: TorahStudyToolID
    let chrome: TorahInspectorChrome
    let configuration: TorahInspectorConfiguration
    let readerSession: TorahReaderSessionState
    let pendingSearchRequest: Binding<Bool>?
    let onSearchPresentationChanged: (Bool) -> Void
    let actions: TorahInspectorHostActions
    @State private var path: [TorahInspectorRoute] = []
    /// Details shown in the panel's own place; empty when they are pushed.
    @State private var panelPath: [TorahInspectorRoute] = []
    @State private var panelID = UUID()
    @Environment(\.torahInspectorPresentationOptions) private var presentationOptions
    @Environment(\.torahInspectorNavigationLifetime) private var navigationLifetime
    @Environment(\.torahInspectorHasActionBar) private var hasActionBar
    @State private var focus: TorahInspectorFocus?
    @State private var errorMessage: String?
    @State private var documentLoads = TorahDocumentLoadLifetime()
    @Environment(\.locale) private var locale

    init(
        selection: TorahInspectorSelection,
        repository: TorahInspectorRepository,
        selectedTool: Binding<TorahStudyToolID>,
        chrome: TorahInspectorChrome,
        configuration: TorahInspectorConfiguration,
        readerSession: TorahReaderSessionState,
        pendingSearchRequest: Binding<Bool>?,
        onSearchPresentationChanged: @escaping (Bool) -> Void,
        actions: TorahInspectorHostActions
    ) {
        self.selection = selection
        self.repository = repository
        self._selectedTool = selectedTool
        self.chrome = chrome
        self.configuration = configuration
        self.readerSession = readerSession
        self.pendingSearchRequest = pendingSearchRequest
        self.onSearchPresentationChanged = onSearchPresentationChanged
        self.actions = actions
    }

    var body: some View {
        NavigationStack(path: originalNavigationPath) {
          ZStack {
            Group {
                if let focus {
                    TorahSegmentDetailView(
                        focus: focus,
                        repository: repository,
                        selectedTool: $selectedTool,
                        chrome: chrome,
                        configuration: configuration,
                        actions: rootActions
                    )
                    .environment(\.torahInspectorNavigationScope, originalRootScope)
                } else if let errorMessage {
                    TorahInspectorUnavailableView(
                        theme: configuration.theme, message: errorMessage, retry: retrySegment
                    )
                } else {
                    ProgressView()
                }
            }
            // It stays mounted: it holds the bar buttons and the place in the list.
            .opacity(panelPath.isEmpty ? 1 : 0)
            .allowsHitTesting(panelPath.isEmpty)
            .accessibilityHidden(!panelPath.isEmpty)
            if let route = panelPath.last { panelDetail(route) }
          }
            .environment(\.torahInspectorDrillDown, drillDown)
            .modifier(_InspectorNavigationDestinations(
                selection: selection,
                repository: repository,
                selectedTool: $selectedTool,
                chrome: chrome,
                configuration: configuration,
                readerSession: readerSession,
                actions: actions,
                path: originalNavigationPath
            ))
            .task(id: selection.id) {
                guard !Task.isCancelled else { return }
                let request = documentLoads.activate(selectionID: selection.id)
                await loadSegment(request)
            }
            .onDisappear { documentLoads.invalidate() }
            .toolbar {
                if TorahInspectorNavigationChrome.showsFullSourceButton(
                    pathIsEmpty: path.isEmpty,
                    hasFocus: focus != nil,
                    allowsInlineFullSourceNavigation: configuration.allowsInlineFullSourceNavigation
                ) {
                    #if os(iOS)
                    ToolbarItem(placement: .topBarLeading) {
                        fullSourceButton
                    }
                    #else
                    ToolbarItem(placement: .navigation) {
                        fullSourceButton
                    }
                    #endif
                }
            }
        }
        .environment(\.torahInspectorNavigationStack, originalNavigationStack)
        .onAppear(perform: consumePendingSearchRequest)
        .onChange(of: pendingSearchRequest?.wrappedValue ?? false) { _, requested in
            if requested { consumePendingSearchRequest() }
        }
        .onChange(of: path) { oldPath, newPath in
            searchPathDidChange(from: oldPath, to: newPath)
        }
        .onChange(of: selection.id) { _, _ in panelPath = [] }
    }

    private var drillDown: TorahInspectorDrillDown? {
        guard presentationOptions.showsDetailsInPlace else { return nil }
        return TorahInspectorDrillDown(owner: panelID) { route in
            navigationLifetime?.identityWillChange()
            panelPath.append(route)
        }
    }

    private func panelDetail(_ route: TorahInspectorRoute) -> some View {
        _InspectorDestination(route: route, selection: selection, repository: repository,
            selectedTool: $selectedTool, chrome: chrome, configuration: configuration,
            readerSession: readerSession, actions: actions, path: originalNavigationPath)
            .id(route)
            .environment(\.torahInspectorPanelBack, TorahInspectorPanelBack(owner: panelID, title: panelTitle(of: route)) {
                guard !panelPath.isEmpty else { return }
                navigationLifetime?.identityWillChange()
                panelPath.removeLast()
            })
    }

    private func panelTitle(of route: TorahInspectorRoute) -> String {
        switch route {
        case .source(let selection), .fullSource(let selection):
            TorahInspectorPresentation.reference(selection: selection, locale: locale)
        case .segment(let segment):
            TorahInspectorPresentation.reference(canonical: segment.canonicalRef, hebrew: segment.hebrewRef, locale: locale)
        case .resolvedSegment(let focus):
            TorahInspectorPresentation.reference(canonical: focus.displayRef,
                                                 hebrew: focus.hebrewDisplayRef, locale: locale)
        case .search:
            TorahStrings.text("Search Torah sources", locale: locale)
        }
    }

    private var originalNavigationPath: Binding<[TorahInspectorRoute]> {
        Binding(get: { path }, set: { value in
            navigationLifetime?.identityWillChange()
            path = value
        })
    }

    private var originalNavigationStack: TorahInspectorNavigationStackSource? {
        guard let navigationLifetime else { return nil }
        return TorahInspectorNavigationStackSource(lifetime: navigationLifetime) { route in
            (panelPath.last ?? path.last) == route
        }
    }

    private var originalRootScope: TorahInspectorNavigationScope? {
        guard let navigationLifetime,
              let request = documentLoads.request(for: selection.id) else { return nil }
        return TorahInspectorNavigationScope(lifetime: navigationLifetime) { candidate in
            path.isEmpty && panelPath.isEmpty && documentLoads.isCurrent(request) && focus == candidate
        }
    }

    private var rootActions: TorahInspectorHostActions {
        var rootActions = actions
        if actions.search != nil, !hasActionBar {
            rootActions.onRequestSearch = requestSearch
        }
        return rootActions
    }

    private func requestSearch() {
        guard actions.search != nil else { return }
        navigationLifetime?.identityWillChange()
        TorahInspectorSearchRouteCoordinator.showSearch(path: &path)
        onSearchPresentationChanged(true)
    }

    private func consumePendingSearchRequest() {
        guard let pendingSearchRequest, pendingSearchRequest.wrappedValue else { return }
        navigationLifetime?.identityWillChange()
        TorahInspectorSearchRouteCoordinator.showSearch(path: &path)
        pendingSearchRequest.wrappedValue = false
    }

    private func searchPathDidChange(
        from oldPath: [TorahInspectorRoute],
        to newPath: [TorahInspectorRoute]
    ) {
        if TorahInspectorSearchRouteCoordinator.didLeaveSearch(from: oldPath, to: newPath) {
            onSearchPresentationChanged(false)
        }
    }

    private var fullSourceButton: some View {
        Button {
            navigationLifetime?.identityWillChange()
            path.append(.fullSource(selection))
        } label: {
            configuration.theme.icon(.fullSource)
                .frame(width: 44, height: 44)
        }
        .accessibilityLabel(TorahStrings.text("Open full source", locale: locale))
        .accessibilityIdentifier("torah-inspector-open-full-source")
    }

    private func retrySegment() {
        guard let request = documentLoads.restart(for: selection.id) else { return }
        Task { await loadSegment(request) }
    }

    private func loadSegment(_ request: TorahDocumentLoadLifetime.Request) async {
        guard documentLoads.isCurrent(request), !Task.isCancelled else { return }
        focus = nil
        errorMessage = nil
        do {
            let document = try await documentLoads.load(for: request) {
                try await repository.document(for: selection)
            }
            guard documentLoads.isCurrent(request), !Task.isCancelled else { return }
            switch selection.scope {
            case .segment:
                guard let preferred = selection.preferredSegmentRef,
                      let resolved = TorahInspectorSegmentResolver.segment(
                        in: document,
                        preferredReference: preferred
                      ) else {
                    throw TorahError.noText
                }
                focus = TorahInspectorFocus(
                    segment: resolved,
                    providerID: selection.providerID,
                    sectionRef: selection.canonicalRef,
                    sourceContext: document.resolvedSource ?? selection.expectedSource ?? selection.sourceContext
                )
            case .section:
                let actualSelection = document.resolvedSource.map {
                    TorahInspectorSelection(providerID: $0.providerID, canonicalRef: $0.canonicalRef,
                        preferredSegmentRef: selection.preferredSegmentRef, scope: .section,
                        displayMetadata: selection.displayMetadata, expectedSource: $0)
                } ?? selection
                focus = TorahInspectorFocus(
                    selection: actualSelection,
                    displayRef: document.sectionRef,
                    hebrewDisplayRef: document.hebrewSectionRef,
                    text: document.segments.map(\.text).joined(separator: "\n")
                )
            }
        } catch is CancellationError {
        } catch {
            guard documentLoads.isCurrent(request), !Task.isCancelled else { return }
            errorMessage = TorahStrings.message(for: error, locale: locale)
        }
    }
}

enum TorahInspectorSearchRouteCoordinator {
    static func showSearch(path: inout [TorahInspectorRoute]) {
        guard !path.contains(.search) else { return }
        path.append(.search)
    }

    static func navigateToFullSource(
        _ selection: TorahInspectorSelection,
        path: inout [TorahInspectorRoute]
    ) {
        guard path.last == .search else { return }
        path.append(.fullSource(selection))
    }

    static func didLeaveSearch(
        from oldPath: [TorahInspectorRoute],
        to newPath: [TorahInspectorRoute]
    ) -> Bool {
        oldPath.contains(.search) && !newPath.contains(.search)
    }
}

enum TorahInspectorNavigationChrome {
    static func showsFullSourceButton(
        pathIsEmpty: Bool,
        hasFocus: Bool,
        allowsInlineFullSourceNavigation: Bool
    ) -> Bool {
        pathIsEmpty && hasFocus && allowsInlineFullSourceNavigation
    }
}

enum TorahInspectorSegmentResolver {
    static func segment(
        in document: TorahTextDocument,
        preferredReference: String
    ) -> TorahTextSegment? {
        document.segments.first { $0.canonicalRef == preferredReference }
    }
}
