import SwiftUI
import TorahInspectorCore

public struct TorahSegmentPreviewCard: View {
    public let segment: TorahTextSegment
    public let section: TorahTextDocument
    public let theme: TorahInspectorTheme
    @Environment(\.locale) private var locale

    public init(
        segment: TorahTextSegment,
        section: TorahTextDocument,
        theme: TorahInspectorTheme = .native
    ) {
        self.segment = segment
        self.section = section
        self.theme = theme
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            theme.text(TorahInspectorPresentation.reference(
                canonical: segment.canonicalRef,
                hebrew: segment.hebrewRef,
                locale: locale
            ), role: .heading)
                .foregroundStyle(theme.secondaryText)
            theme.text(segment.text, role: .sourceBody)
                .multilineTextAlignment(.leading)
        }
        .padding()
        .frame(width: 320, alignment: .leading)
        .environment(\.layoutDirection, section.version.direction == "rtl" ? .rightToLeft : .leftToRight)
    }
}

public struct TorahDragPreview: View {
    public let title: String
    public let text: String
    public let theme: TorahInspectorTheme

    public init(
        title: String,
        text: String,
        theme: TorahInspectorTheme = .native
    ) {
        self.title = title
        self.text = text
        self.theme = theme
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            theme.text(title, role: .caption).foregroundStyle(theme.secondaryText)
            theme.text(text, role: .body).lineLimit(2).multilineTextAlignment(.leading)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8))
        .frame(maxWidth: 240, alignment: .leading)
        .environment(\.layoutDirection, TorahInspectorPresentation.layoutDirection(for: text))
    }
}

private struct ScrollOffsetInfo: Equatable {
    let offsetY: CGFloat
    let contentHeight: CGFloat
    let containerHeight: CGFloat
}

/// Bound provider addresses retain their exact bytes inside SwiftUI's row,
/// scroll-target and geometry identities. Unbound references retain String equality.
private struct ReaderSegmentIdentity: Hashable, Sendable {
    let reference: String
    private let exactUTF8: [UInt8]?

    init(reference: String, in section: TorahTextDocument) {
        self.reference = reference
        self.exactUTF8 = section.resolvedSource == nil ? nil : Array(reference.utf8)
    }
}

private struct ReaderSegmentItem: Identifiable {
    let segment: TorahTextSegment
    let id: ReaderSegmentIdentity

    init(_ segment: TorahTextSegment, in section: TorahTextDocument) {
        self.segment = segment
        self.id = ReaderSegmentIdentity(reference: segment.id, in: section)
    }
}

private enum ReaderSectionIdentity: Hashable, Sendable {
    case bound([UInt8])
    case legacy(String)
}

private extension TorahTextDocument {
    var readerSectionIdentity: ReaderSectionIdentity {
        resolvedSource == nil ? .legacy(id) : .bound(Array(id.utf8))
    }
}

private struct SegmentFramePreferenceKey: PreferenceKey {
    static let defaultValue: [ReaderSegmentIdentity: CGRect] = [:]
    static func reduce(
        value: inout [ReaderSegmentIdentity: CGRect],
        nextValue: () -> [ReaderSegmentIdentity: CGRect]
    ) {
        value.merge(nextValue(), uniquingKeysWith: { _, new in new })
    }
}

private struct ReaderFallbackContentInfo: Equatable, Sendable {
    let offset: CGFloat
    let contentHeight: CGFloat

    static let zero = Self(offset: 0, contentHeight: 0)
}

private struct ReaderFallbackContentPreferenceKey: PreferenceKey {
    static let defaultValue = ReaderFallbackContentInfo.zero

    static func reduce(value: inout ReaderFallbackContentInfo, nextValue: () -> ReaderFallbackContentInfo) {
        value = nextValue()
    }
}

private struct ReaderPreviousFailureHeightPreferenceKey: PreferenceKey {
    static let defaultValue: CGFloat = 0

    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}

private struct ReaderFallbackViewportPreferenceKey: PreferenceKey {
    static let defaultValue: CGFloat = 0

    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}

public struct TorahSourceReaderView: View {
    public let selection: TorahInspectorSelection
    public let repository: TorahInspectorRepository
    public let actions: TorahInspectorHostActions
    public let session: TorahReaderSessionState
    public let theme: TorahInspectorTheme

