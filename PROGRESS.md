# Cortado mouse jiggler

- Forked Cortado at `51a4554`. The baseline universal standalone build passed.
- Ported AlwaysJiggle `03f3029` Swift HID event posting and idle sampling under MIT. Kept the bundle ID, sleep timer, and power assertions intact.
- Added independent jiggler controls, persisted interval/distance/duration, Accessibility handling, activity and lock gating, and bundled attribution.
- Moved the Mouse Jiggling toggle to the main menu. Session settings stay in a submenu.
- Toggle stays on while waiting for Accessibility and opens System Settings when needed. New defaults are 15 seconds, 5 points, and 1 hour. The first jiggle waits 3 idle seconds.
- Verified 30 tests, the signed arm64/x86_64 bundle, standalone menu-bar launch, and a live 10-point nudge and restore.
- Installed app verified live with both idle-sleep assertions and a 5-point nudge and restore. Replacing the stale Accessibility entry and restarting Cortado restored access. Live lock/unlock and Intel runtime execution remain unverified. The lock check uses the WindowServer lock-state key, which macOS does not document publicly.
- The installed Xcode emits an Intel deprecation warning on upstream and fork builds. Both slices retain the macOS 14 deployment target.
