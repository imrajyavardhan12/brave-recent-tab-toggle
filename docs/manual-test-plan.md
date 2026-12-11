# Manual Test Plan

Run `make test` before these checks. Run it in Brave Stable and in Helium. Use disposable profiles when practical.

## Installation

1. Run `./scripts/install.sh` without administrator privileges.
2. Load `extension/` from `brave://extensions` (Brave) or `chrome://extensions` (Helium).
3. Confirm the extension ID is `edcgmlcjhdpdanpfhgcnbkeppbaijbmd`.
4. Run `./scripts/doctor.sh` and confirm every check passes.
5. Open the popup and confirm helper **Connected** and shortcut **active**.

## Core toggle

1. Activate tabs A → B → C.
2. Press Control–grave; confirm B is active.
3. Press it again; confirm C is active.
4. Trigger rapid repeated presses; confirm each press alternates once.

## Lifecycle cases

- Quit and reopen the browser; without opening the extension popup, confirm the first Control–grave press toggles immediately.
- Close B after A → B → C; from C, confirm the toggle activates A.
- With one tab, confirm the shortcut is a silent no-op.
- Confirm pinned, grouped, collapsed-group, and discarded tabs remain eligible.
- Restart the browser with restored tabs and confirm toggling follows Chromium’s retained activation metadata.

## Window and profile boundaries

- Open two windows; confirm each window maintains its own previous tab.
- Focus DevTools; confirm the shortcut does not change a normal tab.
- Open windows from two profiles; confirm only the profile owning the focused window changes.
- Switch to another application; confirm Control–grave is not consumed by the helper.

## Browser boundaries

- Open Brave and Helium together, each with the extension loaded and two tabs.
- With Brave in front, press Control–grave; confirm only Brave changes. Repeat with Helium in front.
- Switch directly between the two browsers; confirm the popup in each still reports the shortcut **active**.
- Quit the browser whose helper started first; confirm the shortcut keeps working in the other.
- Remove the extension from Helium only; with Helium in front, confirm Control–grave reaches the page (for example, the terminal toggle at vscode.dev).

## Diagnostics and fallback

- Remove the compatibility native manifest, confirm disconnection, restore it, then reopen the popup and confirm reconnection without reloading the extension.
- Assign a supported key at `chrome://extensions/shortcuts` and confirm it still toggles without the helper.
- Use **Test toggle** and confirm success/no-previous-tab feedback.

## Uninstallation

1. Run `./scripts/uninstall.sh`.
2. Confirm the helper binary and native manifest are removed.
3. Remove the extension from each browser.
4. Confirm Control–grave remains available to the browsers and other applications.
