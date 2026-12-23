import Foundation
import SwiftUI
import Testing
import TorahInspectorCore
@testable import TorahInspectorUI

#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

@Suite("Host components in the study cards, notes and in-panel details")
@MainActor
struct TorahInspectorStudyThemeTests {
    @Test func toneColorsReachTheTextComponent() {
        let recorder = Recorder()
        let theme = makeTheme(recorder.components)
        _ = theme.text("a", style: .action, tone: .smallAccent, systemFont: .footnote)
        _ = theme.text("b", style: .rowTitle, tone: .onAccent, systemFont: .footnote)
        _ = theme.text("c", style: .caption, tone: .quote, systemFont: .footnote)
        #expect(recorder.texts.map(\.color) == [.blue, .white, .green])
        #expect(recorder.texts.map(\.style) == [.action, .rowTitle, .caption])
    }

    /// These views drew system fonts before host components existed, and a
    /// theme with only colors and a renderer must not change their sizes.
    @Test func studyTextKeepsItsSystemFontWithoutATextComponent() {
        var roles: [TorahInspectorTextRole] = []
        let theme = makeTheme(TorahInspectorComponents()) { roles.append($0) }
        _ = theme.text("a", style: .caption, tone: .secondary, systemFont: .footnote)
        #expect(roles.isEmpty)
    }

