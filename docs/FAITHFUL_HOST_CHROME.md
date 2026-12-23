# Optional Inspector chrome for the faithful iPad host

Owner request: 2026-11-04 Codex chat, executing `ChavrusaText_Faithful_UI_Rebuild_COMPLETE_PACKAGE_2026-11-04.zip`, `AGENT_EXECUTION_PROMPT.md` §3 Inspector and §4 stage 3. Base: `157676f511990756fa4cd8337c744903d4dc9ef6` (the consuming app's pin).

`TorahInspectorView` now accepts `presentationOptions`. Its defaults retain both visual headings and the original material, padding and border. The faithful ChavrusaText iPad host opts out of the redundant “Study Tools” and “Selected Segment” headings and the outer material wrapper. The selected text, reference, close action, tool picker, comments, links and notes remain the same views and callbacks. No new sheet, navigation manager, data storage or host-specific model is introduced.

This branch is a separate additive API change. It does not change other consumers or their pins. Source parsing alone is not runtime evidence; package CI and consuming-app screenshots are required before publishing the new app pin.

The existing manual package workflow uses the verified `xcode-27` runner for this branch. The first attempt on `macos-15` ended cancelled without a runner assignment or test steps (`41855537940`); that run provides no package verification. Workflow triggers are unchanged.

## Host design-system components (2026-12-23)

`TorahInspectorTheme.components` lets a host draw the inspector with its own design system: text, icons, tool tabs, buttons, row containers and the search field, plus row spacing and content insets. Every nil value keeps the native look; behaviour, gestures and accessibility identifiers stay in the package. `TorahInspectorTextStyle` is separate from `TorahInspectorTextRole` because hosts switch over the role exhaustively, so adding cases to it would break them. Text color is passed to the text component, rather than applied outside it, because a design-system label may set its own default color.

The study cards, shortcut row, notes tab and in-panel details (2026-12-24) use the same components. With a host container each link or commentator is its own row and the shared shelf surface is not drawn; an open commentator's sources arrive as nested `.source` rows. Those views map to existing text styles, container kinds and icons instead of new enum cases, because a new case breaks a host that switches exhaustively. Without a text component they keep their system fonts even in a custom theme, since the five coarse roles cannot express their sizes.
