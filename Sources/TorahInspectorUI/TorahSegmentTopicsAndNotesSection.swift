import Foundation
import SwiftUI
import TorahInspectorCore

extension TorahSegmentDetailView {
    @ViewBuilder
    var topicsContent: some View {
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
                            .background(Color.torahSecondarySystemBackground)
                            .clipShape(Capsule())
                    }
                }
            }
            .padding(.top, 4)
        }
    }

    @ViewBuilder
    var notesContent: some View {
        if let onAddNote = actions.onAddNote {
            Button {
                navigationLifetime.identityWillChange()
                onAddNote(selection, notesDidChange)
            } label: {
                Label(TorahStrings.text("Add Note", locale: locale), systemImage: "plus")
                    .font(.body.weight(.medium))
                    .padding(.horizontal, 18)
                    .padding(.vertical, 14)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.capsule)
            .tint(.accentColor)
            .accessibilityIdentifier("torah-inspector-add-note")
        }

        if loadingNotes {
            loadingRow
        } else if let notesError {
            retryCard(notesError, allowsRetry: notesAllowsRetry) { notesDidChange() }
        } else if notes.isEmpty {
            emptyRow(TorahStrings.text("No notes", locale: locale))
        } else {
            VStack(spacing: 0) {
                ForEach(notes) { note in
                    Button {
                        navigationLifetime.identityWillChange()
                        actions.onOpenNote?(note, selection, notesDidChange)
                    } label: {
                        TorahInspectorNoteRow(note: note)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("torah-inspector-note-\(note.id)")
                    .id(TorahInspectorNavigationAnchor.note(id: note.id))
                    .background { originalNavigationWitness(.note(id: note.id)) }
                    .accessibilityLabel(note.note)
                    .contextMenu {
                        if actions.canDeleteNote(note) {
                            Button(role: .destructive) {
                                guard actions.canDeleteNote(note) else { return }
                                navigationLifetime.identityWillChange()
                                actions.performNoteDeletion(note, selection: selection, didChange: notesDidChange)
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
                        Divider().opacity(0.35)
                    }
                }
            }
            .background(Color.torahSecondarySystemBackground)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
    }
}