    @Test func linkShelvesUseHostRowsAndText() async {
        let recorder = Recorder()
        let window = host(detail(.links, recorder, links: [
            link("Exodus 1:1", book: "Exodus"), link("Exodus 2:1", book: "Exodus"),
            link("Berakhot 2a", book: "Berakhot", category: .talmud)
        ]))
        #expect(await eventually {
            recorder.kinds.filter { $0 == .source }.count >= 3 && recorder.styles(of: "Tanakh").contains(.heading)
        })
        // A shelf title, a book title over its places, and a single source.
        #expect(recorder.styles(of: "Exodus").contains(.rowTitle))
        #expect(recorder.styles(of: "Berakhot 2a").contains(.rowTitle))
        #expect(recorder.texts.contains { $0.value.contains("Words of Berakhot 2a") && $0.color == .green })
        // The shortcut row marks the current shelf on the accent color.
        #expect(recorder.texts.contains { $0.value == "Tanakh 2" && $0.color == .white })
        #expect(recorder.texts.contains { $0.value == "Talmud 1" && $0.color == .red })
        #expect(recorder.icons.contains(.expand))
        withExtendedLifetime(window) {}
    }

    @Test func openCommentatorUsesHostRowsAndButtons() async {
        let recorder = Recorder()
        var panel: TorahInspectorOriginalPanel?
        var opened: [TorahInspectorSelection] = []
        var pushed: [TorahInspectorRoute] = []
        let lifetime = TorahInspectorNavigationLifetime()
        let sources = [
            link("Rashi on Genesis 1:1:1", book: "Rashi", category: .commentary, kind: .commentary),
            link("Rashi on Genesis 1:1:2", book: "Rashi", category: .commentary, kind: .commentary)
        ]
        let view = detail(.commentaries, recorder, links: sources,
                          actions: TorahInspectorHostActions(onOpenInNewTab: { opened.append($0) }))
            .environment(\.torahInspectorNavigationHooks, TorahInspectorNavigationHooks(
                panel: { panel = $0; return AnyView(Color.clear) },
                witness: { _, _ in AnyView(Color.clear) }
            ))
            .environment(\.torahInspectorNavigationScope,
                         TorahInspectorNavigationScope(lifetime: lifetime) { _ in true })
            .environment(\.torahInspectorPush, TorahInspectorDrillDown(owner: UUID()) { pushed.append($0) })
        let window = host(view)
        #expect(await eventually { recorder.kinds.contains(.commentaryGroup) })
        #expect(!recorder.containers.contains { $0.isNested })

        let group = TorahRelationshipGroups(sources: sources).commentaryGroups.first
        panel?.expandGroup(group?.id ?? "")
        #expect(await eventually { recorder.buttons["Details"] != nil && recorder.buttons["Try Again"] != nil })
        #expect(recorder.containers.contains { $0.kind == .source && $0.isNested })
        #expect(recorder.icons.contains(.collapse))

        recorder.buttons["Open in Tab"]?()
        #expect(opened.map(\.canonicalRef) == ["Rashi on Genesis 1:1:1"])
        recorder.buttons["Details"]?()
        guard case .source(let selection)? = pushed.first else {
            Issue.record("Details opened nothing")
            return
        }
        #expect(selection.canonicalRef == "Rashi on Genesis 1:1:1")
        withExtendedLifetime(window) {}
    }

    @Test func emptyAndFailedStudyListsUseHostTextAndButtons() async {
        let empty = Recorder()
        let emptyWindow = host(detail(.commentaries, empty, links: []))
        #expect(await eventually { empty.styles(of: "No commentaries for this passage").contains(.emptyTitle) })
        #expect(empty.icons.contains(.reference))

        let failed = Recorder()
        let failedWindow = host(detail(.links, failed, links: nil))
        #expect(await eventually { failed.buttons["Try Again"] != nil })
        #expect(failed.styles(of: "Could not load the sources").contains(.emptyTitle))
        #expect(failed.icons.contains(.warning))
        withExtendedLifetime((emptyWindow, failedWindow)) {}
    }

    @Test func noteRowsUseHostContainersAndText() async {
        let recorder = Recorder()
        let window = host(detail(.notes, recorder, links: []))
        #expect(await eventually { recorder.kinds.contains(.note) })
        #expect(recorder.texts.contains { $0.value == "Quoted" && $0.color == .green })
        #expect(recorder.styles(of: "My note").contains(.sourceBody))
        withExtendedLifetime(window) {}
    }

    @Test func backRowUsesHostText() {
        let recorder = Recorder()
        let back = TorahInspectorPanelBack(owner: UUID(), title: "Exodus 1:1") {}
        let window = host(TorahInspectorPanelBackRow(theme: makeTheme(recorder.components))
            .environment(\.torahInspectorPanelBack, back))
        #expect(recorder.styles(of: "Exodus 1:1").contains(.heading))
        withExtendedLifetime(window) {}
    }

    // MARK: - Fixtures

    /// Records what the views ask a host to draw.
    @MainActor
    private final class Recorder {
        var texts: [TorahInspectorTextContext] = []
        var icons: Set<TorahInspectorIcon> = []
        var containers: [(kind: TorahInspectorContainerContext.Kind, isNested: Bool)] = []
        var buttons: [String: @MainActor () -> Void] = [:]
        var kinds: [TorahInspectorContainerContext.Kind] { containers.map(\.kind) }

        func styles(of value: String) -> Set<TorahInspectorTextStyle> {
            Set(texts.filter { $0.value == value }.map(\.style))
        }

        var components: TorahInspectorComponents {
            TorahInspectorComponents(
                text: { self.texts.append($0); return AnyView(Text($0.value)) },
                icon: { self.icons.insert($0); return nil },
                button: { self.buttons[$0.title] = $0.action; return AnyView(Text($0.title)) },
                container: { self.containers.append(($0.kind, $0.isNested)); return $0.content }
            )
        }
    }

    private func makeTheme(
        _ components: TorahInspectorComponents,
        onText: @escaping (TorahInspectorTextRole) -> Void = { _ in }
    ) -> TorahInspectorTheme {
        TorahInspectorTheme(
            primaryText: .red, secondaryText: .green, accent: .blue,
            background: .white, elevatedSurface: .white, divider: .black,
            components: components
        ) { value, role in
            onText(role)
            return AnyView(Text(value))
        }
    }

    private func link(
        _ reference: String, book: String,
        category: TorahSourceCategory = .tanakh, kind: TorahRelationshipKind = .link
    ) -> TorahLinkedSource {
        TorahLinkedSource(
            sourceRef: reference, category: "", type: "", collectiveTitle: book,
            englishText: "Words of \(reference)", canonicalBookID: book,
            relationshipKind: kind, semanticCategory: category
        )
    }

    /// Nil links make the links request fail.
    private func detail(
        _ tool: TorahStudyToolID, _ recorder: Recorder, links: [TorahLinkedSource]?,
        actions: TorahInspectorHostActions = TorahInspectorHostActions()
    ) -> some View {
        TorahSegmentDetailView(
            focus: TorahInspectorFocus(
                segment: TorahTextSegment(canonicalRef: "Genesis 1:1", text: "Text", ordinal: 1),
                providerID: "sefaria"
            ),
            repository: TorahInspectorRepository(
                textFetcher: { _, _ in throw TorahError.noText },
                linksFetcher: { _, _ in
                    guard let links else { throw TorahError.noText }
                    return links
                },
                notesFetcher: { _ in [TorahInspectorNote(id: "n", selectedText: "Quoted", note: "My note")] }
            ),
            selectedTool: .constant(tool),
            chrome: .embeddedSheet,
            configuration: TorahInspectorConfiguration(theme: makeTheme(recorder.components)),
            actions: actions
        )
        .environment(\.locale, Locale(identifier: "en"))
    }

    /// The views load in tasks of their own, so their result is awaited here.
    private func eventually(_ condition: () -> Bool) async -> Bool {
        let deadline = ContinuousClock.now + .seconds(60)
        while !condition() {
            guard ContinuousClock.now < deadline else { return false }
            try? await Task.sleep(for: .milliseconds(20))
        }
        return true
    }

    /// Lays the view out in a real window, so lazy content is built as well.
    private func host<Content: View>(_ view: Content) -> AnyObject {
        let frame = CGRect(x: 0, y: 0, width: 400, height: 900)
        #if canImport(UIKit)
        let window = UIWindow(frame: frame)
        window.rootViewController = UIHostingController(rootView: view)
        window.isHidden = false
        window.layoutIfNeeded()
        #elseif canImport(AppKit)
        let window = NSWindow(contentRect: frame, styleMask: .borderless, backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = NSHostingView(rootView: view)
        window.layoutIfNeeded()
        window.contentView?.layoutSubtreeIfNeeded()
        #endif
        return window
    }
}
