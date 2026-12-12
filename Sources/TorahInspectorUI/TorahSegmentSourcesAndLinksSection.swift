import Foundation
import SwiftUI
import TorahInspectorCore

extension TorahSegmentDetailView {
    var sourceToolContent: some View {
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
                Text(TorahInspectorPresentation.commentaryGroupTitle(group, locale: locale))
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
                    .environment(\.layoutDirection, TorahInspectorPresentation.layoutDirection(for: fullText))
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
    func hydrateInitialSnippets(_ sources: [TorahLinkedSource]) async {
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
}
