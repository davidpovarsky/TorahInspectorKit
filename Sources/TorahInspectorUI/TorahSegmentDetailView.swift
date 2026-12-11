import Foundation
import SwiftUI
import TorahInspectorCore

public struct TorahSegmentDetailView: View {
    public let focus: TorahInspectorFocus
    public let repository: TorahInspectorRepository
    public let actions: TorahInspectorHostActions
    public let chrome: TorahInspectorChrome
    public let configuration: TorahInspectorConfiguration
    @Binding private var selectedTool: TorahStudyToolID
    private var legacyInitializer = false

    @State private var linksState = TorahPanelLoadState<TorahLinksSnapshot>.idle
    @State private var topicsState = TorahPanelLoadState<[TorahLinkedTopic]>.idle
    @State private var notesState = TorahPanelLoadState<[TorahInspectorNote]>.idle
    @State private var relatedDocumentsState = TorahPanelLoadState<TorahRelatedDocumentsSnapshot>.idle
    @State private var linksAllowsRetry = true
    @State private var topicsAllowsRetry = true
    @State private var notesAllowsRetry = true
    @State private var loadedFocusID: String?
    @State private var navigationLifetime = TorahInspectorNavigationLifetime()
    @State private var selectorState = TorahToolSelectorStateMachine()
    @State private var expandedSourceIDs: Set<TorahLinkedSource.ID> = []
    @State private var expandedSourceText: [TorahLinkedSource.ID: String] = [:]
    @State private var expandedSourceErrors: [TorahLinkedSource.ID: String] = [:]
    @State private var loadingSourceIDs: Set<TorahLinkedSource.ID> = []
    @State private var expandedSourceLoads = TorahDocumentLoadLifetime()
    @State private var expandedCommentaryGroupIDs: Set<TorahSourceGroup.ID> = []
    @State private var snippetGeneration = UUID()
    @State private var snippetTexts: [TorahLinkedSource.ID: String] = [:]
    @State private var loadingSnippetIDs: Set<TorahLinkedSource.ID> = []
    @State private var unavailableSnippetIDs: Set<TorahLinkedSource.ID> = []
    @State private var snippetErrors: [TorahLinkedSource.ID: String] = [:]
    @Environment(\.locale) private var locale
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

    private var selection: TorahInspectorSelection { focus.selection }
    private var providerID: String { selection.providerID }
    private var links: [TorahLinkedSource] { linksState.value?.sources ?? [] }
    private var groups: TorahRelationshipGroups {
        linksState.value?.groups ?? TorahRelationshipGroups(sources: [])
    }
    private var topics: [TorahLinkedTopic] { topicsState.value ?? [] }
    private var notes: [TorahInspectorNote] { notesState.value ?? [] }
    private var relatedDocuments: TorahRelatedDocumentsSnapshot? { relatedDocumentsState.value }
    private var linksError: String? { linksState.errorMessage }
    private var topicsError: String? { topicsState.errorMessage }
    private var notesError: String? { notesState.errorMessage }
    private var relatedDocumentsError: String? { relatedDocumentsState.errorMessage }
    private var loadingLinks: Bool { linksState.isLoadingWithoutValue }
    private var loadingTopics: Bool { topicsState.isLoadingWithoutValue }
    private var loadingNotes: Bool { notesState.isLoadingWithoutValue }
    private var loadingRelatedDocuments: Bool { relatedDocumentsState.isLoadingWithoutValue }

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
    private func originalNavigationWitness(_ anchor: TorahInspectorNavigationAnchor) -> some View {
        if let navigationHooks, navigationScope != nil {
            navigationHooks.witness(navigationLifetime.id, anchor)
        }
    }

    private func originalGroupExpansion(_ id: String) -> Binding<Bool> {
        Binding(get: { expandedCommentaryGroupIDs.contains(id) }, set: { isExpanded in
            navigationLifetime.expansionWillChange()
            if isExpanded {
                expandedCommentaryGroupIDs.insert(id)
            } else {
                expandedCommentaryGroupIDs.remove(id)
            }
        })
    }

