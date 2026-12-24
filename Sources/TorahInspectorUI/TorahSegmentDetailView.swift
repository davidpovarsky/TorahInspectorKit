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
    /// Books and commentators whose places beyond the first three are shown.
    @State private var unfoldedStudyBooks: Set<String> = []
    @State private var currentStudyGroup: String?
    @State private var studyScrollPosition: AnyHashable?
    @State private var jumpRequest: AnyHashable?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.locale) private var locale
    @Environment(\.torahInspectorNavigationHooks) private var navigationHooks
    @Environment(\.torahInspectorNavigationScope) private var navigationScope
    @Environment(\.torahInspectorPresentationOptions) private var presentationOptions
    @Environment(\.torahInspectorPanelBack) private var panelBack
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
                if usesLegacyDetailLayout || panelBack != nil {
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
                Task { @MainActor in await loadNotes(force: true) }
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
            TorahInspectorPanelBackRow()
            if !usesLegacyDetailLayout, panelBack == nil, selectedTool == .links || selectedTool == .commentaries {
                // Stays when the tool selector hides on scroll.
                if loadingLinks { studyPlaceholderShortcuts } else { studyShortcutRow }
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
                        .foregroundStyle(configuration.theme.secondaryText)
                        .lineLimit(1)
                }
                Spacer(minLength: 8)
                if actions.showsCloseButton, let onClose = actions.onClose {
                    Button {
                        navigationLifetime.identityWillChange()
                        onClose()
                    } label: {
                        Image(systemName: "xmark")
                            .foregroundStyle(configuration.theme.secondaryText)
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
                    .foregroundStyle(configuration.theme.secondaryText)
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
                .foregroundStyle(configuration.theme.secondaryText)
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
            // The panel's own tint: in the plain text colour it stood out beside the
            // host reader's search button as if it belonged to neither.
            .foregroundStyle(configuration.theme.accent)
        }
        if actions.showsCloseButton, let onClose = actions.onClose {
            Button {
                navigationLifetime.identityWillChange()
                onClose()
            } label: {
                Image(systemName: "xmark")
                    .foregroundStyle(configuration.theme.secondaryText)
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
        ScrollViewReader { studyScroll in
        ScrollView {
            LazyVStack(alignment: .leading, spacing: usesStudyCards ? 0 : 14) {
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
            .scrollTargetLayout()
        }
        .scrollPosition(id: $studyScrollPosition, anchor: .top)
        .onChange(of: jumpRequest) { _, target in
            guard let target else { return }
            withAnimation(studyMotion) { studyScroll.scrollTo(target, anchor: .top) }
            jumpRequest = nil
        }
        }
        .coordinateSpace(name: torahSelectorScrollCoordinateSpace)
        .modifier(TorahSelectorScrollObserver(state: $selectorState))
    }

    private var usesStudyCards: Bool {
        !usesLegacyDetailLayout && (selectedTool == .links || selectedTool == .commentaries)
    }

    @ViewBuilder
    private var commentariesContent: some View {
        if usesStudyCards {
            if loadingLinks {
                studyPlaceholder
            } else if linksError != nil {
                studyError(linksAllowsRetry) { Task { await loadLinks(force: true) } }
            } else if groups.commentaryGroups.isEmpty && groups.quotingCommentaryGroups.isEmpty {
                studyEmpty(TorahStrings.text("No commentaries for this passage", locale: locale))
            } else {
                studyCardsContent
            }
        } else if loadingLinks {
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
                                .foregroundStyle(configuration.theme.secondaryText)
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
                    .foregroundStyle(configuration.theme.secondaryText)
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
                        .foregroundStyle(configuration.theme.secondaryText)
                    Button(TorahStrings.text("Retry", locale: locale)) {
                        scheduleFullSourceLoad(source)
                    }
                    .font(.caption.weight(.semibold))
                }
            } else if let fullText = expandedSourceText[source.id] {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(Array(TorahInspectorPresentation.directionRuns(in: fullText).enumerated()), id: \.offset) { _, run in
                        Text(TorahInspectorPresentation.directed(run.text))
                            .font(isCommentary ? .system(size: 15) : .body)
                            .lineSpacing(isCommentary ? 4 : 3)
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .environment(\.layoutDirection, run.direction)
                    }
                }
            } else if let snippet = resolvedSnippet(for: source) {
                Text(TorahInspectorPresentation.directed(snippet))
                    .font(isCommentary ? .system(size: 15) : .caption)
                    .lineSpacing(isCommentary ? 4 : 2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .environment(\.layoutDirection, layoutDirection(for: snippet))
            }
        } else if let snippet = resolvedSnippet(for: source) {
            Text(TorahInspectorPresentation.directed(snippet))
                .font(isCommentary ? .system(size: 15) : .caption)
                .lineSpacing(isCommentary ? 4 : 2)
                .lineLimit(isCommentary ? 5 : 2)
                .frame(maxWidth: .infinity, alignment: .leading)
                .environment(\.layoutDirection, layoutDirection(for: snippet))
                .foregroundStyle(isCommentary ? configuration.theme.primaryText : configuration.theme.secondaryText)
        } else if loadingSnippetIDs.contains(source.id) {
            ProgressView()
                .padding(.vertical, 4)
        } else if let snippetError = snippetErrors[source.id] {
            HStack(spacing: 6) {
                Text(snippetError)
                    .font(.caption2)
                    .foregroundStyle(configuration.theme.secondaryText)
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
            tapArea(source) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(displayReference(source))
                        .font(.subheadline.weight(.semibold))
                        .background { originalNavigationWitness(anchor) }
                    Spacer(minLength: 4)
                    expansionIndicator(source)
                }
                sourceBodyContent(source: source, isCommentary: true)
            }
            HStack {
                Text(TorahInspectorPresentation.categoryTitle(source.semanticCategory, locale: locale))
                    .font(.caption2)
                    .foregroundStyle(configuration.theme.secondaryText)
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

    /// References by category, in the order the provider lists the categories.
    private var linkedCategories: [(title: String, sources: [TorahLinkedSource])] {
        var order: [String] = []
        var sources: [String: [TorahLinkedSource]] = [:]
        for source in groups.linkedSources {
            let title = TorahInspectorPresentation.shelfTitle(source, locale: locale)
            if sources[title] == nil { order.append(title) }
            sources[title, default: []].append(source)
        }
        return order.map { (title: $0, sources: sources[$0] ?? []) }
    }

    @ViewBuilder
    private var linksContent: some View {
        if usesStudyCards {
            if loadingLinks && links.isEmpty {
                studyPlaceholder
            } else if linksError != nil, groups.linkedSources.isEmpty {
                studyError(linksAllowsRetry) { Task { await loadLinks(force: true) } }
            } else {
                studyCardsContent
                topicsContent.padding(.top, 14)
                if groups.linkedSources.isEmpty, topics.isEmpty, !loadingTopics, topicsError == nil {
                    studyEmpty(TorahStrings.text("No links for this passage", locale: locale))
                }
            }
        } else if loadingLinks && links.isEmpty {
            loadingRow
        } else {
            if let linksError {
                retryCard(linksError, allowsRetry: linksAllowsRetry) { Task { await loadLinks(force: true) } }
            }
            ForEach(linkedCategories, id: \.title) { category in
                HStack(spacing: 8) {
                    Text(category.title).font(.headline)
                    Text(category.sources.count, format: .number)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(configuration.theme.secondaryText)
                }
                .padding(.top, 8)
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isHeader)
                ForEach(category.sources) { source in
                    expandableSourceRow(source, commentary: false)
                }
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
                tapArea(source) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(displayReference(source))
                            .font(.subheadline.weight(.semibold))
                            .background { originalNavigationWitness(.source(id: source.id, groupID: nil, quoting: false)) }
                        Spacer(minLength: 4)
                        expansionIndicator(source)
                    }
                    // The name of the heading this card stands under.
                    Text(TorahInspectorPresentation.shelfTitle(source, locale: locale))
                        .font(.caption)
                        .foregroundStyle(configuration.theme.secondaryText)
                    sourceBodyContent(source: source, isCommentary: false)
                }
                if isExpanded {
                    TorahInspectorRouteLink(route: .source(sourceSelection(source))) {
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

    /// The part of a card that opens and closes it. The card's own buttons stay
    /// outside: a tap gesture around them would take their taps, and combining
    /// the card for VoiceOver would hide them.
    private func tapArea<Content: View>(_ source: TorahLinkedSource,
                                        @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8, content: content)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
            .gesture(
                TapGesture(count: 2)
                    .exclusively(before: TapGesture(count: 1))
                    .onEnded { value in
                        if case .first = value, actions.onOpenInNewTab != nil {
                            openInReader(source)
                        } else {
                            toggleExpansion(source)
                        }
                    }
            )
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isButton)
            .accessibilityIdentifier("torah-inspector-source-\(source.id)")
            .accessibilityLabel("\(displayReference(source)), \(TorahInspectorPresentation.shelfTitle(source, locale: locale))")
            .accessibilityValue(TorahStrings.text(expandedSourceIDs.contains(source.id) ? "Expanded" : "Collapsed", locale: locale))
            .accessibilityAction { toggleExpansion(source) }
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
            withAnimation(studyMotion) { expandedSourceText[source.id] = text }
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
                            .background(configuration.theme.elevatedSurface)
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
                    .frame(maxWidth: .infinity)
            }
            // A capsule like the panel's other buttons: the system's bordered
            // button tints its fill with the accent, which on mid-grey paper
            // left its label under 4.5:1 whatever the accent was.
            .buttonStyle(TorahStudyCapsuleStyle(tint: configuration.theme.accent))
            .accessibilityIdentifier("torah-inspector-add-note")
        }

        if loadingNotes {
            loadingRow
        } else if let notesError {
            retryCard(notesError, allowsRetry: notesAllowsRetry) { Task { await refreshNotes() } }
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
                        if let onDeleteNote = actions.onDeleteNote {
                            Button(role: .destructive) {
                                navigationLifetime.identityWillChange()
                                onDeleteNote(note, selection, notesDidChange)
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
                        Divider().padding(.horizontal, 14)
                    }
                }
            }
            // A shade of the text colour sits on every paper: white, sepia, grey and black.
            .background(Color.primary.opacity(0.05))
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
                retryCard(relatedDocumentsError) { Task { await loadRelatedDocuments(force: true) } }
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
        // Each line starts on its own reading side, as in the app's notes list: an
        // English note in a Hebrew panel starts on the left.
        let quote = note.selectedText.trimmingCharacters(in: .whitespacesAndNewlines)
        return VStack(alignment: .leading, spacing: 6) {
            // No empty line when a note has no marked words.
            if !quote.isEmpty {
                Text(quote)
                    .font(.footnote)
                    .foregroundStyle(.primary.opacity(0.7))
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .environment(\.layoutDirection, layoutDirection(for: quote))
            }
            Text(note.note)
                .font(.body)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                .environment(\.layoutDirection, layoutDirection(for: note.note))
            if let tag = note.tag, !tag.isEmpty {
                Text(tag)
                    .font(.caption2)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.primary.opacity(0.045))
                    .clipShape(Capsule())
            }
        }
        .padding(14)
        .contentShape(Rectangle())
    }

    private var loadingRow: some View {
        ProgressView().frame(maxWidth: .infinity).padding(.vertical, 24)
    }

    private func emptyRow(_ title: String) -> some View {
        Text(title)
            .font(.subheadline)
            .foregroundStyle(configuration.theme.secondaryText)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 24)
    }

    private func retryCard(_ message: String, allowsRetry: Bool = true, action: @escaping () -> Void) -> some View {
        VStack(spacing: 8) {
            Text(message).font(.caption).foregroundStyle(configuration.theme.secondaryText)
            if allowsRetry {
                Button(TorahStrings.text("Retry", locale: locale), action: action)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(16)
        .background(Color.torahSecondarySystemBackground)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    // MARK: - Study cards: shelves, commentators and the shortcut row

    /// One line of the links or commentaries list. Each is its own child of the
    /// lazy stack, so a long list stays lazy; together they draw one surface per
    /// shelf, or one for all commentators.
    private struct StudyItem: Identifiable {
        enum Kind {
            case heading(title: String, count: Int)
            case book(title: String)
            case link(TorahLinkedSource, place: String?)
            case commentator(TorahSourceGroup, quoting: Bool)
            case quotingHeading
        }

        let id: AnyHashable
        let group: String
        let kind: Kind
        var isFirst = false
        var isLast = false
    }

    private struct StudyShortcut: Identifiable {
        let id: String
        let title: String
        let count: Int
        let target: AnyHashable
    }

    private var studyMotion: Animation? { reduceMotion ? nil : .snappy(duration: 0.30, extraBounce: 0) }

    /// Shelves in provider order, each with its books in provider order.
    private var linkItems: [StudyItem] {
        var items: [StudyItem] = []
        for category in linkedCategories {
            let shelf = "shelf-\(category.title)"
            items.append(StudyItem(id: shelf, group: shelf, kind: .heading(title: category.title, count: category.sources.count)))
            var order: [String] = []
            var books: [String: [TorahLinkedSource]] = [:]
            for source in category.sources {
                if books[source.canonicalBookID] == nil { order.append(source.canonicalBookID) }
                books[source.canonicalBookID, default: []].append(source)
            }
            var surface: [StudyItem] = []
            for key in order {
                let sources = books[key] ?? []
                if sources.count == 1, let source = sources.first {
                    surface.append(StudyItem(id: TorahInspectorNavigationAnchor.source(id: source.id, groupID: nil, quoting: false),
                                             group: shelf, kind: .link(source, place: nil)))
                    continue
                }
                let title = commentaryTitle(sources[0])
                surface.append(StudyItem(id: "book-\(shelf)-\(key)", group: shelf, kind: .book(title: title)))
                let shown = sources.count > 4 && !unfoldedStudyBooks.contains(key) ? Array(sources.prefix(3)) : sources
                for source in shown {
                    surface.append(StudyItem(id: TorahInspectorNavigationAnchor.source(id: source.id, groupID: nil, quoting: false),
                                             group: shelf, kind: .link(source, place: place(of: source, in: title))))
                }
                if shown.count < sources.count {
                    surface.append(StudyItem(id: "more-\(key)", group: shelf,
                                             kind: .book(title: "\u{0}more:\(key):\(sources.count - shown.count)")))
                }
            }
            if !surface.isEmpty { surface[0].isFirst = true; surface[surface.count - 1].isLast = true }
            items += surface
        }
        return items
    }

    private var commentaryItems: [StudyItem] {
        var items: [StudyItem] = []
        for (groups, quoting) in [(groups.commentaryGroups, false), (groups.quotingCommentaryGroups, true)] where !groups.isEmpty {
            if quoting {
                items.append(StudyItem(id: "quoting-heading", group: "quoting-heading", kind: .quotingHeading))
            }
            var surface = groups.map { group in
                StudyItem(id: TorahInspectorNavigationAnchor.commentaryGroup(id: group.id, quoting: quoting),
                          group: "\(quoting ? "q" : "c")-\(group.id)", kind: .commentator(group, quoting: quoting))
            }
            surface[0].isFirst = true; surface[surface.count - 1].isLast = true
            items += surface
        }
        return items
    }

    private var studyShortcuts: [StudyShortcut] {
        switch selectedTool {
        case .links:
            linkedCategories.map { StudyShortcut(id: "shelf-\($0.title)", title: $0.title, count: $0.sources.count,
                                                target: AnyHashable("shelf-\($0.title)")) }
        case .commentaries:
            groups.commentaryGroups.map {
                StudyShortcut(id: "c-\($0.id)", title: commentaryGroupTitle($0), count: $0.count,
                              target: TorahInspectorNavigationAnchor.commentaryGroup(id: $0.id, quoting: false))
            } + (groups.quotingCommentaryGroups.isEmpty ? [] : [StudyShortcut(
                id: "quoting-heading", title: TorahStrings.text("Quoting", locale: locale),
                count: groups.quotingCommentaryGroups.reduce(0) { $0 + $1.count }, target: AnyHashable("quoting-heading"))])
        default:
            []
        }
    }

    private func place(of source: TorahLinkedSource, in book: String) -> String {
        let reference = displayReference(source)
        guard reference.hasPrefix(book) else { return reference }
        let rest = reference.dropFirst(book.count).trimmingCharacters(in: .whitespaces.union(CharacterSet(charactersIn: ",")))
        return rest.isEmpty ? reference : rest
    }

    /// Jumps, never filters. The current one follows scrolling.
    @ViewBuilder
    private var studyShortcutRow: some View {
        let shortcuts = studyShortcuts
        if shortcuts.count >= 2, !loadingLinks, linksError == nil {
            ScrollViewReader { chips in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(shortcuts) { shortcut in
                            let isCurrent = shortcut.id == (currentStudyGroup ?? shortcuts.first?.id)
                            Button { jump(to: shortcut) } label: {
                                Text("\(shortcut.title) \(shortcut.count, format: .number)")
                                    .font(isCurrent ? .subheadline.weight(.semibold) : .subheadline)
                                    .lineLimit(1)
                                    .foregroundStyle(isCurrent ? configuration.theme.background : configuration.theme.primaryText)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(isCurrent ? AnyShapeStyle(TorahStudyTint(base: configuration.theme.accent))
                                                : AnyShapeStyle(Color.primary.opacity(0.05)), in: .capsule)
                                    .frame(minHeight: 44)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .id(shortcut.id)
                            .accessibilityLabel("\(shortcut.title), \(shortcut.count)")
                            .accessibilityAddTraits(isCurrent ? .isSelected : [])
                            .accessibilityIdentifier("torah-inspector-jump-\(shortcut.id)")
                        }
                    }
                    .padding(.horizontal, 14)
                }
                .onChange(of: currentStudyGroup) { _, current in
                    guard let current else { return }
                    withAnimation(studyMotion) { chips.scrollTo(current, anchor: .center) }
                }
            }
            .padding(.vertical, 4)
            .overlay(alignment: .bottom) { Divider().opacity(0.45) }
        }
    }

    private func jump(to shortcut: StudyShortcut) {
        jumpRequest = shortcut.target
        currentStudyGroup = shortcut.id
        if selectedTool == .commentaries, case let anchor as TorahInspectorNavigationAnchor = shortcut.target.base,
           case .commentaryGroup(let id, let quoting) = anchor,
           let group = (quoting ? groups.quotingCommentaryGroups : groups.commentaryGroups).first(where: { $0.id == id }),
           !expandedCommentaryGroupIDs.contains(id) {
            toggleCommentator(group)
        }
        AccessibilityNotification.LayoutChanged(nil).post()
    }

    @ViewBuilder
    private var studyCardsContent: some View {
        let items = selectedTool == .links ? linkItems : commentaryItems
        ForEach(items) { item in
            studyItemView(item)
                .id(item.id)
        }
        .onChange(of: studyScrollPosition) { _, position in
            guard let position, let item = items.first(where: { $0.id == position }) else { return }
            currentStudyGroup = item.group
        }
    }

    @ViewBuilder
    private func studyItemView(_ item: StudyItem) -> some View {
        switch item.kind {
        case .heading(let title, let count):
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(title).font(.headline)
                Text(count, format: .number).font(.footnote).foregroundStyle(configuration.theme.secondaryText)
            }
            .foregroundStyle(configuration.theme.primaryText)
            .padding(.horizontal, 4)
            .padding(.top, 14)
            .padding(.bottom, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
        case .quotingHeading:
            Text(TorahStrings.text("Quoting Commentaries", locale: locale))
                .font(.headline)
                .foregroundStyle(configuration.theme.primaryText)
                .padding(.horizontal, 4)
                .padding(.top, 14)
                .padding(.bottom, 8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityAddTraits(.isHeader)
        case .book(let title) where title.hasPrefix("\u{0}more:"):
            let parts = title.split(separator: ":")
            Button {
                navigationLifetime.expansionWillChange()
                withAnimation(studyMotion) { _ = unfoldedStudyBooks.insert(String(parts[1])) }
            } label: {
                Text(String(format: TorahStrings.text("%lld more", locale: locale), Int(parts[2]) ?? 0))
                    .font(.subheadline)
                    .foregroundStyle(TorahStudyTint(base: configuration.theme.accent))
                    .padding(.horizontal, 13)
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("torah-inspector-more-\(parts[1])")
            .studySurface(first: item.isFirst, last: item.isLast, theme: configuration.theme)
        case .book(let title):
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(configuration.theme.primaryText)
                .padding(.horizontal, 13)
                .padding(.top, 11)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityAddTraits(.isHeader)
                .studySurface(first: item.isFirst, last: item.isLast, theme: configuration.theme)
        case .link(let source, let place):
            linkRow(source, place: place)
                .studySurface(first: item.isFirst, last: item.isLast, theme: configuration.theme)
        case .commentator(let group, let quoting):
            commentatorRow(group, quoting: quoting)
                .studySurface(first: item.isFirst, last: item.isLast, theme: configuration.theme)
        }
    }

    // MARK: Link row

    private func linkRow(_ source: TorahLinkedSource, place: String?) -> some View {
        let isExpanded = expandedSourceIDs.contains(source.id)
        let anchor = TorahInspectorNavigationAnchor.source(id: source.id, groupID: nil, quoting: false)
        return VStack(alignment: .leading, spacing: 0) {
            studyTapArea(source) {
                HStack(alignment: .center, spacing: 4) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(place ?? displayReference(source))
                            .font(place == nil ? .subheadline.weight(.semibold) : .subheadline)
                            .foregroundStyle(configuration.theme.primaryText)
                            .background { originalNavigationWitness(anchor) }
                        if !isExpanded { studyPreviewLine(source) }
                    }
                    Spacer(minLength: 4)
                    studyChevron(isExpanded)
                }
                .padding(.horizontal, 13)
                .padding(.vertical, 6)
                .frame(minHeight: place == nil ? 50 : 44)
            }
            if isExpanded {
                VStack(alignment: .leading, spacing: 6) {
                    studySourceText(source)
                    studyActions(source)
                }
                .padding(.horizontal, 13)
                .padding(.bottom, 12)
                .transition(studyContentTransition)
                Color.clear
                    .frame(height: 1)
                    .accessibilityElement(children: .contain)
                    .accessibilityIdentifier("torah-inspector-source-expanded-\(source.id)")
            }
        }
        .contextMenu { studyMenu(source) }
        .task(id: source.id) {
            if resolvedSnippet(for: source) == nil, !unavailableSnippetIDs.contains(source.id),
               !loadingSnippetIDs.contains(source.id) {
                await loadSnippet(source)
            }
        }
    }

    /// The first words of a source. While they load, their line is kept, so
    /// filling it in does not move the rows below; none at all means a
    /// shorter row.
    @ViewBuilder
    private func studyPreviewLine(_ source: TorahLinkedSource) -> some View {
        // Commentaries usually have no snippet of their own; their loaded text
        // gives the first words instead.
        let snippet = TorahStudyPreview.text(snippet: resolvedSnippet(for: source), loadedText: expandedSourceText[source.id])
        if snippet != nil || loadingSnippetIDs.contains(source.id) || loadingSourceIDs.contains(source.id) {
            Text(TorahInspectorPresentation.directed(snippet ?? " "))
                .font(.footnote)
                .lineLimit(typeSize.isAccessibilitySize ? 2 : 1)
                .foregroundStyle(configuration.theme.secondaryText)
                .environment(\.layoutDirection, layoutDirection(for: snippet ?? ""))
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var prefersHebrew: Bool { TorahInspectorPresentation.prefersHebrew(locale) }

    /// The entries a folded commentator may take its first words from.
    private func previewEntries(_ group: TorahSourceGroup) -> [TorahLinkedSource] { Array(group.entries.prefix(3)) }

    /// The first words of a commentator, kept as a line while they load.
    @ViewBuilder
    private func commentatorPreviewLine(_ group: TorahSourceGroup) -> some View {
        let entries = previewEntries(group)
        let preview = TorahStudyPreview.groupText(snippet: entries.first.flatMap { resolvedSnippet(for: $0) },
                                                  loadedTexts: entries.map { expandedSourceText[$0.id] },
                                                  prefersHebrew: prefersHebrew)
        let loading = entries.contains { loadingSourceIDs.contains($0.id) || loadingSnippetIDs.contains($0.id) }
        if preview != nil || loading {
            Text(TorahInspectorPresentation.directed(preview ?? " "))
                .font(.footnote)
                .lineLimit(typeSize.isAccessibilitySize ? 2 : 1)
                // The host's secondary colour, as for all of the panel's
                // secondary text: 70% of the primary, or the system's, fell
                // under 4.5:1 on a host's grey or sepia paper.
                .foregroundStyle(configuration.theme.secondaryText)
                .environment(\.layoutDirection, layoutDirection(for: preview ?? ""))
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    // MARK: Commentator row

    private func commentatorRow(_ group: TorahSourceGroup, quoting: Bool) -> some View {
        let isExpanded = expandedCommentaryGroupIDs.contains(group.id)
        let first = group.entries.first
        let entries = group.entries.count > 4 && !unfoldedStudyBooks.contains(group.id)
            ? Array(group.entries.prefix(3)) : group.entries
        return VStack(alignment: .leading, spacing: 0) {
            Button { toggleCommentator(group) } label: {
                HStack(alignment: .center, spacing: 4) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(commentaryGroupTitle(group))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(configuration.theme.primaryText)
                            .background { originalNavigationWitness(.commentaryGroup(id: group.id, quoting: quoting)) }
                        if !isExpanded { commentatorPreviewLine(group) }
                    }
                    Spacer(minLength: 4)
                    if group.count > 1 {
                        Text(group.count, format: .number)
                            .font(.footnote)
                            .foregroundStyle(configuration.theme.secondaryText)
                    }
                    studyChevron(isExpanded)
                }
                .padding(.horizontal, 13)
                .padding(.vertical, 6)
                .frame(minHeight: 50)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(commentaryGroupTitle(group)), \(group.count)")
            .accessibilityAddTraits(.isButton)
            .accessibilityValue(TorahStrings.text(isExpanded ? "Expanded" : "Collapsed", locale: locale))
            .accessibilityIdentifier("\(quoting ? "torah-inspector-quoting-commentary-group-" : "torah-inspector-commentary-group-")\(group.id)")
            if isExpanded {
                VStack(alignment: .leading, spacing: 9) {
                    ForEach(Array(entries.enumerated()), id: \.element.id) { index, source in
                        if index > 0 { Divider().opacity(0.6) }
                        VStack(alignment: .leading, spacing: 3) {
                            if group.count > 1 {
                                Text(displayReference(source))
                                    .font(.footnote)
                                    .foregroundStyle(configuration.theme.secondaryText)
                                    .background { originalNavigationWitness(.source(id: source.id, groupID: group.id, quoting: quoting)) }
                            }
                            studySourceText(source)
                        }
                        .contentShape(Rectangle())
                        .simultaneousGesture(TapGesture(count: 2).onEnded {
                            if actions.onOpenInNewTab != nil { openInReader(source) }
                        })
                        .contextMenu { studyMenu(source) }
                        .accessibilityElement(children: .contain)
                        .accessibilityIdentifier("torah-inspector-source-\(source.id)")
                        .id(TorahInspectorNavigationAnchor.source(id: source.id, groupID: group.id, quoting: quoting))
                        .task(id: source.id) {
                            // Entries shown after "more" load as they appear.
                            if !expandedSourceIDs.contains(source.id) {
                                expandedSourceIDs.insert(source.id)
                                scheduleFullSourceLoad(source)
                            }
                        }
                    }
                    if entries.count < group.entries.count {
                        Button {
                            navigationLifetime.expansionWillChange()
                            withAnimation(studyMotion) { _ = unfoldedStudyBooks.insert(group.id) }
                        } label: {
                            Text(String(format: TorahStrings.text("%lld more", locale: locale), group.entries.count - entries.count))
                                .font(.subheadline)
                                .foregroundStyle(TorahStudyTint(base: configuration.theme.accent))
                                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("torah-inspector-more-\(group.id)")
                    }
                    if let first { studyActions(first) }
                }
                .padding(.horizontal, 13)
                .padding(.bottom, 12)
                .transition(studyContentTransition)
            }
        }
        .task(id: first?.id) {
            // Only rows on screen ask, one request each.
            guard let first else { return }
            if resolvedSnippet(for: first) == nil, !unavailableSnippetIDs.contains(first.id),
               !loadingSnippetIDs.contains(first.id) {
                await loadSnippet(first)
            }
            // No snippet: load the entries themselves, one at a time and only
            // for a row that stays on screen a moment, so scrolling past sends
            // no requests. Awaited here, not detached, so a row that leaves the
            // screen cancels its load; a source that failed once is not asked
            // again by its preview (opening the commentator still offers a retry).
            // A Hebrew interface goes on to the next of the first three entries
            // while the ones loaded so far have no Hebrew.
            try? await Task.sleep(for: .milliseconds(400))
            let entries = previewEntries(group)
            while !Task.isCancelled,
                  let index = TorahStudyPreview.nextEntryToLoad(
                      snippet: resolvedSnippet(for: first), loadedTexts: entries.map { expandedSourceText[$0.id] },
                      failed: entries.map { expandedSourceErrors[$0.id] != nil }, prefersHebrew: prefersHebrew),
                  !loadingSourceIDs.contains(entries[index].id),
                  let request = expandedSourceLoads.request(for: focus.id) {
                await loadFullSource(entries[index], request: request)
                // A load that ended without text or error was superseded; stop.
                guard expandedSourceText[entries[index].id] != nil || expandedSourceErrors[entries[index].id] != nil else { return }
            }
        }
    }

    /// Opening a commentator shows its text: the first three entries load at
    /// once, each a request of its own online.
    private func toggleCommentator(_ group: TorahSourceGroup) {
        navigationLifetime.expansionWillChange()
        withAnimation(studyMotion) {
            if expandedCommentaryGroupIDs.remove(group.id) == nil {
                expandedCommentaryGroupIDs.insert(group.id)
            }
        }
    }

    // MARK: Shared parts

    private var studyContentTransition: AnyTransition {
        .asymmetric(
            insertion: .opacity.animation(reduceMotion ? .easeOut(duration: 0.2) : .easeOut(duration: 0.18).delay(0.06)),
            removal: .opacity.animation(.easeOut(duration: 0.12)))
    }

    private func studyChevron(_ isExpanded: Bool) -> some View {
        Image(systemName: "chevron.down")
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(configuration.theme.accent)
            .rotationEffect(.degrees(isExpanded ? 180 : 0))
            .frame(width: 32, height: 32)
            .accessibilityHidden(true)
    }

    /// A single tap opens or closes at once; a double tap still opens the
    /// source in a new tab, as before.
    private func studyTapArea<Content: View>(_ source: TorahLinkedSource,
                                             @ViewBuilder content: () -> Content) -> some View {
        content()
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
            .onTapGesture { withAnimation(studyMotion) { toggleExpansion(source) } }
            .simultaneousGesture(TapGesture(count: 2).onEnded {
                if actions.onOpenInNewTab != nil { openInReader(source) }
            })
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isButton)
            .accessibilityIdentifier("torah-inspector-source-\(source.id)")
            // The shelf heading shows the shelf; VoiceOver still names it on each row.
            .accessibilityLabel("\(displayReference(source)), \(TorahInspectorPresentation.shelfTitle(source, locale: locale))")
            .accessibilityValue(TorahStrings.text(expandedSourceIDs.contains(source.id) ? "Expanded" : "Collapsed", locale: locale))
            .accessibilityAction { withAnimation(studyMotion) { toggleExpansion(source) } }
    }

    @ViewBuilder
    private func studySourceText(_ source: TorahLinkedSource) -> some View {
        if let fullText = expandedSourceText[source.id] {
            VStack(alignment: .leading, spacing: 6) {
                ForEach(Array(TorahInspectorPresentation.directionRuns(in: fullText).enumerated()), id: \.offset) { _, run in
                    Text(TorahInspectorPresentation.directed(run.text))
                        .font(.callout)
                        .lineSpacing(4)
                        .foregroundStyle(configuration.theme.primaryText)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .environment(\.layoutDirection, run.direction)
                }
            }
        } else if let error = expandedSourceErrors[source.id] {
            HStack(spacing: 8) {
                Text(error).font(.footnote).foregroundStyle(configuration.theme.secondaryText)
                Button(TorahStrings.text("Try Again", locale: locale)) { scheduleFullSourceLoad(source) }
                    .font(.footnote.weight(.semibold))
                    .frame(minHeight: 44)
            }
        } else if loadingSourceIDs.contains(source.id) {
            TorahDelayedPlaceholder {
                VStack(alignment: .leading, spacing: 4) {
                    TorahPlaceholderBar(width: 0.94, font: .callout)
                    TorahPlaceholderBar(width: 0.58, font: .callout)
                }
                .torahShimmer()
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(TorahStrings.text("Loading sources", locale: locale))
        } else if let snippet = resolvedSnippet(for: source) {
            Text(TorahInspectorPresentation.directed(snippet))
                .font(.callout)
                .lineSpacing(4)
                .foregroundStyle(configuration.theme.primaryText)
                .frame(maxWidth: .infinity, alignment: .leading)
                .environment(\.layoutDirection, layoutDirection(for: snippet))
        }
    }

    @ViewBuilder
    private func studyActions(_ source: TorahLinkedSource) -> some View {
        HStack(spacing: 8) {
            if actions.onOpenInNewTab != nil {
                Button(TorahStrings.text("Open in Tab", locale: locale)) { openInReader(source) }
                    .buttonStyle(TorahStudyCapsuleStyle(tint: configuration.theme.accent))
                    .accessibilityIdentifier("torah-inspector-open-\(source.id)")
            }
            // Pushed, or shown in the panel's own place beside a reader.
            TorahInspectorRouteLink(route: .source(sourceSelection(source))) {
                Text(TorahStrings.text("Details", locale: locale))
            }
            .buttonStyle(TorahStudyCapsuleStyle(tint: configuration.theme.accent))
            .accessibilityIdentifier("torah-inspector-view-source-\(source.id)")
        }
        .padding(.top, 6)
    }

    @ViewBuilder
    private func studyMenu(_ source: TorahLinkedSource) -> some View {
        if actions.onOpenInNewTab != nil {
            Button(TorahStrings.text("Open in new tab", locale: locale), systemImage: "arrow.up.right.square") {
                openInReader(source)
            }
        }
        #if canImport(UIKit)
        Button(TorahStrings.text("Copy", locale: locale), systemImage: "doc.on.doc") {
            UIPasteboard.general.string = expandedSourceText[source.id] ?? resolvedSnippet(for: source) ?? ""
        }
        #endif
    }

    /// Shortcuts, then two shelves, in the shape of the coming list.
    private var studyPlaceholder: some View {
        TorahDelayedPlaceholder {
            VStack(alignment: .leading, spacing: 0) {
                ForEach([[0.52, 0.40, 0.64, 0.46, 0.58], [0.48, 0.62, 0.40, 0.55]], id: \.self) { widths in
                    TorahPlaceholderBar(width: 0.3, font: .headline)
                        .padding(.horizontal, 4)
                        .padding(.top, 14)
                        .padding(.bottom, 8)
                    VStack(spacing: 0) {
                        ForEach(widths.indices, id: \.self) { index in
                            TorahPlaceholderBar(width: widths[index], font: .subheadline)
                                .padding(.horizontal, 13)
                                .frame(minHeight: 50)
                            if index < widths.count - 1 { Divider().padding(.horizontal, 13) }
                        }
                    }
                    .background(configuration.theme.elevatedSurface, in: .rect(cornerRadius: 14, style: .continuous))
                }
            }
            .torahShimmer()
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(TorahStrings.text("Loading sources", locale: locale))
    }

    private var studyPlaceholderShortcuts: some View {
        TorahDelayedPlaceholder {
            HStack(spacing: 6) {
                ForEach([70.0, 74, 66, 70], id: \.self) { width in
                    Capsule().fill(Color.primary.opacity(0.12)).frame(width: width, height: 32)
                }
                Spacer(minLength: 0)
            }
            .torahShimmer()
            .padding(.horizontal, 14)
            .frame(minHeight: 52)
        }
        .accessibilityHidden(true)
    }

    private func studyEmpty(_ title: String) -> some View {
        ContentUnavailableView {
            Label(title, systemImage: "book.closed")
        } description: {
            Text(TorahStrings.text("Choose another passage in the book.", locale: locale))
        }
        .padding(.top, 24)
    }

    private func studyError(_ allowsRetry: Bool, retry: @escaping () -> Void) -> some View {
        ContentUnavailableView {
            Label(TorahStrings.text("Could not load the sources", locale: locale), systemImage: "exclamationmark.triangle")
        } actions: {
            if allowsRetry {
                Button(TorahStrings.text("Try Again", locale: locale), action: retry)
                    .buttonStyle(TorahStudyCapsuleStyle(tint: configuration.theme.accent))
            }
        }
        .padding(.top, 24)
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
        TorahInspectorPresentation.layoutDirection(for: text)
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
    private func loadNotes(force: Bool = false) async {
        if !force, case .loaded = notesState { return }
        navigationLifetime.contentWillChange()
        let request = notesState.begin(focusID: focus.id)
        notesAllowsRetry = true
        do {
            let fetched = try await repository.notes(for: selection)
            try Task.checkCancellation()
            originalContentWillPublish(notesState, request: request)
            notesState.publish(fetched, for: request)
        } catch is CancellationError {
            originalContentWillPublish(notesState, request: request)
            notesState.cancel(request)
        } catch {
            guard !Task.isCancelled, loadedFocusID == request.focusID,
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

    @MainActor
    private func refreshNotes() async {
        repository.invalidateNotes(for: selection)
        await loadNotes(force: true)
    }

    private func notesDidChange() {
        Task { @MainActor in
            repository.invalidateNotes(for: selection)
            await loadNotes(force: true)
        }
    }

    @MainActor
    private func loadRelatedDocuments(force: Bool = false) async {
        if !force, case .loaded = relatedDocumentsState { return }
        navigationLifetime.contentWillChange()
        let request = relatedDocumentsState.begin(focusID: focus.id)
        do {
            let fetched = try await repository.relatedDocuments(for: selection, forceRefresh: force)
            try Task.checkCancellation()
            originalContentWillPublish(relatedDocumentsState, request: request)
            relatedDocumentsState.publish(fetched, for: request)
        } catch is CancellationError {
            originalContentWillPublish(relatedDocumentsState, request: request)
            relatedDocumentsState.cancel(request)
        } catch {
            originalContentWillPublish(relatedDocumentsState, request: request)
            relatedDocumentsState.fail(
                TorahStrings.text("Could not load related documents", locale: locale),
                for: request,
                underlyingError: error
            )
        }
    }

    private func relatedDocumentsDidChange() {
        Task { @MainActor in
            repository.invalidateRelatedDocuments(for: selection)
            await loadRelatedDocuments(force: true)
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

/// One surface per shelf: rounded only at its ends, hairlines between rows.
private struct TorahStudySurface: ViewModifier {
    let isFirst: Bool
    let isLast: Bool
    let showsSeparator: Bool
    let fill: Color

    func body(content: Content) -> some View {
        content
            .clipped()
            .background(fill, in: UnevenRoundedRectangle(
                topLeadingRadius: isFirst ? 14 : 0, bottomLeadingRadius: isLast ? 14 : 0,
                bottomTrailingRadius: isLast ? 14 : 0, topTrailingRadius: isFirst ? 14 : 0, style: .continuous))
            .overlay(alignment: .top) {
                if showsSeparator { Divider().padding(.horizontal, 13) }
            }
    }
}

private extension View {
    func studySurface(first: Bool, last: Bool, theme: TorahInspectorTheme) -> some View {
        modifier(TorahStudySurface(isFirst: first, isLast: last, showsSeparator: !first, fill: theme.elevatedSurface))
    }
}
/// The capsule actions of an open source.
struct TorahStudyCapsuleStyle: ButtonStyle {
    let tint: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(TorahStudyTint(base: tint))
            .padding(.horizontal, 13)
            .frame(minHeight: 44)
            .background(Color.primary.opacity(0.05), in: .capsule)
            .contentShape(.capsule)
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

/// The theme's tint, darkened in light mode so text on a light fill, and a
/// light label on the tint, stay readable (above 4.5:1 for the app's brown).
struct TorahStudyTint: ShapeStyle {
    let base: Color

    func resolve(in environment: EnvironmentValues) -> Color.Resolved {
        let tint = base.resolve(in: environment)
        guard environment.colorScheme != .dark else { return tint }
        return Color.Resolved(red: tint.red * 0.7, green: tint.green * 0.7, blue: tint.blue * 0.7, opacity: tint.opacity)
    }
}
