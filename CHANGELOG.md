# Changelog

All notable changes follow [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) conventions. This project uses semantic versioning.

## [Unreleased]

## [0.3.0] - 2026-12-11

### Added

- Support Helium alongside Brave Stable. The helper arms Control–grave while either browser is in front with the extension loaded, the installer registers the native host for Helium, and doctor checks every installed supported browser. A supported browser without the extension keeps Control–grave for its own pages.

### Changed

- The fallback shortcut button opens `chrome://extensions/shortcuts`, which every supported browser accepts.
- After updating, quit and reopen every supported browser that is running: helpers from earlier releases cannot share the shortcut with Helium.

## [0.2.3] - 2026-10-26

### Fixed

- Rank a tab that lacks Chromium activation metadata as least recently active instead of letting it disrupt Previous Tab selection.
- Stop the diagnostics popup from briefly reporting a shortcut conflict when another profile's helper takes over the shortcut. Conflicts outside a takeover, including at startup, are still reported immediately.

### Changed

- Extension packaging includes only files tracked by git, stops when an extension directory contains untracked or ignored files (other than operating-system and editor droppings), and requires a git checkout.
- Manifest-referenced files are defined once and accept every Manifest V3 icon form; references outside the extension are rejected.

## [0.2.2] - 2026-10-25

### Fixed

- Keep a single hotkey leader when cleanup tools or an uninstall remove the coordination lock file while Brave is running.
- Detect a Control–grave shortcut reserved by another application by registering it exclusively.
- Warn during uninstallation when Brave is still running the removed helper.
- Stop idle native hosts from sending a status message to every profile each second, while still correcting a missed status update within five seconds.

### Removed

- The popup's Profile row, which always reported the focused profile once the popup took focus.

## [0.2.1] - 2026-08-01

### Fixed

- Wake the extension at browser startup so the exact shortcut works before the diagnostics popup is opened.

## [0.2.0] - 2026-07-29

### Fixed

- Use Chromium’s callback messaging contract across the declared Chromium 121+ range.
- Reconnect the native helper automatically and whenever diagnostics are opened.
- Surface native protocol write failures instead of silently discarding them.
- Register the native host in the compatibility directory scanned by current Brave macOS builds.
- Treat the action popup as belonging to its browser window when it temporarily owns focus.

### Added

- Atomic native-host installation and a full installation doctor.
- Deterministic extension archives with SHA-256 checksums.
- Formatting, workflow, shell, Python, manifest, and release quality gates.
- Automated, commit-pinned GitHub extension releases.
- Manifest V3 tab-toggle extension using Chromium activation metadata.
- Exact permission-free Control–grave shortcut through a Swift native helper.
- Focused-window and multi-profile safety gates.
- Diagnostics popup, test action, fallback shortcut support, and local help.
- Source install/uninstall scripts, extension packaging, automated tests, and CI.
- Architecture documentation, domain glossary, security policy, and ADRs.
