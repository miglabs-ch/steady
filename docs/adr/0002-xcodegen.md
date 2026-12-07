# ADR 0002: XcodeGen

- Status: accepted
- Date: 2026-12-07

## Context
`.xcodeproj` files are large, hard to review and a frequent source of merge conflicts. They can also leak
local settings (team IDs, user paths) into a public repository.

## Decision
- Describe the project in `project.yml` and generate `Steady.xcodeproj` with XcodeGen.
- Do not version the generated project (`*.xcodeproj/` is in `.gitignore`).
- No team identifier and no signing settings in the spec. CI builds with `CODE_SIGNING_ALLOWED=NO`.

## Consequences
- Contributors need XcodeGen (`brew install xcodegen`) and run `xcodegen generate` after each pull.
- Targets, settings and versions are reviewable as plain YAML.
- Local signing is set in Xcode by each contributor and never committed.
