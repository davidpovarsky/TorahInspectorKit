import SwiftUI
import TorahInspectorCore

private struct TorahSelectorScrollInfo: Equatable {
    let offset: CGFloat
    let contentHeight: CGFloat
    let viewportHeight: CGFloat
}

let torahSelectorScrollCoordinateSpace = "torah-inspector-tool-scroll"

struct TorahSelectorFallbackContentInfo: Equatable, Sendable {
    let offset: CGFloat
    let contentHeight: CGFloat

    static let zero = Self(offset: 0, contentHeight: 0)
}

struct TorahSelectorFallbackContentPreferenceKey: PreferenceKey {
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

struct TorahSelectorScrollObserver: ViewModifier {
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
