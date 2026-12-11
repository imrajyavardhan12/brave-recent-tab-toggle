---
status: accepted
---

# Serve every supported browser from one hotkey leader

Recent Tab Toggle supports Brave Stable and Helium. Native hosts started by either browser share one coordination lock and one notification channel, and the elected leader registers Control–grave while a supported browser with a connected host is frontmost. Each host marks the browser that launched it present with a shared lock on a per-browser file; the leader probes that lock. Arming for every supported browser regardless was rejected: it would take Control–grave from a browser where the extension is not loaded, for example from a web editor in Helium that binds it, for a key press nothing would answer. We rejected per-browser coordination (a lock and channel for each browser): two leaders would both try to register the same system-wide hotkey, so whichever registered second would always report a conflict.

## Consequences

A Brave host may arm the shortcut for Helium and the reverse. Every host, in every browser, receives each shortcut event; the extension's focused-window check makes only the browser in front act, because a browser that is not the active application reports none of its windows as focused.

The supported browsers are listed in two places that must stay in step: bundle IDs in `HotKeyActivationController.supportedBrowserBundleIDs` and data directories and version probes in `BROWSERS` in `scripts/native_host.py`. Adding a browser means adding it to both, plus its native-host manifest location.

A helper from a release that predates this decision arms the shortcut only for Brave and does not mark its browser present. Until every browser has been restarted after an update, an old leader can leave Helium without the shortcut, and a new leader can leave Brave without it.
