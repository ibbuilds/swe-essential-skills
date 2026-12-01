# Accessibility (WCAG 2.2 AA)

Target the rules that fail most often. Automation (axe, Lighthouse) catches a minority of real issues, roughly a third to a half. A Lighthouse accessibility score of 100 only means its sampled rules passed. So claim "no automated violations plus a keyboard pass", never "compliant".

## Native first

- Action is `<button type="button">`, navigation is `<a href>`. A `div` with `onclick` has no role, no focus and no Enter or Space. Inside a form, a button without `type="button"` submits.
- Use `<label for>` or a wrapping label for every control. A placeholder is not a label: it disappears on input and usually fails contrast.
- Use landmarks (`header`, `nav`, `main`), one `h1`, and headings in order. Use `ul` for lists and `th scope` for tables.
- ARIA adds names and states, never behavior. A custom widget must implement the matching WAI-ARIA Authoring Practices keyboard pattern, or use the native element instead.
- Names: icon-only controls need `aria-label` or visually hidden text, with the SVG marked `aria-hidden="true" focusable="false"`. The accessible name must contain the visible text (2.5.3). A toggle exposes state with `aria-pressed` or `aria-expanded`. Do not change the name and the state together, so the toggle isn't announced twice.

## Forms

- Error text is plain text next to the field. Wire it: `aria-invalid="true"` and `aria-describedby="hint-id error-id"`, keeping the hint in the list. `aria-describedby` takes an id list in reading order.
- After a failed submit, either move focus to an error summary (`tabindex="-1"`, heading, links to each field) or focus the first invalid field. Don't announce each error on every keystroke. Validate on blur or submit.
- Use `autocomplete` tokens (`name`, `email`, `new-password`, `current-password`, `one-time-code`) and the right `type`. This is 1.3.5 and it also drives password managers. Allow paste in password fields, and never require a puzzle or memory test to sign in (3.3.8, new in 2.2).
- Don't ask again for what the user already entered in the same flow (3.3.7, new in 2.2). Keep values after an error, except passwords.
- Prefer a submit that stays enabled and explains what is wrong over a disabled one. A disabled button can't be focused, so it hides why.
- Group radios and checkboxes in `fieldset` and `legend`. Mark required fields with text and `required`, not only a star or colour.

## Dialogs, menus, focus

- Prefer `<dialog>` with `showModal()`: it gives focus trapping, Escape, an inert background and focus return. A hand-built modal needs `role="dialog"`, `aria-modal="true"`, `aria-labelledby`, a trap, Escape, an inert background and focus restoration to the opener.
- On open, focus the first useful control, or the title or the least destructive button for a confirmation. On close, return focus to the trigger. If the trigger is gone (item deleted), focus the next item or the list heading.
- On a client-side route change, move focus to the new `h1` or `main` (`tabindex="-1"`) and update `document.title`. Never move focus on ordinary data updates.
- Focus must always be visible (2.4.7) and not hidden behind sticky headers or banners (2.4.11, new in 2.2). Set `scroll-padding-top` and test Tab through the page. Never use `outline: none` without a replacement of at least 3:1 contrast.
- Keep the tab order equal to visual order. Use `tabindex="0"` or `-1` only. A positive tabindex breaks order. Use roving tabindex for composite widgets (tabs, menus, grids).
- Dragging needs a single-pointer alternative (2.5.7). Pointer targets are at least 24x24 CSS px or spaced so (2.5.8).
- Hover or focus popovers must be dismissible, hoverable and persistent (1.4.13).

## Live regions

- The region must exist in the DOM before its text changes. Content present in the initial server HTML is often not announced.
- `role="status"` (polite) for saved, result counts and progress. `role="alert"` (assertive) for errors that block the user, used sparingly. Announce a summary ("12 results"), not each item.
- A toast that disappears in a few seconds is inaccessible to slow readers: make it persistent or reachable, and give the user time (2.2.1).

## Perception

- Contrast: 4.5:1 for text, 3:1 for large text (24 px, or 18.66 px bold), 3:1 for input borders, icons and focus rings (1.4.11). Check hover, disabled-looking and dark-mode states.
- Don't convey meaning by colour alone (1.4.1): add text or an icon.
- Reflow to 320 CSS px wide with no horizontal scroll (1.4.10). Resize to 200% (1.4.4). Don't clip text under user text-spacing (1.4.12). Don't block zoom with `maximum-scale`.
- Honor `prefers-reduced-motion`. Motion that auto-plays more than 5 s needs pause (2.2.2). No content flashes more than 3 times a second.
- Images carry meaningful `alt`, or `alt=""` when decorative. Video needs captions.
- Set `lang` on `html`. Page `title` says where you are.

## Verification path

1. Run axe or Lighthouse accessibility (Chrome DevTools MCP `lighthouse_audit`). Fix each flagged node.
2. Read the accessibility tree (`take_snapshot`): every control has a role and a name, the headings make an outline, error text is associated.
3. Keyboard only: Tab, Shift+Tab, Enter, Space, Escape, arrows in widgets. Check order, visible focus, no trap, and focus after open, close and submit.
4. Emulate 320 px wide, 200% zoom, `prefers-reduced-motion`, forced colors and dark mode.
5. Where the change is high-risk (forms, checkout, custom widgets) say a screen reader pass (NVDA with Firefox or Chrome, VoiceOver with Safari) was or wasn't done. Never imply one was done.
