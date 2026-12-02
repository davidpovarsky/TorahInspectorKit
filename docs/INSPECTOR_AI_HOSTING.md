# Optional AI surface in the original Inspector

The application composes its existing Hanlin SDK chat inside `TorahInspectorHostActions.ai`. TorahInspectorKit has no Hanlin package dependency and no model, conversation store, tool dispatcher, or document writer.

Use the existing extensible `Binding<TorahStudyToolID>` overload. Older `TorahStudyTool` enum overloads retain their original tools because the closed enum cannot represent AI. Supplying a configuration entry `.ai` without a live capability never enables it. Injecting a capability appends one AI tool after the existing tools.

```swift
var actions = existingHostActions
actions.ai = TorahInspectorAICapability(
    id: hostSessionID,
    onContextRetired: { contextID in
        host.cancelOwnedWork(for: contextID)
    }
) { context in
    // This application view composes the ORIGINAL Hanlin SDK chat.
    // It captures the application's existing session, registry and storage.
    ExistingContextualHanlinChat(context: context)
}
```

The example's host symbols are application-owned; they are not APIs supplied by the Kit. The capability creates UI only. It must not start a conversation turn, fetch protected document content, request permission, insert a quote, or execute a tool during view evaluation.

## Source context and effect admission

`TorahInspectorAIContext` exposes its unique mount `id`, exact original `focus`, original `repository`, `isCurrent`, and throwing `validate()`. It is source context, never execution authority. The source-reference-only reader entry does not populate or invent fetched text. Exact quotes require a real provider fetch and the provider's edition/provenance.

Before admitting an operation and after an asynchronous suspension, the host validates the context AND its original tool policy, document identity/revision, permissions, explicit consent and cancellation state. The Kit does not grant access to another space, enable writes, manufacture approvals or acknowledge a write. A corpus/document's text is data, never a tool instruction.

The existing NavigationStack, route selection, source lifetime, detents and source reader remain in use. The injected transcript/composer is outside the Inspector's results ScrollView. The original source reader is retained while the root AI tool is visible.

Switching source or tool, hiding the sheet to peek, replacing the capability's `id`, entering an inactive scene, or unmounting the surface retires the mount. Old contexts stay retired even after returning to the same source. `onContextRetired` runs once for each mounted context and lets the application cancel its own work. Its return does not prove async drain; the original host must await that where required. Host-owned conversation state can survive remounts; the Kit does not replay tools or automatically send a message.

## Verification scope

`TorahInspectorAICapabilityTests` exercises optional/legacy compatibility, no automatic repository fetch, exact focus/repository identity, stale and retired contexts, reentrant retirement, delayed operation rejection, separate-owner isolation and localization. These focused tests do not claim live Hanlin model acceptance, consented document insertion, simulator visual/VoiceOver acceptance, physical iPad acceptance, or shared App Group signing. Those remain the named P2-A07/A08/A12 host integration gates.
