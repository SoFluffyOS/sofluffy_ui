## Unreleased

- 📜 `DialogScrollArea`: the part of a dialog between its title and its buttons, which scrolls once it doesn't fit, with one scrollbar beside it. `ConfirmDialog` and `ContentDialog` use it, so a long message no longer runs under the buttons.
- 🍎 Menus look and work as on a Mac: the row under the pointer or the keys fills with the accent, with its corners nested in the card's, and a ✓ marks a `checked` entry. An entry with `children` opens a submenu beside itself when the pointer rests on it, on a tap, or with → (← goes back).
- 🍔 `MenuButton` and `MenuEntry`: an icon that opens a short menu under itself. With a `label` it is an outlined button, such as "More".
- 🖱️ A menu closes as you press outside it. It stayed open when the mouse moved a little before letting go.
- 🖱️ `ContextMenuRegion`: the same menu on a right-click or a long press, where the pointer is.
- ♿️ Screen readers and keyboards: `Tappable` takes a `semanticLabel` (its `tooltip` when left out) and says "button" for anything with a name; `SwitchToggle` says on or off, takes the focus and flips on Space or Enter; `Button` shows a focus ring; an off switch has an outline you can see on a light page.
- ♿️ Menus and choices: a `ContextMenuRegion`'s entries are the child's own actions to a screen reader, an open menu closes on its dismiss gesture and is walked with ↑ and ↓, `RadioIcon` and `CheckBox` say whether they are picked, and a `Tappable` nobody can press is no longer a stop for Tab.
- 🪟 `DialogNavigatorScope`: dialogs opened under it show in its navigator, not the root one, so an app with more than one window opens each dialog in the window it was asked from. `ConfirmDialog`, `ContentDialog`, the input, choice and search dialogs and the date pickers follow it.
- ⌨️ `InputText(kind:)`: `InputKind.search` and `InputKind.code` type the text as is, with no autocorrect or smart quotes and dashes, for a query, a glob or a file name. `code` has no suggestions either; `search` keeps them, because Android's keyboards need them to put Vietnamese (Telex) or Japanese letters together, and gives the keyboard a Search key, and `InputTextDialog.show(kind:)` passes it on.
- 🪟 Dialogs have corners of 16 (`DialogCard.radius`), and 24 around their content on desktop.

## 1.0.0

- 🦊 Initial release.
