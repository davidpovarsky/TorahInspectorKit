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

    func save(
        selection: TorahInspectorSelection,
        sections: [TorahTextDocument],
        viewport: TorahReaderViewport
    ) {
        snapshots[selection.id] = Snapshot(sections: sections, viewport: viewport)
    }
}
