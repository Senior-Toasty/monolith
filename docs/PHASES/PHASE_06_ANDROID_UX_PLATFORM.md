# Phase 6 — Android UX and Platform

**Status: Pending. Start only after Phase 5 passes.**

## Objective

Make Monolith robust and comfortable as an Android game across supported devices, input methods, lifecycle transitions, and display configurations.

## Preparation

Read repository rules and current documentation. Inspect the Android host, Flutter lifecycle integration, input system, build configuration, permissions, orientation, display handling, and existing integration tests. Do not assume hardware capabilities.

## Scope

### Controls and devices
- Refine touch controls, safe-area placement, scaling, responsiveness, and configurable control layout where supported.
- Add gamepad support with correct button/axis mapping, dead zones, connect/disconnect handling, and touch fallback.
- Ensure keyboard controls remain useful for development.
- Prevent duplicate inputs when multiple input devices are active.

### Lifecycle and reliability
- Handle pause/resume, app backgrounding, interruptions, audio focus, and Android activity recreation safely.
- Prevent simulation time jumps after lifecycle pauses.
- Preserve valid in-memory run state through ordinary lifecycle interruptions where feasible.
- Handle back navigation intentionally in menus, gameplay, shops, and pause states.
- Handle low-memory and process recreation cases honestly; do not claim run restoration unless implemented.

### Display and performance
- Support target screen sizes, aspect ratios, density, safe areas, and edge-to-edge layouts.
- Verify orientation policy against the original game design.
- Profile frame time, memory, startup, asset loading, and battery impact on real hardware where available.
- Reduce APK size without removing required assets or ABIs.
- Verify native Rust libraries for every supported ABI.
- Add haptics only where supported and configurable.

### Android packaging
- Review application metadata, launcher icon, splash screen, app label, package identity, versioning, permissions, and manifest configuration.
- Avoid unnecessary permissions and dependencies.
- Ensure debug and release packaging remain reproducible.

## Tests and validation
Add widget/unit tests for controls, safe areas, lifecycle state transitions, input-device mapping, and navigation. Run Android integration tests on an actual device or suitable emulator when available. Clearly distinguish automated CI evidence from physical-device evidence.

## Acceptance criteria
- Touch controls are reliable across tested screen sizes.
- Gamepad support works where available and falls back gracefully.
- Lifecycle interruptions do not corrupt gameplay or create large simulation jumps.
- Android navigation and back behaviour are consistent.
- All packaged native ABIs and assets verify.
- Performance and memory measurements are recorded on real hardware if available.
- All previous tests and CI pass.

Update HANDOFF.md, PROGRESS.md, ROADMAP.md, ARCHITECTURE.md, README.md, and docs/TESTING.md. Commit and push only after validation.
