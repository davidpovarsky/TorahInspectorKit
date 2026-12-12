#if os(macOS)
import AppKit
import Foundation
import Observation
import SwiftUI
import Testing
import TorahInspectorCore
@testable import TorahInspectorUI

@MainActor @Observable
private final class AIRepositoryFixture {
    var repository = TorahInspectorRepository(textFetcher: { _, _ in throw TorahError.noText })
    var selectedTool = TorahStudyToolID.ai
    var redraw = 0
    let lifetime = TorahInspectorNavigationLifetime()
    let focus = TorahInspectorFocus(
        selection: .init(providerID: "otzaria", canonicalRef: "otzaria:book:3"),
        displayRef: "Book, line 3", hebrewDisplayRef: "ספר, שורה ג", text: "בְּרֵאשִׁית"
    )
    @ObservationIgnored private(set) var contexts: [TorahInspectorAIContext] = []
    @ObservationIgnored private(set) var retired: [UUID] = []

    func record(_ context: TorahInspectorAIContext) { contexts.append(context) }
    func didRetire(_ id: UUID) { retired.append(id) }
}

private struct AIRepositoryCapture: View {
    let context: TorahInspectorAIContext
    let fixture: AIRepositoryFixture

    var body: some View {
        Text(context.focus.text ?? "")
            .onAppear { fixture.record(context) }
    }
}

/// The fixture replaces only an original repository input. The mounted AI
/// surface, context, lifecycle and source-scope implementation are production.
private struct AIRepositoryFixtureView: View {
    let fixture: AIRepositoryFixture

    var body: some View {
        TorahInspectorAISurface(
            capability: TorahInspectorAICapability(
                id: "same-original-host",
                onContextRetired: { fixture.didRetire($0) }
            ) { context in
                AIRepositoryCapture(context: context, fixture: fixture)
            },
            focus: fixture.focus,
            repository: fixture.repository,
            theme: TorahInspectorConfiguration.legacy.theme,
            selectedTool: Binding(
                get: { fixture.selectedTool },
                set: { fixture.selectedTool = $0 }
            )
        )
        .environment(\.scenePhase, .active)
        .environment(\.torahInspectorNavigationScope, TorahInspectorNavigationScope(
            lifetime: fixture.lifetime,
            isCurrent: { $0 == fixture.focus }
        ))
        .accessibilityValue(String(fixture.redraw))
        .frame(width: 640, height: 600)
    }
}

@MainActor
private final class AIRepositoryNativeHost {
    let fixture = AIRepositoryFixture()
    let view: NSHostingView<AIRepositoryFixtureView>
    let window: NSWindow

    init() {
        _ = NSApplication.shared
        view = NSHostingView(rootView: AIRepositoryFixtureView(fixture: fixture))
        window = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 640, height: 600),
            styleMask: [.titled, .nonactivatingPanel], backing: .buffered, defer: false
        )
        window.isReleasedWhenClosed = false
        window.contentView = view
        window.orderBack(nil)
        view.layoutSubtreeIfNeeded()
    }

    func close() {
        window.orderOut(nil)
        window.contentView = nil
    }

    func settle() async throws {
        for _ in 0..<12 {
            view.layoutSubtreeIfNeeded()
            try await Task.sleep(for: .milliseconds(20))
        }
    }

    func initialContext() async throws -> TorahInspectorAIContext {
        for _ in 0..<100 {
            view.layoutSubtreeIfNeeded()
            if let value = fixture.contexts.last { return value }
            try await Task.sleep(for: .milliseconds(20))
        }
        throw AITestFailure.notMounted
    }
}

private enum AITestFailure: Error { case notMounted }

@MainActor
@Suite("Original mounted Inspector AI repository ownership", .serialized)
struct AIContextHostTests {
    @Test func replacementRetiresPreviousRepositoryWithoutChangingSourceOrHostID() async throws {
        let host = AIRepositoryNativeHost()
        defer { host.close() }
        let originalRepository = host.fixture.repository
        let first = try await host.initialContext()
        #expect(first.repository === originalRepository)
        try first.validate()

        let replacement = TorahInspectorRepository(textFetcher: { _, _ in throw TorahError.noText })
        host.fixture.repository = replacement
        try await host.settle()
        let second = try #require(host.fixture.contexts.last)
        #expect(second.id != first.id)
        #expect(second.repository === replacement)
        #expect(second.focus == first.focus)
        #expect(!first.isCurrent)
        #expect(throws: TorahInspectorAIContextError.inactive) { try first.validate() }
        #expect(host.fixture.retired.filter { $0 == first.id }.count == 1)
        try second.validate()

        host.fixture.repository = originalRepository
        try await host.settle()
        let returned = try #require(host.fixture.contexts.last)
        #expect(returned.repository === originalRepository)
        #expect(returned.id != first.id)
        #expect(returned.id != second.id)
        #expect(!first.isCurrent)
        #expect(!second.isCurrent)
        #expect(host.fixture.retired.filter { $0 == second.id }.count == 1)
        try returned.validate()
    }

    @Test func ordinaryRedrawPreservesTheCurrentRepositoryContext() async throws {
        let host = AIRepositoryNativeHost()
        defer { host.close() }
        let first = try await host.initialContext()
        host.fixture.redraw += 1
        try await host.settle()
        let current = try #require(host.fixture.contexts.last)
        #expect(current.id == first.id)
        #expect(current.repository === host.fixture.repository)
        #expect(host.fixture.retired.isEmpty)
        try first.validate()
    }
}
#endif
