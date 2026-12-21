# Changelog

## 0.1.8 — Shared spaces and advanced reminders

- Public mode follows the likely viewer when several faces appear. Private mode adds a local alert with ignore and recheck actions.
- Advanced settings add a blink timer, optional blink estimates, head tilt, brightness guidance, bedtime reminders and outdoor check-ins.
- Calibration now uses five steady samples and allows small movements. Background protection checks for fresh camera readings after unlock.
- Settings are grouped by task. Optimization mode is opt-in and shows the analysis rate in Distance Lab.
- Face selection can be wrong, including for photos. Battery savings have not been established.

## 0.1.7 — Custom distance

- Save named camera calibrations and choose reminder timing. Switch protection profiles without reopening the preview.

## 0.1.6 — Context-aware protection

- Added Reading, Study, Work, and Gaming protection profiles with calmer warning cooldowns.
- Added on-device scene-light guidance and dim/bright status feedback.
- Added recovery hysteresis so a single close-phone episode does not repeatedly notify.
- Added same-signature local APK export guidance for live testing without uninstalling.

## 0.1.0 — GitHub test release

- Refined the welcome screen without changing the permission-slide flow.
- Added Focus Trail ball unlocks, score-based progression, and varied movement paths.
- Added offline local crash diagnostics with a clear action in Settings.
- Added unit tests for the 20-minute break reward rules.
- Added offline/privacy documentation, integrity notes, release checklist, MIT license, and CI checks.
- Removed network access from the merged app manifest.

This release is for developer and tester feedback. Play Store publication requires the gates in `RELEASE_CHECKLIST.md`.
