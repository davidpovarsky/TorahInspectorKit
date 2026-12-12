import Foundation
import SwiftUI
import TorahInspectorCore

public struct TorahSegmentDetailView: View {
    public let focus: TorahInspectorFocus
    public let repository: TorahInspectorRepository
    public let actions: TorahInspectorHostActions
    public let chrome: TorahInspectorChrome
    public let configuration: TorahInspectorConfiguration
    @Binding var selectedTool: TorahStudyToolID
    private var legacyInitializer = false

    @State var linksState = TorahPanelLoadState<TorahLinksSnapshot>.idle
    @State var topicsState = TorahPanelLoadState<[TorahLinkedTopic]>.idle
    @State var notesState = TorahPanelLoadState<[TorahInspectorNote]>.idle
    @State var relatedDocumentsState = TorahPanelLoadState<TorahRelatedDocumentsSnapshot>.idle
    @State var linksAllowsRetry = true
    @State var topicsAllowsRetry = true
    @State var notesAllowsRetry = true
    @State var loadedFocusID: String?
    @State var navigationLifetime = TorahInspectorNavigationLifetime()
    @State var selectorState = TorahToolSelectorStateMachine()
    @State var expandedSourceIDs: Set<TorahLinkedSource.ID> = []
    @State var expandedSourceText: [TorahLinkedSource.ID: String] = [:]
    @State var expandedSourceErrors: [TorahLinkedSource.ID: String] = [:]
    @State var loadingSourceIDs: Set<TorahLinkedSource.ID> = []
    @State var expandedSourceLoads = TorahDocumentLoadLifetime()
    @State var expandedCommentaryGroupIDs: Set<TorahSourceGroup.ID> = []
    @State var snippetGeneration = UUID()
    @State var snippetTexts: [TorahLinkedSource.ID: String] = [:]
    @State var loadingSnippetIDs: Set<TorahLinkedSource.ID> = []
    @State var unavailableSnippetIDs: Set<TorahLinkedSource.ID> = []
    @State var snippetErrors: [TorahLinkedSource.ID: String] = [:]
    @Environment(\.locale) var locale
    @Environment(\.torahInspectorNavigationHooks) private var navigationHooks
    @Environment(\.torahInspectorNavigationScope) private var navigationScope
    @Environment(\.torahInspectorPresentationOptions) private var presentationOptions
    @Environment(\.torahInspectorUsesLegacyDetailLayout) private var inheritedLegacyDetailLayout

    private var usesLegacyDetailLayout: Bool { legacyInitializer || inheritedLegacyDetailLayout }

    public init(
        focus: TorahInspectorFocus,
        repository: TorahInspectorRepository,
        selectedTool: Binding<TorahStudyToolID>,
        chrome: TorahInspectorChrome = .floatingPanel,
        configuration: TorahInspectorConfiguration,
        actions: TorahInspectorHostActions = TorahInspectorHostActions()
    ) {
        self.focus = focus
        self.repository = repository
        self._selectedTool = selectedTool
        self.chrome = chrome
        self.configuration = configuration
        self.actions = actions
    }

    public init(
        focus: TorahInspectorFocus,
        repository: TorahInspectorRepository,
        selectedTool: Binding<TorahStudyTool> = .constant(.commentaries),
        chrome: TorahInspectorChrome = .floatingPanel,
        actions: TorahInspectorHostActions = TorahInspectorHostActions()
    ) {
        let bridged = Binding<TorahStudyToolID>(
            get: { selectedTool.wrappedValue.toolID },
            set: { value in
                if let legacy = TorahStudyTool(rawValue: value.rawValue) {
                    selectedTool.wrappedValue = legacy
                }
            }
        )
        self.init(
            focus: focus,
            repository: repository,
            selectedTool: bridged,
            chrome: chrome,
            configuration: .legacy,
            actions: actions.legacyToolActions
        )
        self.legacyInitializer = true
    }

    public init(
        segment: TorahTextSegment,
        providerID: String,
        repository: TorahInspectorRepository,
        selectedTool: Binding<TorahStudyTool> = .constant(.commentaries),
        chrome: TorahInspectorChrome = .floatingPanel,
        actions: TorahInspectorHostActions = TorahInspectorHostActions()
    ) {
        self.init(
            focus: TorahInspectorFocus(segment: segment, providerID: providerID),
            repository: repository,
            selectedTool: selectedTool,
            chrome: chrome,
            actions: actions
        )
    }

