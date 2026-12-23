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

@Suite("Inspector theme and optional host components")
@MainActor
struct TorahInspectorThemeComponentsTests {
    @Test func nativeThemeKeepsItsColorsAndHasNoHostComponents() {
        let theme = TorahInspectorTheme.native
        #expect(theme.primaryText == .primary)
        #expect(theme.secondaryText == .secondary)
        #expect(theme.accent == .accentColor)
        #expect(theme.background == .torahSystemBackground)
        #expect(theme.elevatedSurface == .torahSecondarySystemBackground)
        #expect(theme.divider == TorahInspectorTheme.nativeDivider)
        #expect(theme.usesSystemText)
        #expect(theme.components.text == nil)
        #expect(theme.components.icon == nil)
        #expect(theme.components.toolTabs == nil)
        #expect(theme.components.button == nil)
        #expect(theme.components.container == nil)
        #expect(theme.components.searchField == nil)
        #expect(TorahInspectorConfiguration.legacy.theme.usesSystemText)
    }

    @Test func nativeMetricsAreTheOnesEachCallSiteAsksFor() {
        let theme = TorahInspectorTheme.native
        #expect(theme.rowSpacing(14) == 14)
        #expect(theme.looseRowPadding(14) == 0)
        #expect(theme.contentInsets(14) == EdgeInsets(top: 14, leading: 14, bottom: 14, trailing: 14))
    }

    @Test func nativeTypographyIsUnchanged() {
        let expected: [TorahInspectorTextStyle: Font] = [
            .panelTitle: .title3.weight(.semibold),
            .heading: .headline,
            .rowTitle: .subheadline.weight(.semibold),
            .body: .body,
            .sourceBody: .system(size: 18),
            .expandedSource: .body,
            .commentary: .system(size: 15),
            .message: .subheadline,
            .notice: .callout,
            .caption: .caption,
            .captionStrong: .caption.weight(.semibold),
            .footnote: .caption2,
            .footnoteStrong: .caption2.weight(.semibold),
            .button: .body.weight(.medium)
        ]
        for style in TorahInspectorTextStyle.allCases {
            #expect(style.nativeFont == expected[style])
        }
    }

    @Test func nativeSymbolsAreUnchanged() {
        #expect(TorahInspectorIcon.reference.systemName == "book.closed")
        #expect(TorahInspectorIcon.fullSource.systemName == "book.closed")
        #expect(TorahInspectorIcon.topic.systemName == "tag")
        #expect(TorahInspectorIcon.close.systemName == "xmark")
        #expect(TorahInspectorIcon.search.systemName == "magnifyingglass")
        #expect(TorahInspectorIcon.expand.systemName == "chevron.down")
        #expect(TorahInspectorIcon.collapse.systemName == "chevron.up")
        #expect(TorahInspectorIcon.add.systemName == "plus")
        #expect(TorahInspectorIcon.document(document(iconName: nil)).systemName == "doc.text")
        #expect(TorahInspectorIcon.document(document(iconName: "star")).systemName == "star")
    }

    @Test func themeWithoutTextComponentRendersEveryStyleThroughItsOwnRenderer() {
        var roles: [TorahInspectorTextRole] = []
        let theme = makeTheme(TorahInspectorComponents()) { roles.append($0) }
        for style in TorahInspectorTextStyle.allCases { _ = theme.text("text", style: style) }
        #expect(roles == TorahInspectorTextStyle.allCases.map(\.role))
    }

    @Test func textComponentReceivesTheColorOfItsTone() {
        var contexts: [TorahInspectorTextContext] = []
        var components = TorahInspectorComponents()
        components.text = { contexts.append($0); return AnyView(Text($0.value)) }
        let theme = makeTheme(components)
        _ = theme.text("a", style: .rowTitle)
        _ = theme.text("b", style: .caption, tone: .secondary)
        _ = theme.text("c", style: .action, tone: .action)
        #expect(contexts.map(\.value) == ["a", "b", "c"])
        #expect(contexts.map(\.style) == [.rowTitle, .caption, .action])
        #expect(contexts.map(\.color) == [.red, .green, .blue])
    }

    @Test func containerReceivesStateAndTighterRowsKeepNoticesApart() {
        var contexts: [TorahInspectorContainerContext] = []
        var components = TorahInspectorComponents(rowSpacing: 0)
        components.container = { contexts.append($0); return $0.content }
        let theme = makeTheme(components)
        _ = theme.container(.source, isHighlighted: true, isNested: true, padding: 13, cornerRadius: 14) { Text("row") }
        #expect(contexts.count == 1)
        #expect(contexts.first?.kind == .source)
        #expect(contexts.first?.isHighlighted == true)
        #expect(contexts.first?.isNested == true)
        #expect(theme.looseRowPadding(14) == 7)
    }

    @Test func detailViewDrawsHostTabsAndPrimaryButton() {
        var tabs: TorahInspectorToolTabsContext?
        var buttons: [TorahInspectorButtonContext] = []
        var icons: Set<TorahInspectorIcon> = []
        var selected = TorahStudyToolID.notes
        var addNoteCalls = 0
        let components = TorahInspectorComponents(
            icon: { icons.insert($0); return nil },
            toolTabs: { tabs = $0; return AnyView(Color.clear.frame(height: 40)) },
            button: { buttons.append($0); return AnyView(Color.clear.frame(height: 40)) }
        )
        host(TorahSegmentDetailView(
            focus: focus,
            repository: repository,
            selectedTool: Binding(get: { selected }, set: { selected = $0 }),
            chrome: .embeddedSheet,
            configuration: TorahInspectorConfiguration(theme: makeTheme(components)),
            actions: TorahInspectorHostActions(onAddNote: { _, _ in addNoteCalls += 1 })
        ))

        #expect(tabs?.items.map(\.id) == [.commentaries, .links, .notes])
        tabs?.selection.wrappedValue = .links
        #expect(selected == .links)

        let add = buttons.first { $0.prominence == .primary }
        #expect(add?.icon == .add)
        add?.action()
        #expect(addNoteCalls == 1)
    }

    // MARK: - Fixtures

    private var focus: TorahInspectorFocus {
        TorahInspectorFocus(
            segment: TorahTextSegment(canonicalRef: "Genesis 1:1", text: "Text", ordinal: 1),
            providerID: "sefaria"
        )
    }

    private var repository: TorahInspectorRepository {
        TorahInspectorRepository(
            textFetcher: { _, _ in throw TorahError.noText },
            linksFetcher: { _, _ in [] }
        )
    }

    private func document(iconName: String?) -> TorahRelatedDocument {
        TorahRelatedDocument(
            id: "id", spaceID: "space", objectID: "object", title: "Title",
            sourceReference: "Genesis 1:1", kind: .document, iconName: iconName
        )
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

    /// Lays the view out in a real window, so lazy content is built as well.
    private func host<Content: View>(_ view: Content) {
        let frame = CGRect(x: 0, y: 0, width: 400, height: 600)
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
    }
}
