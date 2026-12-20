# Phase 8 — Release Engineering

**Status: Pending. Start only after Phase 7 passes.**

## Objective

Make release builds reproducible, signed, verifiable, versioned, and publishable through GitHub Actions. This phase hardens delivery; it must not conceal gameplay or QA failures.

## Preparation

Read docs/CI_CD.md, workflow files, release history, version metadata, signing configuration, and repository rules. Inspect actual GitHub Actions runs and published assets. Never expose or request secret values.

## Scope

- Audit debug and release workflows and eliminate duplicated or inconsistent build steps.
- Pin or deliberately manage Flutter, Dart, Rust, Java, Android SDK, NDK, and codegen versions.
- Run formatting, linting, unit tests, binding drift checks, boundary tests, asset validation, and Android build verification before release publication.
- Build release APK and, if explicitly supported and validated, Android App Bundle.
- Sign using the configured GitHub Actions secrets and verify the certificate fingerprint matches the expected release certificate.
- Never publish debug-signed, unsigned, or unverified APKs as production releases.
- Generate SHA-256 checksums and publish clear release notes and assets.
- Enforce monotonic versionName/versionCode and safe tag handling.
- Prevent duplicate releases and accidental overwrite of existing tags/releases.
- Support manual dispatch without bypassing mandatory checks.
- Keep signing files and secrets out of the repository, logs, and artifacts.
- Retain downloadable debug artifacts for testers.
- Document key backup and rotation considerations without exposing key material.

## Execution
Run the actual GitHub Actions release workflow after local validation. Inspect logs and artifacts. Fix root causes and rerun. Verify the published APK signature, checksum, package metadata, version, ABIs, and release assets.

Do not create or overwrite an existing version tag. If a release cannot safely be published, report the precise blocker and provide a validated debug artifact instead.

## Acceptance criteria
- CI gates all required checks.
- Release signing uses the configured release certificate.
- Signature and checksum verification pass.
- Versioning and duplicate-release protections work.
- Release assets and notes are accurate.
- Debug artifacts remain available.
- No secrets are committed or logged.
- All previous tests and CI pass.

Update docs/CI_CD.md, HANDOFF.md, PROGRESS.md, ROADMAP.md, README.md, and testing documentation. Commit and push only after validation.