    public init(
        segment: TorahTextSegment,
        providerID: String,
        repository: TorahInspectorRepository,
        selectedTool: Binding<TorahStudyToolID>,
        chrome: TorahInspectorChrome = .floatingPanel,
        configuration: TorahInspectorConfiguration,
        actions: TorahInspectorHostActions = TorahInspectorHostActions()
    ) {
        self.init(
            focus: TorahInspectorFocus(segment: segment, providerID: providerID),
            repository: repository,
            selectedTool: selectedTool,
            chrome: chrome,
            configuration: configuration,
            actions: actions
        )
    }

    var selection: TorahInspectorSelection { focus.selection }
    var providerID: String { selection.providerID }
    var links: [TorahLinkedSource] { linksState.value?.sources ?? [] }
    var groups: TorahRelationshipGroups {
        linksState.value?.groups ?? TorahRelationshipGroups(sources: [])
    }
    var topics: [TorahLinkedTopic] { topicsState.value ?? [] }
    var notes: [TorahInspectorNote] { notesState.value ?? [] }
    var relatedDocuments: TorahRelatedDocumentsSnapshot? { relatedDocumentsState.value }
    var linksError: String? { linksState.errorMessage }
    var topicsError: String? { topicsState.errorMessage }
    var notesError: String? { notesState.errorMessage }
    var relatedDocumentsError: String? { relatedDocumentsState.errorMessage }
    var loadingLinks: Bool { linksState.isLoadingWithoutValue }
    var loadingTopics: Bool { topicsState.isLoadingWithoutValue }
    var loadingNotes: Bool { notesState.isLoadingWithoutValue }
    var loadingRelatedDocuments: Bool { relatedDocumentsState.isLoadingWithoutValue }

