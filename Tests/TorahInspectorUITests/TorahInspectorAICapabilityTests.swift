import Foundation
import SwiftUI
import Testing
import TorahInspectorCore
@testable import TorahInspectorUI

@MainActor
@Suite("Optional Inspector AI source context")
struct TorahInspectorAICapabilityTests {
    @Test func noAIHostPreservesItsOriginalTools() {
        let actions = TorahInspectorHostActions()
        let configuration = TorahInspectorConfiguration(
            availableTools: [.notes, .relatedDocuments, .commentaries]
        )
        #expect(actions.ai == nil)
        #expect(configuration.availableTools(actions: actions) == [.notes, .relatedDocuments, .commentaries])
    }

    @Test func restoredAIToolCannotEnableAnAbsentHost() {
        let configuration = TorahInspectorConfiguration(availableTools: [.ai])
        #expect(configuration.availableTools(actions: .init()) == [.commentaries])
    }

    @Test func explicitInjectionAddsOneToolAndLegacyBindingsRemainCompatible() {
        var inserts = 0
        let actions = TorahInspectorHostActions(
            onInsertSegment: { _ in inserts += 1 },
            ai: TorahInspectorAICapability(id: "host-session") { _ in Text("Host surface") }
        )
        let configuration = TorahInspectorConfiguration(availableTools: [.notes, .ai, .ai])
        #expect(configuration.availableTools(actions: actions) == [.notes, .ai])
        #expect(actions.legacyToolActions.ai == nil)
        #expect(actions.legacyToolActions.onInsertSegment != nil)
        #expect(inserts == 0)
        #expect(configuration.availableTools(actions: actions.legacyToolActions) == [.notes])
    }

    @Test func contextRetainsExactFocusAndRepositoryWithoutFetchingContent() async throws {
        let reads = ReadCounter()
        let repository = TorahInspectorRepository(textFetcher: { _, _ in
            await reads.increment()
            throw TorahError.noText
        })
        let selection = TorahInspectorSelection(
            providerID: "otzaria", canonicalRef: "otzaria:stable-book:edition:3",
            preferredSegmentRef: "otzaria:stable-book:edition:3", scope: .segment,
            displayMetadata: .init(english: "Book, line 3", hebrew: "ספר, שורה ג")
        )
        let focus = TorahInspectorFocus(
            selection: selection, displayRef: "Book, line 3",
            hebrewDisplayRef: "ספר, שורה ג", text: "בְּרֵאשִׁית"
        )
        let context = TorahInspectorAIContext(
            focus: focus, repository: repository,
            lifetime: TorahInspectorAIContextLifetime(sourceIsCurrent: { true })
        )
        try context.validate()
        #expect(context.isCurrent)
        #expect(context.focus == focus)
        #expect(context.focus.selection.providerID == "otzaria")
        #expect(context.focus.selection.preferredSegmentRef == selection.preferredSegmentRef)
        #expect(context.repository === repository)
        #expect(await reads.value == 0)
    }

    @Test func retiringAContextIsOneShotAndCannotReviveOnReturnToSameSource() {
        var retired: [UUID] = []
        let lifetime = TorahInspectorAIContextLifetime(
            sourceIsCurrent: { true }, onRetired: { retired.append($0) }
        )
        let context = makeContext(lifetime)
        context.retire()
        context.retire()
        #expect(!context.isCurrent)
        #expect(retired == [context.id])
        #expect(throws: TorahInspectorAIContextError.inactive) { try context.validate() }
        let successor = makeContext(TorahInspectorAIContextLifetime(sourceIsCurrent: { true }))
        #expect(successor.id != context.id)
        #expect(successor.isCurrent)
        #expect(!context.isCurrent)
    }

    @Test func originalSourceInvalidationRejectsRetainedContext() {
        var sourceIsCurrent = true
        let context = makeContext(TorahInspectorAIContextLifetime(sourceIsCurrent: { sourceIsCurrent }))
        #expect(context.isCurrent)
        sourceIsCurrent = false
        #expect(!context.isCurrent)
        #expect(throws: TorahInspectorAIContextError.staleSource) { try context.validate() }
    }