    @State private var sections: [TorahTextDocument] = []
    @State private var isLoading = false
    @State private var loadingPrevious = false
    @State private var loadingNext = false
    @State private var errorMessage: String?
    @State private var previousPageError: String?
    @State private var previousPageErrorID: UUID?
    @State private var previousPageErrorHeight: CGFloat?
    @State private var nextPageError: String?
    @State private var stateMachine = TorahReaderScrollStateMachine()
    @Environment(\.locale) private var locale
    @State private var viewportHeight: CGFloat = 1
    @State private var pendingViewport: TorahReaderViewport?
    @State private var fallbackContentInfo = ReaderFallbackContentInfo.zero
    @State private var documentLoads = TorahDocumentLoadLifetime()

    private static let maximumSectionWindow = 7
    private static let readerSpacing: CGFloat = 18

    public init(
        selection: TorahInspectorSelection,
        repository: TorahInspectorRepository,
        actions: TorahInspectorHostActions = TorahInspectorHostActions(),
        session: TorahReaderSessionState = TorahReaderSessionState(),
        theme: TorahInspectorTheme = .native
    ) {
        self.selection = selection
        self.repository = repository
        self.actions = actions
        self.session = session
        self.theme = theme
    }

    public var body: some View {
        Group {
            if isLoading && sections.isEmpty {
                ProgressView()
            } else if let error = errorMessage, sections.isEmpty {
                ContentUnavailableView {
                    Label(TorahStrings.text("No text available", locale: locale), systemImage: "exclamationmark.triangle")
                } description: {
                    Text(error)
                } actions: {
                    Button(TorahStrings.text("Retry", locale: locale), action: retryInitialLoad)
                }
            } else {
                readerContent
            }
        }
        .navigationTitle(displayTitle)
        .torahInlineNavigationTitle()
        .toolbar {
            if actions.onRequestSearch != nil {
                ToolbarItem {
                    TorahInspectorSearchButton(
                        actions: actions,
                        accessibilityIdentifier: "torah-inspector-search-entry"
                    )
                }
            }
            if actions.showsCloseButton, let onClose = actions.onClose {
                ToolbarItem {
                    Button(action: onClose) { Image(systemName: "xmark").foregroundStyle(.secondary) }
                        .accessibilityLabel(TorahStrings.text("Close", locale: locale))
                        .accessibilityIdentifier("torah-inspector-close")
                }
            }
        }
        .task(id: selection.id) {
            guard !Task.isCancelled else { return }
            let request = documentLoads.activate(selectionID: selection.id)
            await initialLoad(request)
        }
        .onDisappear { documentLoads.invalidate() }
        .tint(theme.accent)
        .foregroundStyle(theme.primaryText)
        .background(theme.background)
    }

    private var displayTitle: String {
        guard let section = sections.first else {
            return TorahInspectorPresentation.reference(selection: selection, locale: locale)
        }
        if TorahInspectorPresentation.prefersHebrew(locale) {
            return TorahInspectorPresentation.reference(
                selection: selection,
                loadedHebrewReference: section.hebrewSectionRef,
                locale: locale
            )
        }
        return TorahInspectorPresentation.reference(
            canonical: section.sectionRef,
            hebrew: section.hebrewSectionRef,
            locale: locale
        )
    }