    @ViewBuilder
    public var body: some View {
        if presentationOptions.usesMinimalChrome {
            panelContent
        } else if usesLegacyDetailLayout {
            switch chrome {
            case .embeddedSheet:
                panelContent
                    .background(.regularMaterial)
            case .floatingPanel:
                panelContent
                    .background(.regularMaterial)
                    .compositingGroup()
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .strokeBorder(Color.primary.opacity(0.07), lineWidth: 1)
                    }
                    .shadow(color: .black.opacity(0.035), radius: 7, x: 0, y: 2)
                    .padding(8)
            }
        } else {
            switch chrome {
            case .embeddedSheet:
                panelContent
                    .background(configuration.theme.background)
            case .floatingPanel:
                panelContent
                    .background(configuration.theme.background)
                    .compositingGroup()
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .strokeBorder(Color.primary.opacity(0.07), lineWidth: 1)
                    }
                    .shadow(color: .black.opacity(0.035), radius: 7, x: 0, y: 2)
                    .padding(8)
            }
        }
    }

    private var panelContent: some View {
        ScrollViewReader { originalScroll in
            Group {
                if usesLegacyDetailLayout {
                    panelLayout
                } else {
                    panelLayout
                        .navigationTitle(segmentDisplayRef)
                        .torahInlineNavigationTitle()
                        .toolbar { detailToolbar }
                }
            }
            .background {
                if let navigationHooks, let navigationScope {
                    navigationHooks.panel(originalNavigationPanel(
                        scope: navigationScope, scroll: originalScroll))
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("torah-inspector-panel")
        .task(id: TorahPanelLoadTaskID(focusID: focus.id, tool: selectedTool)) {
            guard !Task.isCancelled else { return }
            prepareForCurrentFocus()
            await loadSelectedTool()
        }
        .onAppear { ensureValidSelectedTool() }
        .onDisappear {
            navigationLifetime.identityWillChange()
            expandedSourceLoads.invalidate()
            snippetGeneration = UUID()
            loadingSourceIDs.removeAll()
            loadingSnippetIDs.removeAll()
        }
        .onChange(of: configuration.availableTools(actions: actions)) { _, _ in ensureValidSelectedTool() }
        .onReceive(NotificationCenter.default.publisher(for: .torahInspectorRelatedDocumentsAccessDidChange)) { notification in
            guard let owner = notification.object as? TorahInspectorRepository,
                  owner === repository else { return }
            navigationLifetime.contentWillChange()
            relatedDocumentsState.discardPreviousValue(
                TorahStrings.text("Could not load related documents", locale: locale)
            )
        }
        .onReceive(NotificationCenter.default.publisher(for: .torahInspectorNotesDidChange)) { _ in
            if selectedTool == .notes {
                // Capture admission before the task queues. A callback from a
                // retired detail must not reactivate that detail's Notes load.
                guard let lifetime = expandedSourceLoads.request(for: focus.id) else { return }
                Task { @MainActor in
                    guard expandedSourceLoads.isCurrent(lifetime) else { return }
                    await loadNotes(force: true, admittedLifetime: lifetime)
                }
            } else {
                navigationLifetime.contentWillChange()
                notesState.reset()
            }
        }
    }

    @ViewBuilder
    func originalNavigationWitness(_ anchor: TorahInspectorNavigationAnchor) -> some View {
        if let navigationHooks, navigationScope != nil {
            navigationHooks.witness(navigationLifetime.id, anchor)
        }
    }

    func originalGroupExpansion(_ id: String) -> Binding<Bool> {
        Binding(get: { expandedCommentaryGroupIDs.contains(id) }, set: { isExpanded in
            navigationLifetime.expansionWillChange()
            if isExpanded {
                expandedCommentaryGroupIDs.insert(id)
            } else {
                expandedCommentaryGroupIDs.remove(id)
            }
        })
    }

    func originalContentWillPublish<Value: Sendable>(_ state: TorahPanelLoadState<Value>,
                                                  request: TorahPanelRequest) {
        guard case .loading(let current, _) = state, current == request else { return }
        navigationLifetime.contentWillChange()
    }

    private var originalNavigationState: TorahInspectorNavigationPanelState {
        var ready = Set<TorahStudyToolID>()
        if loadedFocusID == focus.id {
            if case .loaded = linksState {
                ready.insert(.commentaries)
                if case .loaded = topicsState { ready.insert(.links) }
            }
            if case .loaded = notesState { ready.insert(.notes) }
        }
        let finite: [TorahStudyToolID] = [.commentaries, .links, .notes]
        var targets = finite.filter { configuration.availableTools(actions: actions).contains($0) }.map {
            TorahInspectorNavigationTarget(anchor: .tool($0),
                title: $0.localizedTitle(locale: locale), tool: $0)
        }
        if selectedTool == .commentaries, ready.contains(.commentaries) {
            for (items, quoting) in [(groups.commentaryGroups, false), (groups.quotingCommentaryGroups, true)] {
                for group in items {
                    targets.append(TorahInspectorNavigationTarget(
                        anchor: .commentaryGroup(id: group.id, quoting: quoting),
                        title: TorahInspectorPresentation.commentaryGroupTitle(group, locale: locale), tool: .commentaries, group: group))
                    // Follow the original renderer's work/entry branch exactly.
                    let entries = group.works.count > 1 ? group.works.flatMap(\.entries) : group.entries
                    for source in entries {
                        targets.append(TorahInspectorNavigationTarget(
                            anchor: .source(id: source.id, groupID: group.id, quoting: quoting),
                            title: displayReference(source), tool: .commentaries, group: group, source: source))
                    }
                }
            }
        } else if selectedTool == .links, ready.contains(.links) {
            for source in groups.linkedSources {
                targets.append(TorahInspectorNavigationTarget(
                    anchor: .source(id: source.id, groupID: nil, quoting: false),
                    title: displayReference(source), tool: .links, source: source))
            }
        } else if selectedTool == .notes, ready.contains(.notes) {
            for note in notes {
                targets.append(TorahInspectorNavigationTarget(anchor: .note(id: note.id),
                    title: note.note, tool: .notes, note: note))
            }
        }
        return TorahInspectorNavigationPanelState(selectedTool: selectedTool,
            readyTools: ready, targets: targets, expandedGroupIDs: expandedCommentaryGroupIDs,
            expandedSourceIDs: expandedSourceIDs)
    }

    private func originalNavigationPanel(scope: TorahInspectorNavigationScope,
                                         scroll: ScrollViewProxy) -> TorahInspectorOriginalPanel {
        TorahInspectorOriginalPanel(lifetime: navigationLifetime, scope: scope,
            focus: focus, repository: repository, read: { originalNavigationState },
            selectTool: { selectedTool = $0 },
            expandGroup: { originalGroupExpansion($0).wrappedValue = true },
            scroll: { scroll.scrollTo($0, anchor: .top) })
    }

    private var panelLayout: some View {
        VStack(spacing: 0) {
            if usesLegacyDetailLayout {
                panelHeader
                Divider().opacity(0.45)
            } else if selectedTool == .ai || selectorState.visibility == .visible {
                toolSelector
                Divider().opacity(0.45)
            }
            toolContent
        }
    }

    private var panelHeader: some View {
        VStack(spacing: 12) {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    if presentationOptions.showsStudyToolsTitle {
                        Text(TorahStrings.studyTools)
                            .font(.title3.weight(.semibold))
                    }
                    Text(segmentDisplayRef)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 8)
                if actions.showsCloseButton, let onClose = actions.onClose {
                    Button {
                        navigationLifetime.identityWillChange()
                        onClose()
                    } label: {
                        Image(systemName: "xmark")
                            .foregroundStyle(.secondary)
                            .frame(width: 30, height: 30)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(TorahStrings.close)
                    .accessibilityIdentifier("torah-inspector-close")
                }
            }

            selectedSegmentCard

            Picker(TorahStrings.studyTools, selection: $selectedTool) {
                ForEach(configuration.availableTools(actions: actions)) { tool in
                    Text(tool.localizedTitle(locale: locale)).tag(tool)
                }
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("torah-inspector-tools")
            .background { originalNavigationWitness(.tool(selectedTool)) }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
    }

    private var selectedSegmentCard: some View {
        VStack(alignment: .leading, spacing: 7) {
            if presentationOptions.showsSelectedSegmentTitle {
                Text(TorahStrings.selectedSegment)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            if let text = focus.text, !text.isEmpty {
                Text(text)
                    .font(.subheadline)
                    .lineLimit(2)
                    .lineSpacing(3)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            Text(segmentDisplayRef)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .environment(\.layoutDirection, segmentLayoutDirection)
        .padding(12)
        .background(Color.accentColor.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("torah-inspector-selected-segment")
    }

    private var toolSelector: some View {
        Picker(TorahStrings.text("Study Tools", locale: locale), selection: $selectedTool) {
            ForEach(configuration.availableTools(actions: actions)) { tool in
                Text(tool.localizedTitle(locale: locale)).tag(tool)
            }
        }
        .pickerStyle(.segmented)
        .accessibilityIdentifier("torah-inspector-tools")
        .background { originalNavigationWitness(.tool(selectedTool)) }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    @ToolbarContentBuilder
    private var detailToolbar: some ToolbarContent {
        #if os(iOS)
        ToolbarItemGroup(placement: .topBarTrailing) {
            detailToolbarButtons
        }
        #else
        ToolbarItemGroup(placement: .primaryAction) {
            detailToolbarButtons
        }
        #endif
    }

    @ViewBuilder
    private var detailToolbarButtons: some View {
        if selectorState.visibility == .collapsed {
            Button {
                selectorState.revealManually()
            } label: {
                Image(systemName: "slider.horizontal.3")
                    .frame(width: 44, height: 44)
            }
            .accessibilityLabel(TorahStrings.text("Study Tools", locale: locale))
            .accessibilityIdentifier("torah-inspector-show-tools")
        }
        if actions.onRequestSearch != nil {
            TorahInspectorSearchButton(
                actions: actions,
                accessibilityIdentifier: "torah-inspector-search-entry"
            )
        }
        if actions.showsCloseButton, let onClose = actions.onClose {
            Button {
                navigationLifetime.identityWillChange()
                onClose()
            } label: {
                Image(systemName: "xmark")
                    .foregroundStyle(.secondary)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel(TorahStrings.text("Close", locale: locale))
            .accessibilityIdentifier("torah-inspector-close")
        }
    }

    @ViewBuilder
    private var toolContent: some View {
        if selectedTool == .ai, let capability = actions.ai {
            TorahInspectorAISurface(
                capability: capability, focus: focus, repository: repository,
                theme: configuration.theme, selectedTool: $selectedTool
            )
        } else {
            sourceToolContent
        }
    }

    var loadingRow: some View {
        ProgressView().frame(maxWidth: .infinity).padding(.vertical, 24)
    }

    func emptyRow(_ title: String) -> some View {
        Text(title)
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 24)
    }

    func retryCard(_ message: String, allowsRetry: Bool = true, action: @escaping () -> Void) -> some View {
        VStack(spacing: 8) {
            Text(message).font(.caption).foregroundStyle(.secondary)
            if allowsRetry {
                Button(TorahStrings.text("Retry", locale: locale), action: action)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(16)
        .background(Color.torahSecondarySystemBackground)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    func isUnavailableCapability(_ error: Error) -> Bool {
        guard let error = error as? TorahProviderError,
              case .capabilityUnavailable = error else { return false }
        return true
    }

    private var segmentDisplayRef: String {
        TorahInspectorPresentation.reference(
            canonical: focus.displayRef,
            hebrew: focus.hebrewDisplayRef,
            locale: locale
        )
    }

    func displayReference(_ source: TorahLinkedSource) -> String {
        TorahInspectorPresentation.reference(canonical: source.sourceRef, hebrew: source.sourceHebrewRef, locale: locale)
    }

    private var segmentLayoutDirection: LayoutDirection {
        TorahInspectorPresentation.layoutDirection(for: focus.text ?? focus.displayRef)
    }
}
