import Observation
import TorahInspectorCore

@MainActor @Observable
public final class TorahReaderSessionState {
    struct Snapshot {
        let sections: [TorahTextDocument]
        let viewport: TorahReaderViewport
    }

    private var snapshots: [String: Snapshot] = [:]

    public init() {}

    func snapshot(for selection: TorahInspectorSelection, validatedSource: TorahSourceReference? = nil) -> Snapshot? {
        guard let snapshot = snapshots[selection.id] else { return nil }
        if selection.requiresExactSource {
            guard let validatedSource, snapshot.sections.allSatisfy({
                $0.resolvedSource?.hasSameEdition(as: validatedSource) == true
            }) else { return nil }
        }
        return snapshot
    }

    func viewportForPagination(for selection: TorahInspectorSelection,
                               mountedSections: [TorahTextDocument]) -> TorahReaderViewport? {
        // These rows have already been validated by the mounted reader. Opening
        // a reader still obtains a fresh witness from the original provider.
        if let viewport = snapshot(for: selection, validatedSource: mountedSections.first?.resolvedSource)?.viewport,
           viewport.isLoaded(in: mountedSections) {
            return viewport
        }
        guard let preferred = selection.preferredSegmentRef,
              let section = mountedSections.first(where: { section in
                  section.segments.contains {
                      selection.requiresExactSource
                          ? $0.id.utf8.elementsEqual(preferred.utf8)
                          : $0.id == preferred
                  }
              }) else {
            return nil
        }
        return TorahReaderViewport(
            providerID: selection.providerID,
            sectionReference: section.sectionRef,
            segmentReference: preferred,
            relativePosition: 0.18,
            loadedSectionReferences: mountedSections.map(\.sectionRef)
        )
    }

    func save(
        selection: TorahInspectorSelection,
        sections: [TorahTextDocument],
        viewport: TorahReaderViewport
    ) {
        snapshots[selection.id] = Snapshot(sections: sections, viewport: viewport)
    }
}

extension TorahReaderViewport {
    func isLoaded(in sections: [TorahTextDocument]) -> Bool {
        sections.contains { section in
            if section.resolvedSource != nil {
                return section.sectionRef.utf8.elementsEqual(sectionReference.utf8)
                    && section.segments.contains { $0.id.utf8.elementsEqual(segmentReference.utf8) }
            }
            return section.sectionRef == sectionReference
                && section.segments.contains { $0.id == segmentReference }
        }
    }
}