    @Test func reentrantRetirementCannotPassValidationOrCurrentRead() {
        var lifetime: TorahInspectorAIContextLifetime!
        lifetime = TorahInspectorAIContextLifetime(sourceIsCurrent: {
            lifetime.retire()
            return true
        })
        let context = makeContext(lifetime)
        #expect(!context.isCurrent)
        #expect(throws: TorahInspectorAIContextError.inactive) { try context.validate() }

        var second: TorahInspectorAIContextLifetime!
        second = TorahInspectorAIContextLifetime(sourceIsCurrent: {
            second.retire()
            return true
        })
        #expect(throws: TorahInspectorAIContextError.inactive) { try second.validate() }
        lifetime = nil
        second = nil
    }

    @Test func lateCompletionCannotUseAContextAfterTabOrSheetRetirement() async throws {
        let gate = SuspendedOperation()
        let context = makeContext(TorahInspectorAIContextLifetime(sourceIsCurrent: { true }))
        var committed = false
        let operation = Task { @MainActor in
            try context.validate()
            await gate.pause()
            try context.validate()
            committed = true
        }
        await gate.waitUntilPaused()
        context.retire()
        await gate.release()
        do {
            try await operation.value
            Issue.record("A retired source context admitted a delayed host operation")
        } catch {
            #expect(error as? TorahInspectorAIContextError == .inactive)
        }
        #expect(!committed)
    }

    @Test func simultaneousInspectorOwnersDoNotShareRetirement() throws {
        let first = makeContext(TorahInspectorAIContextLifetime(sourceIsCurrent: { true }))
        let second = makeContext(TorahInspectorAIContextLifetime(sourceIsCurrent: { true }))
        first.retire()
        #expect(!first.isCurrent)
        #expect(second.isCurrent)
        try second.validate()
    }

    @Test func aiLabelsAreLocalized() {
        #expect(TorahStudyToolID.ai.localizedTitle(locale: Locale(identifier: "en")) == "AI")
        #expect(TorahStudyToolID.ai.localizedTitle(locale: Locale(identifier: "he")) == "בינה")
    }

    @Test func theAssistantGoesByItsHostsName() {
        let locale = Locale(identifier: "he")
        let named = TorahInspectorHostActions(ai: TorahInspectorAICapability(id: "host", title: "נבון") { _ in Text("Host") })
        let unnamed = TorahInspectorHostActions(ai: TorahInspectorAICapability(id: "host") { _ in Text("Host") })
        #expect(named.title(of: .ai, locale: locale) == "נבון")
        #expect(unnamed.title(of: .ai, locale: locale) == "בינה")
        #expect(named.title(of: .notes, locale: locale) == "הערות")
    }

    private func makeContext(_ lifetime: TorahInspectorAIContextLifetime) -> TorahInspectorAIContext {
        TorahInspectorAIContext(
            focus: .init(
                selection: .init(providerID: "test", canonicalRef: "Genesis 1:1"),
                displayRef: "Genesis 1:1"
            ),
            repository: TorahInspectorRepository(textFetcher: { _, _ in throw TorahError.noText }),
            lifetime: lifetime
        )
    }

    private actor ReadCounter {
        private(set) var value = 0
        func increment() { value += 1 }
    }

    private actor SuspendedOperation {
        private var paused = false
        private var continuation: CheckedContinuation<Void, Never>?
        private var observer: CheckedContinuation<Void, Never>?

        func pause() async {
            await withCheckedContinuation { continuation in
                self.continuation = continuation
                paused = true
                observer?.resume()
                observer = nil
            }
        }

        func waitUntilPaused() async {
            if paused { return }
            await withCheckedContinuation { observer = $0 }
        }

        func release() {
            continuation?.resume()
            continuation = nil
        }
    }
}
