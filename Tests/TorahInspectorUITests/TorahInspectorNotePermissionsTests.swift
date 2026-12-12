import Testing
import TorahInspectorCore
@testable import TorahInspectorUI

@Suite("Per-note destructive action permissions")
struct TorahInspectorNotePermissionsTests {
    private let selection = TorahInspectorSelection(
        providerID: "sefaria",
        canonicalRef: "Genesis 1:1"
    )

    @Test(arguments: [false, true])
    func mixedRowsDispatchOnlyTheirPermittedHostAction(unlinksSource: Bool) {
        let readOnly = TorahInspectorNote(
            id: "read-only", selectedText: "בְּרֵאשִׁית", note: "הערה שמורה",
            tag: "מקור", canDelete: false
        )
        let writable = TorahInspectorNote(
            id: "writable", selectedText: "בְּרֵאשִׁית", note: "הערה לעריכה",
            tag: "מקור", canDelete: true
        )
        let notes = [readOnly, writable]
        var invoked: [TorahInspectorNote] = []
        var selections: [TorahInspectorSelection] = []
        var changes = 0
        let actions = TorahInspectorHostActions(
            onDeleteNote: { note, selection, changed in
                invoked.append(note)
                selections.append(selection)
                changed()
            },
            noteActionUnlinksSource: unlinksSource
        )

        #expect(notes.filter { actions.canDeleteNote($0) }.map(\.id) == ["writable"])
        #expect(!actions.performNoteDeletion(readOnly, selection: selection) { changes += 1 })
        #expect(actions.performNoteDeletion(writable, selection: selection) { changes += 1 })
        #expect(invoked == [writable])
        #expect(selections == [selection])
        #expect(changes == 1)
        #expect(notes == [readOnly, writable])
        #expect(readOnly.selectedText == "בְּרֵאשִׁית")
        #expect(readOnly.note == "הערה שמורה")
    }

    @Test(arguments: [false, true])
    func absentHostCallbackNeverOffersOrDispatchesDeletion(canDelete: Bool) {
        let note = TorahInspectorNote(
            id: "note", selectedText: "Source", note: "Body", canDelete: canDelete
        )
        let actions = TorahInspectorHostActions()
        var changes = 0

        #expect(!actions.canDeleteNote(note))
        #expect(!actions.performNoteDeletion(note, selection: selection) { changes += 1 })
        #expect(changes == 0)
    }

    @Test func callbackRetirementAfterPresentationIsCheckedAtDispatch() {
        let note = TorahInspectorNote(
            id: "note", selectedText: "Source", note: "Body", canDelete: true
        )
        var invocations = 0
        var actions = TorahInspectorHostActions(
            onDeleteNote: { _, _, changed in invocations += 1; changed() }
        )
        #expect(actions.canDeleteNote(note))
        actions.onDeleteNote = nil

        #expect(!actions.canDeleteNote(note))
        #expect(!actions.performNoteDeletion(note, selection: selection) { invocations += 100 })
        #expect(invocations == 0)
    }

    @Test func refreshedReadOnlyCapabilityPreservesIdentityAndBlocksDispatch() {
        let writable = TorahInspectorNote(
            id: "same-note", selectedText: "Source", note: "Body", tag: "Tag", canDelete: true
        )
        let readOnly = TorahInspectorNote(
            id: writable.id, selectedText: writable.selectedText, note: writable.note,
            tag: writable.tag, canDelete: false
        )
        var invocations = 0
        let actions = TorahInspectorHostActions(
            onDeleteNote: { _, _, _ in invocations += 1 }
        )

        #expect(writable.id == readOnly.id)
        #expect(writable != readOnly)
        #expect(Set([writable, readOnly]).count == 2)
        #expect(actions.canDeleteNote(writable))
        #expect(!actions.canDeleteNote(readOnly))
        #expect(!actions.performNoteDeletion(readOnly, selection: selection) {})
        #expect(invocations == 0)
    }

    @Test func originalInitializerFunctionAndCallbackBehaviorRemainAvailable() {
        let initialize: (String, String, String, String?) -> TorahInspectorNote = TorahInspectorNote.init
        let note = initialize("legacy", "Source", "Body", "Tag")
        var received: TorahInspectorNote?
        var changed = false
        let actions = TorahInspectorHostActions(onDeleteNote: { value, _, didChange in
            received = value
            didChange()
        })

        #expect(note.canDelete)
        #expect(actions.canDeleteNote(note))
        #expect(actions.performNoteDeletion(note, selection: selection) { changed = true })
        #expect(received == note)
        #expect(changed)
    }
}
