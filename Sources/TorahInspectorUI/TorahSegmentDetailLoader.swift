import Foundation
import SwiftUI
import TorahInspectorCore

extension TorahSegmentDetailView {
    @MainActor
    func prepareForCurrentFocus() {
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

    func loadSelectedTool() async {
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
    func loadLinks(force: Bool = false) async {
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
    func loadTopics(force: Bool = false) async {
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
    func loadNotes(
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

    func notesDidChange() {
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

    func relatedDocumentsDidChange() {
        // Capture admission before queuing. The mutation still invalidates its
        // original selection even when the initiating detail has retired.
        let lifetime = expandedSourceLoads.request(for: focus.id)
        Task { @MainActor in
            repository.invalidateRelatedDocuments(for: selection)
            guard let lifetime, expandedSourceLoads.isCurrent(lifetime) else { return }
            await loadRelatedDocuments(force: true, admittedLifetime: lifetime)
        }
    }

    func ensureValidSelectedTool() {
        guard !configuration.availableTools(actions: actions).contains(selectedTool),
              let first = configuration.availableTools(actions: actions).first else { return }
        selectedTool = first
    }
}