    @ViewBuilder
    private var readerContent: some View {
        ScrollViewReader { proxy in
            if #available(iOS 18.0, macOS 15.0, *) {
                readerScrollView(proxy: proxy)
                    .onScrollGeometryChange(for: ScrollOffsetInfo.self) { geometry in
                        ScrollOffsetInfo(
                            offsetY: geometry.contentOffset.y,
                            contentHeight: geometry.contentSize.height,
                            containerHeight: geometry.containerSize.height
                        )
                    } action: { _, newValue in
                        viewportHeight = max(newValue.containerHeight, 1)
                        handleScrollChange(newValue, proxy: proxy)
                    }
                    .onPreferenceChange(SegmentFramePreferenceKey.self) { frames in
                        recordViewport(from: frames)
                    }
                    .task(id: pendingViewport) {
                        guard let request = documentLoads.request(for: selection.id) else { return }
                        await restorePendingViewport(proxy: proxy, request: request)
                    }
            } else {
                readerScrollView(proxy: proxy)
                    .onPreferenceChange(SegmentFramePreferenceKey.self) { frames in
                        recordViewport(from: frames)
                    }
                    .onPreferenceChange(ReaderFallbackContentPreferenceKey.self) { info in
                        fallbackContentInfo = info
                        handleFallbackScrollChange(proxy: proxy)
                    }
                    .onPreferenceChange(ReaderFallbackViewportPreferenceKey.self) { height in
                        viewportHeight = max(height, 1)
                        handleFallbackScrollChange(proxy: proxy)
                    }
                    .task(id: pendingViewport) {
                        guard let request = documentLoads.request(for: selection.id) else { return }
                        await restorePendingViewport(proxy: proxy, request: request)
                    }
            }
        }
    }

    private func readerScrollView(proxy: ScrollViewProxy) -> some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: Self.readerSpacing) {
                if let previousPageError {
                    let failureID = previousPageErrorID
                    paginationFailure(previousPageError, retryID: "torah-reader-retry-previous") {
                        retryPreviousPage(proxy: proxy)
                    }
                    .background {
                        GeometryReader { geometry in
                            Color.clear.preference(
                                key: ReaderPreviousFailureHeightPreferenceKey.self,
                                value: geometry.size.height
                            )
                        }
                    }
                    .onPreferenceChange(ReaderPreviousFailureHeightPreferenceKey.self) { height in
                        guard let failureID, previousPageErrorID == failureID else { return }
                        previousPageErrorHeight = height > 0 ? height : nil
                    }
                    .id(failureID)
                }
                if loadingPrevious { ProgressView().frame(maxWidth: .infinity) }
                ForEach(sections, id: \.readerSectionIdentity) { section in
                    Section {
                        ForEach(section.segments.map { ReaderSegmentItem($0, in: section) }) { item in
                            segmentRow(item.segment, in: section).id(item.id)
                        }
                    } header: {
                        theme.text(TorahInspectorPresentation.reference(
                            canonical: section.sectionRef,
                            hebrew: section.hebrewSectionRef,
                            locale: locale
                        ), role: .heading)
                            .foregroundStyle(theme.secondaryText)
                    }
                }
                if loadingNext { ProgressView().frame(maxWidth: .infinity) }
                if let nextPageError {
                    paginationFailure(nextPageError, retryID: "torah-reader-retry-next") {
                        retryNextPage(proxy: proxy)
                    }
                }
            }
            .padding()
            .background {
                GeometryReader { geometry in
                    Color.clear.preference(
                        key: ReaderFallbackContentPreferenceKey.self,
                        value: ReaderFallbackContentInfo(
                            offset: max(0, -geometry.frame(in: .named("torah-reader-viewport")).minY),
                            contentHeight: geometry.size.height
                        )
                    )
                }
            }
        }
        .coordinateSpace(name: "torah-reader-viewport")
        .background {
            GeometryReader { geometry in
                Color.clear.preference(
                    key: ReaderFallbackViewportPreferenceKey.self,
                    value: geometry.size.height
                )
            }
        }
        .background(theme.background)
    }

    @ViewBuilder
    private func segmentRow(_ segment: TorahTextSegment, in section: TorahTextDocument) -> some View {
        let transfer = TorahSourceTransfer(segment: segment, document: section)
        let route: TorahInspectorRoute = section.resolvedSource.map {
            .resolvedSegment(TorahInspectorFocus(segment: segment,
                providerID: section.providerID, sectionRef: section.sectionRef, sourceContext: $0))
        } ?? .segment(segment)
        NavigationLink(value: route) {
            theme.text(segment.text, role: .sourceBody)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 7)
                .padding(.horizontal, 5)
                .background(
                    selection.prefers(segment) ? theme.accent.opacity(0.10) : Color.clear,
                    in: RoundedRectangle(cornerRadius: 6)
                )
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("torah-reader-segment-\(segment.id)")
        .background {
            GeometryReader { geometry in
                Color.clear.preference(
                    key: SegmentFramePreferenceKey.self,
                    value: [ReaderSegmentIdentity(reference: segment.id, in: section):
                        geometry.frame(in: .named("torah-reader-viewport"))]
                )
            }
        }
        .environment(\.layoutDirection, section.version.direction == "rtl" ? .rightToLeft : .leftToRight)
        .contextMenu {
            if let onInsertSegment = actions.onInsertSegment {
                Button { onInsertSegment(transfer) } label: {
                    Label(TorahStrings.text("Insert into document", locale: locale), systemImage: "arrow.down.doc")
                }
                .accessibilityIdentifier("torah-reader-insert-\(segment.id)")
            }
            Button { TorahPlatformClipboard.copy(segment.text) } label: {
                Label(TorahStrings.text("Copy", locale: locale), systemImage: "doc.on.doc")
            }
            NavigationLink(value: route) {
                Label(TorahStrings.text("View details", locale: locale), systemImage: "info.circle")
            }
        } preview: {
            TorahSegmentPreviewCard(segment: segment, section: section, theme: theme)
        }
        .draggable(transfer) {
            TorahDragPreview(
                title: TorahInspectorPresentation.reference(
                    canonical: segment.canonicalRef,
                    hebrew: segment.hebrewRef,
                    locale: locale
                ),
                text: segment.text,
                theme: theme
            )
        }
        .onDrag { transfer.itemProvider }
    }

    private func paginationFailure(
        _ message: String, retryID: String, retry: @escaping () -> Void
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(message, systemImage: "exclamationmark.triangle")
                .font(.callout)
                .foregroundStyle(theme.secondaryText)
            Button(TorahStrings.text("Retry", locale: locale), action: retry)
                .accessibilityIdentifier(retryID)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func retryPreviousPage(proxy: ScrollViewProxy) {
        guard let request = documentLoads.request(for: selection.id) else { return }
        let retryViewport = session.viewportForPagination(for: selection, mountedSections: sections).map { viewport in
            let relativePosition: Double
            if previousPageErrorID != nil, let previousPageErrorHeight {
                // The transient failure row disappears at retry. Its measured
                // height must not become part of the retained source-row anchor.
                let removedFraction = Double(
                    (previousPageErrorHeight + Self.readerSpacing) / max(viewportHeight, 1)
                )
                relativePosition = max(0, viewport.relativePosition - removedFraction)
            } else {
                // Without a current measurement, retain the validated source
                // row at the top instead of restoring an inflated status offset.
                relativePosition = 0
            }
            return TorahReaderViewport(
                providerID: viewport.providerID,
                sectionReference: viewport.sectionReference,
                segmentReference: viewport.segmentReference,
                relativePosition: relativePosition,
                loadedSectionReferences: viewport.loadedSectionReferences
            )
        }
        Task { await loadPrevious(proxy: proxy, request: request, retryViewport: retryViewport) }
    }

    private func retryNextPage(proxy: ScrollViewProxy) {
        guard let request = documentLoads.request(for: selection.id) else { return }
        Task { await loadNext(proxy: proxy, request: request) }
    }

    private func handleScrollChange(_ info: ScrollOffsetInfo, proxy: ScrollViewProxy) {
        guard let request = documentLoads.request(for: selection.id) else { return }
        let decision = stateMachine.onScrollOffsetChanged(
            offsetY: info.offsetY,
            contentHeight: info.contentHeight,
            containerHeight: info.containerHeight,
            hasPrevious: sections.first?.previousSectionRef != nil,
            hasNext: sections.last?.nextSectionRef != nil
        )
        if decision.shouldLoadPrevious { Task { await loadPrevious(proxy: proxy, request: request) } }
        if decision.shouldLoadNext { Task { await loadNext(proxy: proxy, request: request) } }
    }

    private func handleFallbackScrollChange(proxy: ScrollViewProxy) {
        guard fallbackContentInfo.contentHeight > 0, viewportHeight > 1 else { return }
        handleScrollChange(
            ScrollOffsetInfo(
                offsetY: fallbackContentInfo.offset,
                contentHeight: fallbackContentInfo.contentHeight,
                containerHeight: viewportHeight
            ),
            proxy: proxy
        )
    }

    private func retryInitialLoad() {
        guard let request = documentLoads.restart(for: selection.id) else { return }
        Task { await initialLoad(request) }
    }

    private func initialLoad(_ request: TorahDocumentLoadLifetime.Request) async {
        guard documentLoads.isCurrent(request), !Task.isCancelled else { return }
        sections = []
        pendingViewport = nil
        loadingPrevious = false
        loadingNext = false
        stateMachine = TorahReaderScrollStateMachine()
        isLoading = true
        errorMessage = nil
        previousPageError = nil
        previousPageErrorID = nil
        previousPageErrorHeight = nil
        nextPageError = nil
        defer { if documentLoads.isCurrent(request) { isLoading = false } }
        do {
            // A bound source re-enters its original provider before restoring
            // saved rows. A remembered viewport is never generation authority.
            let checked: TorahTextDocument?
            if selection.requiresExactSource {
                checked = try await documentLoads.load(for: request) {
                    try await repository.document(for: selection)
                }
            } else { checked = nil }
            guard documentLoads.isCurrent(request), !Task.isCancelled else { return }
            if let snapshot = session.snapshot(for: selection, validatedSource: checked?.resolvedSource) {
                sections = snapshot.sections
                pendingViewport = snapshot.viewport
                _ = stateMachine.onInitialLoadComplete(
                    hasPrevious: sections.first?.previousSectionRef != nil,
                    hasNext: sections.last?.nextSectionRef != nil,
                    isUnderfilled: false
                )
                return
            }
            let document: TorahTextDocument
            if let checked { document = checked }
            else {
                document = try await documentLoads.load(for: request) {
                    try await repository.document(for: selection)
                }
            }
            guard documentLoads.isCurrent(request), !Task.isCancelled else { return }
            sections = [document]
            if let preferred = selection.preferredSegmentRef {
                pendingViewport = TorahReaderViewport(
                    providerID: selection.providerID,
                    sectionReference: document.sectionRef,
                    segmentReference: preferred,
                    relativePosition: 0.18,
                    loadedSectionReferences: [document.sectionRef]
                )
            }
            let decision = stateMachine.onInitialLoadComplete(
                hasPrevious: document.previousSectionRef != nil,
                hasNext: document.nextSectionRef != nil,
                isUnderfilled: document.segments.count <= 2
            )
            if decision.shouldLoadNext { await loadNext(request: request) }
        } catch is CancellationError {
        } catch {
            guard documentLoads.isCurrent(request), !Task.isCancelled else { return }
            errorMessage = TorahStrings.message(for: error, locale: locale)
        }
    }

    private func loadPrevious(
        proxy: ScrollViewProxy, request: TorahDocumentLoadLifetime.Request,
        retryViewport: TorahReaderViewport? = nil
    ) async {
        guard documentLoads.isCurrent(request), !Task.isCancelled,
              !loadingPrevious, let reference = sections.first?.previousSectionRef else { return }
        previousPageError = nil
        previousPageErrorID = nil
        previousPageErrorHeight = nil
        loadingPrevious = true
        defer { if documentLoads.isCurrent(request) { loadingPrevious = false } }
        let anchorViewport = retryViewport ?? session.viewportForPagination(for: selection, mountedSections: sections)
        let continuation = sections.first?.resolvedSource.map { TorahInspectorSelection(source: $0) } ?? selection
        do {
            let document = try await documentLoads.load(for: request) {
                try await repository.document(for: reference, continuing: continuation)
            }
            guard documentLoads.isCurrent(request), !Task.isCancelled else { return }
            guard !sections.contains(where: {
                document.resolvedSource != nil
                    ? $0.sectionRef.utf8.elementsEqual(document.sectionRef.utf8)
                    : $0.sectionRef == document.sectionRef
            }) else {
                stateMachine.onPreviousLoadCompleted()
                stateMachine.onAnchorRestorationCompleted()
                return
            }
            sections.insert(document, at: 0)
            trimFromEnd()
            stateMachine.onPreviousLoadCompleted()
            if let anchorViewport {
                pendingViewport = anchorViewport
                await restorePendingViewport(proxy: proxy, request: request)
            } else {
                stateMachine.onAnchorRestorationCompleted()
            }
        } catch {
            guard documentLoads.isCurrent(request), !Task.isCancelled else { return }
            stateMachine.onPreviousLoadFailed()
            if !(error is CancellationError) {
                previousPageErrorID = UUID()
                previousPageErrorHeight = nil
                previousPageError = TorahStrings.message(for: error, locale: locale)
            }
        }
    }

    private func loadNext(proxy: ScrollViewProxy? = nil, request: TorahDocumentLoadLifetime.Request) async {
        guard documentLoads.isCurrent(request), !Task.isCancelled,
              !loadingNext, let reference = sections.last?.nextSectionRef else { return }
        nextPageError = nil
        loadingNext = true
        defer { if documentLoads.isCurrent(request) { loadingNext = false } }
        let anchorViewport = session.viewportForPagination(for: selection, mountedSections: sections)
        let continuation = sections.last?.resolvedSource.map { TorahInspectorSelection(source: $0) } ?? selection
        do {
            let document = try await documentLoads.load(for: request) {
                try await repository.document(for: reference, continuing: continuation)
            }
            guard documentLoads.isCurrent(request), !Task.isCancelled else { return }
            guard !sections.contains(where: {
                document.resolvedSource != nil
                    ? $0.sectionRef.utf8.elementsEqual(document.sectionRef.utf8)
                    : $0.sectionRef == document.sectionRef
            }) else {
                stateMachine.onNextLoadCompleted()
                return
            }
            let requiresAnchorRestoration = sections.count >= Self.maximumSectionWindow
            sections.append(document)
            trimFromStart()
            stateMachine.onNextLoadCompleted(requiresAnchorRestoration: requiresAnchorRestoration)
            if requiresAnchorRestoration, let anchorViewport, let proxy {
                pendingViewport = anchorViewport
                await restorePendingViewport(proxy: proxy, request: request)
            } else if requiresAnchorRestoration {
                stateMachine.onAnchorRestorationCompleted()
            }
        } catch {
            guard documentLoads.isCurrent(request), !Task.isCancelled else { return }
            stateMachine.onNextLoadFailed()
            if !(error is CancellationError) {
                nextPageError = TorahStrings.message(for: error, locale: locale)
            }
        }
    }

    private func trimFromEnd() {
        if sections.count > Self.maximumSectionWindow {
            sections.removeLast(sections.count - Self.maximumSectionWindow)
        }
    }

    private func trimFromStart() {
        if sections.count > Self.maximumSectionWindow {
            sections.removeFirst(sections.count - Self.maximumSectionWindow)
        }
    }

    private func recordViewport(from frames: [ReaderSegmentIdentity: CGRect]) {
        // Initial geometry must not replace a viewport awaiting restoration.
        guard pendingViewport == nil,
              documentLoads.request(for: selection.id) != nil,
              !stateMachine.isRestoringAnchor,
              let visible = frames
                .filter({ $0.value.maxY > 0 && $0.value.minY < viewportHeight })
                .min(by: { abs($0.value.minY) < abs($1.value.minY) }),
              let section = sections.first(where: { section in
                  section.segments.contains(where: {
                      ReaderSegmentIdentity(reference: $0.id, in: section) == visible.key
                  })
              }) else { return }
        let relative = Double(min(max(visible.value.minY / max(viewportHeight, 1), 0), 1))
        let viewport = TorahReaderViewport(
            providerID: selection.providerID,
            sectionReference: section.sectionRef,
            segmentReference: visible.key.reference,
            relativePosition: relative,
            loadedSectionReferences: sections.map(\.sectionRef)
        )
        pendingViewport = nil
        session.save(selection: selection, sections: sections, viewport: viewport)
    }

    private func restorePendingViewport(proxy: ScrollViewProxy, request: TorahDocumentLoadLifetime.Request) async {
        guard documentLoads.isCurrent(request), !Task.isCancelled,
              let viewport = pendingViewport else { return }
        await Task.yield()
        guard documentLoads.isCurrent(request), !Task.isCancelled,
              pendingViewport == viewport else { return }
        defer {
            pendingViewport = nil
            // A page may have evicted the anchor. Scrolling must still rearm.
            stateMachine.onAnchorRestorationCompleted()
        }
        guard let section = sections.first(where: { viewport.isLoaded(in: [$0]) }) else { return }
        proxy.scrollTo(
            ReaderSegmentIdentity(reference: viewport.segmentReference, in: section),
            anchor: UnitPoint(x: 0.5, y: viewport.relativePosition)
        )
        let restoredViewport = TorahReaderViewport(
            providerID: viewport.providerID,
            sectionReference: viewport.sectionReference,
            segmentReference: viewport.segmentReference,
            relativePosition: viewport.relativePosition,
            loadedSectionReferences: sections.map(\.sectionRef)
        )
        session.save(selection: selection, sections: sections, viewport: restoredViewport)
    }
}
