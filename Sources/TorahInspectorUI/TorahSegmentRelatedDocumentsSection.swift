import Foundation
import SwiftUI
import TorahInspectorCore

extension TorahSegmentDetailView {
    @ViewBuilder
    var relatedDocumentsContent: some View {
        if let onAddNote = actions.onAddNote {
            Button { onAddNote(selection, relatedDocumentsDidChange) } label: {
                Label(TorahStrings.text("Add note to source", locale: locale), systemImage: "plus")
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("torah-inspector-related-add-note")
        }
        if loadingRelatedDocuments {
            loadingRow
        } else {
            if let relatedDocumentsError {
                retryCard(relatedDocumentsError) { relatedDocumentsDidChange() }
            }
            if let snapshot = relatedDocuments {
                if relatedDocumentsError != nil {
                    relatedCoverageNotice("Showing previous results; refresh failed")
                }
                if case .loading = relatedDocumentsState {
                    ProgressView().accessibilityLabel(TorahStrings.text("Refreshing related documents", locale: locale))
                }
                if snapshot.coverage == .currentDocumentOnly {
                    relatedCoverageNotice("Space-wide backlinks are unavailable")
                } else if snapshot.coverage == .indexedDocumentsOnly {
                    relatedCoverageNotice("Indexed documents in this Space; results may be incomplete")
                } else if snapshot.coverage == .indexedTargetsOnly {
                    relatedCoverageNotice("Indexed documents and blocks in this Space; results may be incomplete")
                }
                ForEach(TorahInspectorPresentation.relatedLimitationKeys(snapshot.limitations), id: \.self) { key in
                    relatedCoverageNotice(key)
                }
                if snapshot.documents.isEmpty {
                    let partial = snapshot.coverage != .spaceWide || !snapshot.limitations.isEmpty
                    emptyRow(TorahStrings.text(partial ? "No matches in available results" : "No related documents", locale: locale))
                } else {
                    ForEach(snapshot.documents) { document in
                        TorahRelatedDocumentRow(
                            document: document,
                            selection: selection,
                            theme: configuration.theme,
                            actions: actions,
                            didChange: relatedDocumentsDidChange
                        )
                    }
                }
            }
        }
    }

    private func relatedCoverageNotice(_ key: String) -> some View {
        Label(TorahStrings.text(key, locale: locale), systemImage: "info.circle")
            .font(.caption).foregroundStyle(configuration.theme.secondaryText)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityIdentifier("torah-inspector-related-documents-unavailable")
    }
}
