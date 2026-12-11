import SwiftUI
import TorahInspectorCore

struct TorahRelatedDocumentRow: View {
    let document: TorahRelatedDocument
    let selection: TorahInspectorSelection
    let theme: TorahInspectorTheme
    let actions: TorahInspectorHostActions
    let didChange: TorahInspectorHostActions.NotesDidChange

    @Environment(\.locale) private var locale

    var body: some View {
        Button { actions.onOpenRelatedDocument?(document) } label: {
            HStack(alignment: .top, spacing: 10) {
                if let emoji = document.iconEmoji, !emoji.isEmpty {
                    Text(emoji).accessibilityHidden(true)
                } else {
                    Image(systemName: document.iconName ?? (document.kind == .note ? "note.text" : "doc.text"))
                        .accessibilityHidden(true)
                }
                VStack(alignment: .leading, spacing: 4) {
                    theme.text(document.title, role: .body)
                        .lineLimit(2)
                        .accessibilityLabel(Text(verbatim: document.title))
                    if let snippet = document.snippet, !snippet.isEmpty {
                        theme.text(snippet, role: .caption)
                            .foregroundStyle(theme.secondaryText).lineLimit(2)
                    }
                    if let date = document.updatedAt {
                        Text(date, style: .date).font(.caption)
                            .foregroundStyle(theme.secondaryText)
                    }
                }
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(13)
            .background(theme.elevatedSurface)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("torah-inspector-related-row-\(document.id)")
        .disabled(actions.onOpenRelatedDocument == nil)
        .contextMenu {
            if document.canUnlink, let onUnlink = actions.onUnlinkRelatedDocument {
                Button(role: .destructive) {
                    onUnlink(document, selection, didChange)
                } label: {
                    Label(TorahStrings.text("Unlink source", locale: locale), systemImage: "link.badge.minus")
                }
                .accessibilityIdentifier("torah-inspector-related-unlink-\(document.id)")
            }
        }
    }
}