    private func originalContentWillPublish<Value: Sendable>(_ state: TorahPanelLoadState<Value>,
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
                        title: commentaryGroupTitle(group), tool: .commentaries, group: group))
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

    private var sourceToolContent: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 14) {
                switch selectedTool {
                case .commentaries:
                    commentariesContent
                case .links:
                    linksContent
                case .notes:
                    notesContent
                case .relatedDocuments:
                    relatedDocumentsContent
                default:
                    emptyRow(TorahStrings.text("No results", locale: locale))
                }
            }
            .padding(14)
            .background {
                GeometryReader { geometry in
                    Color.clear.preference(
                        key: TorahSelectorFallbackContentPreferenceKey.self,
                        value: TorahSelectorFallbackContentInfo(
                            offset: max(
                                0,
                                -geometry.frame(in: .named(torahSelectorScrollCoordinateSpace)).minY
                            ),
                            contentHeight: geometry.size.height
                        )
                    )
                }
            }
        }
        .coordinateSpace(name: torahSelectorScrollCoordinateSpace)
        .modifier(TorahSelectorScrollObserver(state: $selectorState))
    }

    @ViewBuilder
    private var commentariesContent: some View {
        if loadingLinks {
            loadingRow
        } else if let linksError {
            retryCard(linksError, allowsRetry: linksAllowsRetry) { Task { await loadLinks(force: true) } }
        } else if groups.commentaryGroups.isEmpty && groups.quotingCommentaryGroups.isEmpty {
            emptyRow(TorahStrings.text("No results", locale: locale))
        } else {
            if !groups.commentaryGroups.isEmpty {
                ForEach(groups.commentaryGroups) { group in
                    commentaryGroupCard(group)
                        .accessibilityIdentifier("torah-inspector-commentary-group-\(group.id)")
                }
            }
            if !groups.quotingCommentaryGroups.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text(TorahStrings.text("Quoting Commentaries", locale: locale))
                        .font(.headline)
                        .padding(.top, groups.commentaryGroups.isEmpty ? 0 : 8)
                    ForEach(groups.quotingCommentaryGroups) { group in
                        commentaryGroupCard(group, quoting: true)
                            .accessibilityIdentifier("torah-inspector-quoting-commentary-group-\(group.id)")
                    }
                }
            }
        }
    }

    private func commentaryGroupCard(_ group: TorahSourceGroup, quoting: Bool = false) -> some View {
        DisclosureGroup(
            isExpanded: originalGroupExpansion(group.id)
        ) {
            LazyVStack(alignment: .leading, spacing: 10) {
                if group.works.count > 1 {
                    ForEach(group.works) { work in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(TorahInspectorPresentation.workTitle(work, locale: locale))
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                                .padding(.horizontal, 4)
                            ForEach(work.entries) { source in
                                expandableSourceRow(source, commentary: true, group: group, quoting: quoting)
                            }
                        }
                    }
                } else {
                    ForEach(group.entries) { source in
                        expandableSourceRow(source, commentary: true, group: group, quoting: quoting)
                    }
                }
            }
            .padding(.top, 10)
        } label: {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(commentaryGroupTitle(group))
                    .font(.headline)
                    .lineLimit(2)
                    .background { originalNavigationWitness(
                        .commentaryGroup(id: group.id, quoting: quoting)) }
                Spacer(minLength: 8)
                Text(group.count, format: .number)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color.primary.opacity(0.05), in: Capsule())
            }
        }
        .padding(13)
        .background(Color.torahSecondarySystemBackground)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .accessibilityElement(children: .contain)
        .id(TorahInspectorNavigationAnchor.commentaryGroup(id: group.id, quoting: quoting))
    }

    private func resolvedSnippet(for source: TorahLinkedSource) -> String? {
        if let text = snippetTexts[source.id], !text.isEmpty {
            return text
        }
        if let cached = repository.cachedSnippet(for: source.id), !cached.isEmpty {
            return cached
        }
        return TorahInspectorPresentation.linkedText(source, locale: locale)
    }

    @ViewBuilder
    private func sourceBodyContent(source: TorahLinkedSource, isCommentary: Bool) -> some View {
        let isExpanded = expandedSourceIDs.contains(source.id)
        if isExpanded {
            if loadingSourceIDs.contains(source.id) {
                HStack {
                    Spacer()
                    ProgressView()
                        .padding(.vertical, 8)
                    Spacer()
                }
            } else if let errorMsg = expandedSourceErrors[source.id] {
                VStack(alignment: .leading, spacing: 6) {
                    Text(errorMsg)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Button(TorahStrings.text("Retry", locale: locale)) {
                        scheduleFullSourceLoad(source)
                    }
                    .font(.caption.weight(.semibold))
                }
            } else if let fullText = expandedSourceText[source.id] {
                Text(fullText)
                    .font(isCommentary ? .system(size: 15) : .body)
                    .lineSpacing(isCommentary ? 4 : 3)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .environment(\.layoutDirection, layoutDirection(for: fullText))
            } else if let snippet = resolvedSnippet(for: source) {
                Text(snippet)
                    .font(isCommentary ? .system(size: 15) : .caption)
                    .lineSpacing(isCommentary ? 4 : 2)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        } else if let snippet = resolvedSnippet(for: source) {
            Text(snippet)
                .font(isCommentary ? .system(size: 15) : .caption)
                .lineSpacing(isCommentary ? 4 : 2)
                .lineLimit(isCommentary ? 5 : 2)
                .frame(maxWidth: .infinity, alignment: .leading)
                .foregroundStyle(isCommentary ? .primary : .secondary)
        } else if loadingSnippetIDs.contains(source.id) {
            ProgressView()
                .padding(.vertical, 4)
        } else if let snippetError = snippetErrors[source.id] {
            HStack(spacing: 6) {
                Text(snippetError)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Button(TorahStrings.retry) {
                    Task { await loadSnippet(source) }
                }
                .font(.caption2.weight(.semibold))
            }
        }
    }

    private func commentaryCard(_ source: TorahLinkedSource, anchor: TorahInspectorNavigationAnchor) -> some View {
        let isExpanded = expandedSourceIDs.contains(source.id)
        return VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(displayReference(source))
                    .font(.subheadline.weight(.semibold))
                    .background { originalNavigationWitness(anchor) }
                Spacer(minLength: 4)
                expansionIndicator(source)
            }
            sourceBodyContent(source: source, isCommentary: true)
            HStack {
                Text(TorahInspectorPresentation.categoryTitle(source.semanticCategory, locale: locale))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Spacer()
                if isExpanded, actions.onOpenInNewTab != nil {
                    Button {
                        openInReader(source)
                    } label: {
                        Label(TorahStrings.text("Open in new tab", locale: locale), systemImage: "arrow.up.right.square")
                            .font(.caption2)
                    }
                    .buttonStyle(.borderless)
                    .accessibilityIdentifier("torah-inspector-open-\(source.id)")
                }
            }
        }
        .padding(13)
        .background(isExpanded ? Color.accentColor.opacity(0.08) : Color.torahSecondarySystemBackground)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    @ViewBuilder
    private var linksContent: some View {
        if loadingLinks && links.isEmpty {
            loadingRow
        } else {
            if let linksError {
                retryCard(linksError, allowsRetry: linksAllowsRetry) { Task { await loadLinks(force: true) } }
            }
            ForEach(groups.linkedSources) { source in
                expandableSourceRow(source, commentary: false)
            }
            topicsContent
            if groups.linkedSources.isEmpty,
               topics.isEmpty,
               !loadingTopics,
               linksError == nil,
               topicsError == nil {
                emptyRow(TorahStrings.text("No results", locale: locale))
            }
        }
    }

    private func linkedSourceCard(_ source: TorahLinkedSource) -> some View {
        let isExpanded = expandedSourceIDs.contains(source.id)
        return HStack(alignment: .top, spacing: 11) {
            Image(systemName: TorahInspectorAppearance.referenceSymbol)
                .foregroundStyle(Color.accentColor)
                .frame(width: 22)
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(displayReference(source))
                        .font(.subheadline.weight(.semibold))
                        .background { originalNavigationWitness(.source(id: source.id, groupID: nil, quoting: false)) }
                    Spacer(minLength: 4)
                    expansionIndicator(source)
                }
                Text(TorahInspectorPresentation.categoryTitle(source.semanticCategory, locale: locale))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                sourceBodyContent(source: source, isCommentary: false)
                if isExpanded {
                    NavigationLink(value: TorahInspectorRoute.source(sourceSelection(source))) {
                        Label(TorahStrings.text("View details", locale: locale), systemImage: "chevron.forward")
                            .font(.caption2)
                    }
                    .buttonStyle(.borderless)
                    .accessibilityIdentifier("torah-inspector-view-source-\(source.id)")
                }
                if isExpanded, actions.onOpenInNewTab != nil {
                    Button {
                        openInReader(source)
                    } label: {
                        Label(TorahStrings.text("Open in new tab", locale: locale), systemImage: "arrow.up.right.square")
                            .font(.caption2)
                    }
                    .buttonStyle(.borderless)
                    .padding(.top, 4)
                    .accessibilityIdentifier("torah-inspector-open-\(source.id)")
                }
            }
        }
        .padding(13)
        .background(isExpanded ? Color.accentColor.opacity(0.08) : Color.torahSecondarySystemBackground)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func expansionIndicator(_ source: TorahLinkedSource) -> some View {
        Image(systemName: expandedSourceIDs.contains(source.id) ? "chevron.up" : "chevron.down")
            .font(.caption.weight(.semibold))
            .foregroundStyle(.tertiary)
    }

    private func expandableSourceRow(_ source: TorahLinkedSource, commentary: Bool,
                                     group: TorahSourceGroup? = nil, quoting: Bool = false) -> some View {
        let anchor = TorahInspectorNavigationAnchor.source(id: source.id, groupID: group?.id, quoting: quoting)
        let isExpanded = expandedSourceIDs.contains(source.id)
        return VStack(alignment: .leading, spacing: 0) {
            Group {
                if commentary {
                    commentaryCard(source, anchor: anchor)
                } else {
                    linkedSourceCard(source)
                }
            }
            .contentShape(Rectangle())
            .gesture(
                TapGesture(count: 2)
                    .exclusively(before: TapGesture(count: 1))
                    .onEnded { value in
                        switch value {
                        case .first:
                            if actions.onOpenInNewTab != nil {
                                openInReader(source)
                            } else {
                                toggleExpansion(source)
                            }
                        case .second:
                            toggleExpansion(source)
                        }
                    }
            )
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isButton)
            .accessibilityIdentifier("torah-inspector-source-\(source.id)")
            .accessibilityLabel("\(displayReference(source)), \(TorahInspectorPresentation.categoryTitle(source.semanticCategory, locale: locale))")
            .accessibilityValue(TorahStrings.text(isExpanded ? "Expanded" : "Collapsed", locale: locale))
            .accessibilityAction { toggleExpansion(source) }
            .contextMenu {
                if actions.onOpenInNewTab != nil {
                    Button(TorahStrings.text("Open in new tab", locale: locale), systemImage: "arrow.up.right.square") {
                        openInReader(source)
                    }
                }
                #if canImport(UIKit)
                Button(TorahStrings.text("Copy", locale: locale), systemImage: "doc.on.doc") {
                    let textToCopy = expandedSourceText[source.id] ?? resolvedSnippet(for: source) ?? ""
                    UIPasteboard.general.string = textToCopy
                }
                #endif
            }

            if isExpanded {
                Color.clear
                    .frame(height: 2)
                    .accessibilityElement(children: .contain)
                    .accessibilityIdentifier("torah-inspector-source-expanded-\(source.id)")
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .id(anchor)
        .task(id: source.id) {
            if resolvedSnippet(for: source) == nil,
               !unavailableSnippetIDs.contains(source.id),
               !loadingSnippetIDs.contains(source.id) {
                await loadSnippet(source)
            }
        }
    }

    @MainActor
    private func loadSnippet(_ source: TorahLinkedSource) async {
        await hydrateInitialSnippets([source])
    }

    @MainActor
    private func hydrateInitialSnippets(_ sources: [TorahLinkedSource]) async {
        let generation = snippetGeneration
        let unhydrated = sources.filter {
            resolvedSnippet(for: $0) == nil &&
            !unavailableSnippetIDs.contains($0.id) &&
            !loadingSnippetIDs.contains($0.id)
        }
        guard !unhydrated.isEmpty, !Task.isCancelled else { return }
        let ids = Set(unhydrated.map(\.id))
        loadingSnippetIDs.formUnion(ids)
        for id in ids { snippetErrors.removeValue(forKey: id) }
        defer {
            if snippetGeneration == generation { loadingSnippetIDs.subtract(ids) }
        }
        do {
            let fetched = try await repository.fetchSnippets(for: unhydrated)
            guard !Task.isCancelled, snippetGeneration == generation else { return }
            for source in unhydrated {
                if let text = fetched[source.id], !text.isEmpty {
                    snippetTexts[source.id] = text
                } else if resolvedSnippet(for: source) == nil {
                    unavailableSnippetIDs.insert(source.id)
                }
            }
        } catch is CancellationError {
        } catch {
            guard !Task.isCancelled, snippetGeneration == generation else { return }
            for source in unhydrated where resolvedSnippet(for: source) == nil {
                snippetErrors[source.id] = TorahStrings.text("Retry", locale: locale)
            }
        }
    }

    private func toggleExpansion(_ source: TorahLinkedSource) {
        navigationLifetime.expansionWillChange()
        if expandedSourceIDs.remove(source.id) != nil { return }
        expandedSourceIDs.insert(source.id)
        guard expandedSourceText[source.id] == nil,
              !loadingSourceIDs.contains(source.id) else { return }
        scheduleFullSourceLoad(source)
    }

    private func openInReader(_ source: TorahLinkedSource) {
        navigationLifetime.identityWillChange()
        actions.onOpenInNewTab?(sourceSelection(source))
    }

    private func sourceSelection(_ source: TorahLinkedSource) -> TorahInspectorSelection {
        TorahInspectorSelection(
            providerID: providerID,
            canonicalRef: source.sourceRef,
            preferredSegmentRef: source.sourceRef,
            scope: .segment,
            displayMetadata: TorahReferenceDisplayMetadata(
                english: source.sourceRef,
                hebrew: source.sourceHebrewRef
            )
        )
    }

    @MainActor
    private func scheduleFullSourceLoad(_ source: TorahLinkedSource) {
        guard let request = expandedSourceLoads.request(for: focus.id) else { return }
        Task { await loadFullSource(source, request: request) }
    }

    @MainActor
    private func loadFullSource(_ source: TorahLinkedSource, request: TorahDocumentLoadLifetime.Request) async {
        guard expandedSourceLoads.isCurrent(request), !Task.isCancelled,
              !loadingSourceIDs.contains(source.id) else { return }
        loadingSourceIDs.insert(source.id)
        expandedSourceErrors.removeValue(forKey: source.id)
        defer { if expandedSourceLoads.isCurrent(request) { loadingSourceIDs.remove(source.id) } }
        do {
            let document = try await expandedSourceLoads.load(for: request) {
                try await repository.document(
                    for: source.sourceRef,
                    providerID: providerID
                )
            }
            guard expandedSourceLoads.isCurrent(request), !Task.isCancelled else { return }
            guard let text = TorahInspectorSourceTextResolver.text(
                in: document,
                exactReference: source.sourceRef
            ) else {
                throw TorahError.noText
            }
            expandedSourceText[source.id] = text
        } catch is CancellationError {
        } catch {
            guard expandedSourceLoads.isCurrent(request), !Task.isCancelled else { return }
            expandedSourceErrors[source.id] = TorahStrings.message(for: error, locale: locale)
        }
    }

    @ViewBuilder
    private var topicsContent: some View {
        if loadingTopics {
            loadingRow
        } else if let topicsError {
            retryCard(topicsError, allowsRetry: topicsAllowsRetry) { Task { await loadTopics(force: true) } }
        } else if !topics.isEmpty {
            VStack(alignment: .leading, spacing: 9) {
                Text(TorahStrings.text("Topics", locale: locale))
                    .font(.headline)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 110), spacing: 8)], alignment: .leading, spacing: 8) {
                    ForEach(topics) { topic in
                        Label(TorahInspectorPresentation.topicTitle(topic, locale: locale), systemImage: TorahInspectorAppearance.topicSymbol)
                            .font(.caption)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.torahSecondarySystemBackground)
                            .clipShape(Capsule())
                    }
                }
            }
            .padding(.top, 4)
        }
    }

    @ViewBuilder
    private var notesContent: some View {
        if let onAddNote = actions.onAddNote {
            Button {
                navigationLifetime.identityWillChange()
                onAddNote(selection, notesDidChange)
            } label: {
                Label(TorahStrings.text("Add Note", locale: locale), systemImage: "plus")
                    .font(.body.weight(.medium))
                    .padding(.horizontal, 18)
                    .padding(.vertical, 14)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.capsule)
            .tint(.accentColor)
            .accessibilityIdentifier("torah-inspector-add-note")
        }

        if loadingNotes {
            loadingRow
        } else if let notesError {
            retryCard(notesError, allowsRetry: notesAllowsRetry) { notesDidChange() }
        } else if notes.isEmpty {
            emptyRow(TorahStrings.text("No notes", locale: locale))
        } else {
            VStack(spacing: 0) {
                ForEach(notes) { note in
                    Button {
                        navigationLifetime.identityWillChange()
                        actions.onOpenNote?(note, selection, notesDidChange)
                    } label: {
                        noteRow(note)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("torah-inspector-note-\(note.id)")
                    .id(TorahInspectorNavigationAnchor.note(id: note.id))
                    .background { originalNavigationWitness(.note(id: note.id)) }
                    .accessibilityLabel(note.note)
                    .contextMenu {
                        if actions.canDeleteNote(note) {
                            Button(role: .destructive) {
                                guard actions.canDeleteNote(note) else { return }
                                navigationLifetime.identityWillChange()
                                actions.performNoteDeletion(note, selection: selection, didChange: notesDidChange)
                            } label: {
                                Label(
                                    TorahStrings.text(actions.noteActionUnlinksSource ? "Unlink source" : "Delete", locale: locale),
                                    systemImage: actions.noteActionUnlinksSource ? "link.badge.minus" : "trash"
                                )
                            }
                            .accessibilityIdentifier(actions.noteActionUnlinksSource
                                ? "torah-inspector-note-unlink-\(note.id)"
                                : "torah-inspector-note-delete-\(note.id)")
                        }
                    }
                    if note.id != notes.last?.id {
                        Divider().opacity(0.35)
                    }
                }
            }
            .background(Color.torahSecondarySystemBackground)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
    }

    @ViewBuilder
    private var relatedDocumentsContent: some View {
        if let onAddNote = actions.onAddNote {
            Button { onAddNote(selection, relatedDocumentsDidChange) } label: {
                Label(TorahStrings.text("Add note to source", locale: locale), systemImage: "plus")
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("torah-inspector-related-add-note")
        }
        if loadingRelatedDocuments {
            loadingRow
        } else {
            if let relatedDocumentsError {
                retryCard(relatedDocumentsError) { relatedDocumentsDidChange() }
            }
            if let snapshot = relatedDocuments {
                if relatedDocumentsError != nil {
                    relatedCoverageNotice("Showing previous results; refresh failed")
                }
                if case .loading = relatedDocumentsState {
                    ProgressView().accessibilityLabel(TorahStrings.text("Refreshing related documents", locale: locale))
                }
                if snapshot.coverage == .currentDocumentOnly {
                    relatedCoverageNotice("Space-wide backlinks are unavailable")
                } else if snapshot.coverage == .indexedDocumentsOnly {
                    relatedCoverageNotice("Indexed documents in this Space; results may be incomplete")
                } else if snapshot.coverage == .indexedTargetsOnly {
                    relatedCoverageNotice("Indexed documents and blocks in this Space; results may be incomplete")
                }
                ForEach(relatedLimitationKeys(snapshot.limitations), id: \.self) { key in
                    relatedCoverageNotice(key)
                }
                if snapshot.documents.isEmpty {
                    let partial = snapshot.coverage != .spaceWide || !snapshot.limitations.isEmpty
                    emptyRow(TorahStrings.text(partial ? "No matches in available results" : "No related documents", locale: locale))
                } else {
                    ForEach(snapshot.documents) { document in
                        Button { actions.onOpenRelatedDocument?(document) } label: {
                            HStack(alignment: .top, spacing: 10) {
                                if let emoji = document.iconEmoji, !emoji.isEmpty {
                                    Text(emoji).accessibilityHidden(true)
                                } else {
                                    Image(systemName: document.iconName ?? (document.kind == .note ? "note.text" : "doc.text"))
                                        .accessibilityHidden(true)
                                }
                                VStack(alignment: .leading, spacing: 4) {
                                    configuration.theme.text(document.title, role: .body)
                                        .lineLimit(2)
                                        .accessibilityLabel(Text(verbatim: document.title))
                                    if let snippet = document.snippet, !snippet.isEmpty {
                                        configuration.theme.text(snippet, role: .caption)
                                            .foregroundStyle(configuration.theme.secondaryText).lineLimit(2)
                                    }
                                    if let date = document.updatedAt {
                                        Text(date, style: .date).font(.caption)
                                            .foregroundStyle(configuration.theme.secondaryText)
                                    }
                                }
                                Spacer(minLength: 0)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(13)
                            .background(configuration.theme.elevatedSurface)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("torah-inspector-related-row-\(document.id)")
                        .disabled(actions.onOpenRelatedDocument == nil)
                        .contextMenu {
                            if document.canUnlink, let onUnlink = actions.onUnlinkRelatedDocument {
                                Button(role: .destructive) {
                                    onUnlink(document, selection, relatedDocumentsDidChange)
                                } label: {
                                    Label(TorahStrings.text("Unlink source", locale: locale), systemImage: "link.badge.minus")
                                }
                                .accessibilityIdentifier("torah-inspector-related-unlink-\(document.id)")
                            }
                        }
                    }
                }
            }
        }
    }

    private func relatedCoverageNotice(_ key: String) -> some View {
        Label(TorahStrings.text(key, locale: locale), systemImage: "info.circle")
            .font(.caption).foregroundStyle(configuration.theme.secondaryText)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityIdentifier("torah-inspector-related-documents-unavailable")
    }

    private func relatedLimitationKeys(_ reasons: [TorahRelatedDocumentsLimitation]) -> [String] {
        var keys: [String] = []
        if reasons.contains(.blockAssociationsNotIndexed) { keys.append("Block links are not included") }
        if reasons.contains(.sourceQuotesNotIndexed) { keys.append("Source quotes are not included") }
        if reasons.contains(.indexFreshnessUnverified) { keys.append("Index freshness is unverified") }
        if reasons.contains(.resultLimitReached) { keys.append("Some results were omitted due to the result limit") }
        if reasons.contains(.staleCandidates) { keys.append("Some indexed results could not be verified") }
        return keys
    }

    private func noteRow(_ note: TorahInspectorNote) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(note.selectedText)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(2)
            Text(note.note)
                .font(.system(size: 18))
                .frame(maxWidth: .infinity, alignment: .leading)
            if let tag = note.tag, !tag.isEmpty {
                Text(tag)
                    .font(.caption2)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.primary.opacity(0.045))
                    .clipShape(Capsule())
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 18)
        .contentShape(Rectangle())
    }

    private var loadingRow: some View {
        ProgressView().frame(maxWidth: .infinity).padding(.vertical, 24)
    }

    private func emptyRow(_ title: String) -> some View {
        Text(title)
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 24)
    }

    private func retryCard(_ message: String, allowsRetry: Bool = true, action: @escaping () -> Void) -> some View {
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

    private func isUnavailableCapability(_ error: Error) -> Bool {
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

    private func displayReference(_ source: TorahLinkedSource) -> String {
        TorahInspectorPresentation.reference(canonical: source.sourceRef, hebrew: source.sourceHebrewRef, locale: locale)
    }

    private func commentaryTitle(_ source: TorahLinkedSource) -> String {
        let prefersHebrew = TorahInspectorPresentation.prefersHebrew(locale)
        let preferred = prefersHebrew ? source.hebrewCollectiveTitle : source.collectiveTitle
        let fallback = prefersHebrew ? source.collectiveTitle : source.hebrewCollectiveTitle
        return preferred ?? fallback ?? displayReference(source)
    }

    private func commentaryGroupTitle(_ group: TorahSourceGroup) -> String {
        let prefersHebrew = TorahInspectorPresentation.prefersHebrew(locale)
        let preferred = prefersHebrew ? group.hebrewTitle : group.title
        let fallback = prefersHebrew ? group.title : group.hebrewTitle
        return preferred ?? fallback ?? group.title
    }

    private var segmentLayoutDirection: LayoutDirection {
        layoutDirection(for: focus.text ?? focus.displayRef)
    }

    private func layoutDirection(for text: String) -> LayoutDirection {
        for scalar in text.unicodeScalars {
            switch scalar.value {
            case 0x0590...0x08FF, 0xFB1D...0xFDFF, 0xFE70...0xFEFF:
                return .rightToLeft
            default:
                if CharacterSet.letters.contains(scalar) { return .leftToRight }
            }
        }
        return .leftToRight
    }

    @MainActor
    private func prepareForCurrentFocus() {
        if expandedSourceLoads.request(for: focus.id) == nil {
            expandedSourceLoads.activate(selectionID: focus.id)
        }
        guard loadedFocusID != focus.id else { return }
        navigationLifetime.identityWillChange()
        loadedFocusID = focus.id
        snippetGeneration = UUID()
        loadingSnippetIDs.removeAll()
        unavailableSnippetIDs.removeAll()
        snippetTexts.removeAll()
        snippetErrors.removeAll()
        linksState.reset()
        topicsState.reset()
        notesState.reset()
        linksAllowsRetry = true
        topicsAllowsRetry = true
        notesAllowsRetry = true
        relatedDocumentsState.reset()
        expandedSourceIDs.removeAll()
        expandedSourceText.removeAll()
        expandedSourceErrors.removeAll()
        loadingSourceIDs.removeAll()
        expandedCommentaryGroupIDs.removeAll()
    }

    private func loadSelectedTool() async {
        switch TorahPanelLoadDemand.demand(for: selectedTool) {
        case .links:
            await loadLinks()
        case .linksAndTopics:
            async let loadedLinks: Void = loadLinks()
            async let loadedTopics: Void = loadTopics()
            _ = await (loadedLinks, loadedTopics)
        case .notes:
            await loadNotes()
        case .relatedDocuments:
            await loadRelatedDocuments(force: true)
        case .none:
            break
        }
    }

    @MainActor
    private func loadLinks(force: Bool = false) async {
        if !force, case .loaded = linksState { return }
        navigationLifetime.contentWillChange()
        let request = linksState.begin(focusID: focus.id)
        linksAllowsRetry = true
        do {
            let fetched = try await repository.links(for: selection)
            try Task.checkCancellation()
            let snapshot = TorahLinksSnapshot(
                sources: fetched,
                groups: TorahRelationshipGroups(sources: fetched)
            )
            try Task.checkCancellation()
            guard loadedFocusID == request.focusID,
                  case .loading(let current, _) = linksState,
                  current == request else { return }
            originalContentWillPublish(linksState, request: request)
            linksState.publish(snapshot, for: request)
            await hydrateInitialSnippets(Array(fetched.prefix(15)))
        } catch is CancellationError {
            originalContentWillPublish(linksState, request: request)
            linksState.cancel(request)
        } catch {
            guard !Task.isCancelled, loadedFocusID == request.focusID,
                  case .loading(let current, _) = linksState,
                  current == request else { return }
            originalContentWillPublish(linksState, request: request)
            linksAllowsRetry = !isUnavailableCapability(error)
            let message = TorahStrings.message(for: error, locale: locale)
            if linksAllowsRetry { linksState.fail(message, for: request) }
            else { linksState.discardPreviousValue(message) }
        }
    }

    @MainActor
    private func loadTopics(force: Bool = false) async {
        if !force, case .loaded = topicsState { return }
        navigationLifetime.contentWillChange()
        let request = topicsState.begin(focusID: focus.id)
        topicsAllowsRetry = true
        do {
            let fetched = try await repository.topics(for: selection)
            try Task.checkCancellation()
            originalContentWillPublish(topicsState, request: request)
            topicsState.publish(fetched, for: request)
        } catch is CancellationError {
            originalContentWillPublish(topicsState, request: request)
            topicsState.cancel(request)
        } catch {
            guard !Task.isCancelled, loadedFocusID == request.focusID,
                  case .loading(let current, _) = topicsState,
                  current == request else { return }
            originalContentWillPublish(topicsState, request: request)
            topicsAllowsRetry = !isUnavailableCapability(error)
            let message = TorahStrings.message(for: error, locale: locale)
            if topicsAllowsRetry { topicsState.fail(message, for: request) }
            else { topicsState.discardPreviousValue(message) }
        }
    }

    @MainActor
    private func loadNotes(
        force: Bool = false,
        admittedLifetime: TorahDocumentLoadLifetime.Request? = nil
    ) async {
        guard !Task.isCancelled,
              let lifetime = admittedLifetime ?? expandedSourceLoads.request(for: focus.id),
              expandedSourceLoads.isCurrent(lifetime) else { return }
        if !force, case .loaded = notesState { return }
        navigationLifetime.contentWillChange()
        let request = notesState.begin(focusID: focus.id)
        notesAllowsRetry = true
        do {
            let fetched = try await expandedSourceLoads.load(for: lifetime) {
                try await repository.notes(for: selection)
            }
            try Task.checkCancellation()
            guard expandedSourceLoads.isCurrent(lifetime),
                  loadedFocusID == request.focusID else { return }
            originalContentWillPublish(notesState, request: request)
            notesState.publish(fetched, for: request)
        } catch is CancellationError {
            guard expandedSourceLoads.isCurrent(lifetime),
                  loadedFocusID == request.focusID else { return }
            originalContentWillPublish(notesState, request: request)
            notesState.cancel(request)
        } catch {
            guard !Task.isCancelled, expandedSourceLoads.isCurrent(lifetime),
                  loadedFocusID == request.focusID,
                  case .loading(let current, _) = notesState,
                  current == request else { return }
            originalContentWillPublish(notesState, request: request)
            notesAllowsRetry = !isUnavailableCapability(error)
            let message = notesAllowsRetry
                ? TorahStrings.message(for: error, locale: locale)
                : TorahStrings.text("Notes are unavailable in this app.", locale: locale)
            if notesAllowsRetry { notesState.fail(message, for: request) }
            else { notesState.discardPreviousValue(message) }
        }
    }

    private func notesDidChange() {
        Task { @MainActor in
            // The mutation still invalidates the original repository even if
            // its initiating detail has retired. Its existing notification
            // refreshes the currently mounted focus, rather than this old view.
            repository.invalidateNotes(for: selection)
        }
    }

    @MainActor
    private func loadRelatedDocuments(
        force: Bool = false,
        admittedLifetime: TorahDocumentLoadLifetime.Request? = nil
    ) async {
        guard !Task.isCancelled,
              let lifetime = admittedLifetime ?? expandedSourceLoads.request(for: focus.id),
              expandedSourceLoads.isCurrent(lifetime) else { return }
        if !force, case .loaded = relatedDocumentsState { return }
        navigationLifetime.contentWillChange()
        let request = relatedDocumentsState.begin(focusID: focus.id)
        do {
            let fetched = try await expandedSourceLoads.load(for: lifetime) {
                try await repository.relatedDocuments(for: selection, forceRefresh: force)
            }
            try Task.checkCancellation()
            guard expandedSourceLoads.isCurrent(lifetime),
                  loadedFocusID == request.focusID else { return }
            originalContentWillPublish(relatedDocumentsState, request: request)
            relatedDocumentsState.publish(fetched, for: request)
        } catch is CancellationError {
            guard expandedSourceLoads.isCurrent(lifetime),
                  loadedFocusID == request.focusID else { return }
            originalContentWillPublish(relatedDocumentsState, request: request)
            relatedDocumentsState.cancel(request)
        } catch {
            guard !Task.isCancelled, expandedSourceLoads.isCurrent(lifetime),
                  loadedFocusID == request.focusID else { return }
            originalContentWillPublish(relatedDocumentsState, request: request)
            relatedDocumentsState.fail(
                TorahStrings.text("Could not load related documents", locale: locale),
                for: request,
                underlyingError: error
            )
        }
    }

    private func relatedDocumentsDidChange() {
        // Capture admission before queuing. The mutation still invalidates its
        // original selection even when the initiating detail has retired.
        let lifetime = expandedSourceLoads.request(for: focus.id)
        Task { @MainActor in
            repository.invalidateRelatedDocuments(for: selection)
            guard let lifetime, expandedSourceLoads.isCurrent(lifetime) else { return }
            await loadRelatedDocuments(force: true, admittedLifetime: lifetime)
        }
    }

    private func ensureValidSelectedTool() {
        guard !configuration.availableTools(actions: actions).contains(selectedTool),
              let first = configuration.availableTools(actions: actions).first else { return }
        selectedTool = first
    }
}

private struct TorahSelectorScrollInfo: Equatable {
    let offset: CGFloat
    let contentHeight: CGFloat
    let viewportHeight: CGFloat
}

private let torahSelectorScrollCoordinateSpace = "torah-inspector-tool-scroll"

private struct TorahSelectorFallbackContentInfo: Equatable, Sendable {
    let offset: CGFloat
    let contentHeight: CGFloat

    static let zero = Self(offset: 0, contentHeight: 0)
}

private struct TorahSelectorFallbackContentPreferenceKey: PreferenceKey {
    static let defaultValue = TorahSelectorFallbackContentInfo.zero

    static func reduce(
        value: inout TorahSelectorFallbackContentInfo,
        nextValue: () -> TorahSelectorFallbackContentInfo
    ) {
        value = nextValue()
    }
}

private struct TorahSelectorFallbackViewportPreferenceKey: PreferenceKey {
    static let defaultValue: CGFloat = 0

    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}

private struct TorahSelectorScrollObserver: ViewModifier {
    @Binding var state: TorahToolSelectorStateMachine
    @State private var fallbackContent = TorahSelectorFallbackContentInfo.zero
    @State private var fallbackViewportHeight: CGFloat = 0

    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOS 18.0, macOS 15.0, *) {
            content.onScrollGeometryChange(for: TorahSelectorScrollInfo.self) { geometry in
                TorahSelectorScrollInfo(
                    offset: geometry.contentOffset.y,
                    contentHeight: geometry.contentSize.height,
                    viewportHeight: geometry.containerSize.height
                )
            } action: { _, info in
                _ = state.update(
                    offset: info.offset,
                    contentHeight: info.contentHeight,
                    viewportHeight: info.viewportHeight
                )
            }
        } else {
            content
                .background {
                    GeometryReader { geometry in
                        Color.clear.preference(
                            key: TorahSelectorFallbackViewportPreferenceKey.self,
                            value: geometry.size.height
                        )
                    }
                }
                .onPreferenceChange(TorahSelectorFallbackContentPreferenceKey.self) { info in
                    fallbackContent = info
                    updateFallbackState()
                }
                .onPreferenceChange(TorahSelectorFallbackViewportPreferenceKey.self) { height in
                    fallbackViewportHeight = height
                    updateFallbackState()
                }
        }
    }

    private func updateFallbackState() {
        guard fallbackContent.contentHeight > 0, fallbackViewportHeight > 0 else { return }
        _ = state.update(
            offset: fallbackContent.offset,
            contentHeight: fallbackContent.contentHeight,
            viewportHeight: fallbackViewportHeight
        )
    }
}

enum TorahInspectorSourceTextResolver {
    static func text(in document: TorahTextDocument, exactReference: String) -> String? {
        if let segment = document.segments.first(where: { $0.canonicalRef == exactReference }) {
            return segment.text.isEmpty ? nil : segment.text
        }
        let documentMatches = [document.requestedRef, document.canonicalRef, document.sectionRef]
            .contains(exactReference)
        guard documentMatches else { return nil }
        let text = document.segments.map(\.text).filter { !$0.isEmpty }.joined(separator: "\n")
        return text.isEmpty ? nil : text
    }
}
