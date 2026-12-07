# ADR 0002: XcodeGen

- Status: accepted
- Date: 2026-12-07

## Context
`.xcodeproj` files are large, hard to review and a frequent source of merge conflicts. They can also leak
local settings (team IDs, user paths, signing identities) into a public repository. Steady has four targets
(iOS app, watchOS app, WidgetKit extension, tests) and two local Swift packages.

## Options considered
1. **Commit the `.xcodeproj`.** Works out of the box in Xcode, but every target change produces an
   unreadable diff, and signing settings slip in easily.
2. **Tuist.** Powerful, but the manifest is Swift code with its own toolchain and caching, which is more than
   this project needs.
3. **XcodeGen.** A single YAML file, one small binary. Chosen.
4. **Swift packages only.** Not possible: a watchOS app, an app extension and app-hosted tests still need an
   Xcode project.

## Decision
- Describe the project in `project.yml` and generate `Steady.xcodeproj` with XcodeGen.
- Do not version the generated project (`*.xcodeproj/` is in `.gitignore`).
- Bundle identifiers use the `com.example` prefix. No team identifier and no signing settings in the spec.
  CI builds with `CODE_SIGNING_ALLOWED=NO`.
- CI installs a pinned XcodeGen release and checks its SHA-256 before use.

## Consequences
- Contributors need XcodeGen (`brew install xcodegen`) and run `xcodegen generate` after each pull.
- Targets, settings, deployment targets (iOS 17, watchOS 10) and Swift settings (Swift 6, complete strict
  concurrency) are reviewable as plain YAML.
- Local signing is set in Xcode by each contributor and never committed; `scripts/check-anonymity.sh`
  rejects signing settings if they appear.
- Upgrading XcodeGen means updating both the version and the checksum in the workflow.
