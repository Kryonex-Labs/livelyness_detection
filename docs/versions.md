# Versions, compatibility and history

> **Summary (for AI):** Current package version in `pubspec.yaml` is `2.1.0` (unreleased; latest
> on pub.dev when checked was `2.0.1`). Constraints: Dart `>=3.4.3 <4.0.0`, Flutter `>=3.22.0`
> (was `>=1.17.0` before 2.0.0). 2.0.0 is the breaking rewrite (single `camera`-based screen,
> `detect()` API, `DetectionConfig`). 2.1.0 adds the opt-in motion heuristic, `shuffleSteps`,
> accessibility support and docs.

## Compatibility

| Package version | Dart SDK | Flutter | Key changes |
|---|---|---|---|
| `2.1.0` (unreleased) | `>=3.4.3 <4.0.0` | `>=3.22.0` | Opt-in motion heuristic (advisory, not anti-spoofing); `shuffleSteps`; VoiceOver / TalkBack support and `LivelynessSemanticsConfig`; haptics; honest security, privacy and server-side docs. No new dependencies. |
| `2.0.1` | `>=3.4.3 <4.0.0` | `>=3.22.0` | Docs only: README rewrite, v2 example code, new demo gif. |
| `2.0.0` | `>=3.4.3 <4.0.0` | `>=3.22.0` | Breaking. `LivelynessDetection.detect(context:, config:)` replaces `instance.detectLivelyness()` + `configure()`. One screen on the `camera` plugin replaces V1 / V2. `camerawesome`, `rxdart`, `path_provider`, `image` removed. `OvalConfig`, `CameraConfig`, `StepCardStyle`, `InfoScreenConfig`, callbacks, `routeBuilder`. `CapturedImage.completedSteps` and `delete()`. |
| `0.0.1+5` | `>=3.4.3 <4.0.0` | `>=1.17.0` | `camerawesome` and `rxdart` bumped. |
| `0.0.1+4` | `>=3.4.3 <4.0.0` | `>=1.17.0` | Class renames, new demo gif, show-facial-vertices in the example. |
| `0.0.1+3` | `>=3.4.3 <4.0.0` | `>=1.17.0` | Docs and community files; head-turn-right fix (issue #8). |
| `0.0.1+2` | `>=3.4.3 <4.0.0` | `>=1.17.0` | `hideFacialVertices` config, front camera. |
| `0.0.1+1` | `>=3.4.3 <4.0.0` | `>=1.17.0` | README. |
| `0.0.1` | `>=3.4.3 <4.0.0` | `>=1.17.0` | Initial release. |

Publish dates from pub.dev: `0.0.1` 2024-07-14, `0.0.1+1` 2024-07-15, `0.0.1+2` 2024-07-21,
`0.0.1+3` 2024-07-22, `0.0.1+4` 2024-07-23, `0.0.1+5` 2024-09-05, `2.0.0` and `2.0.1` 2026-11-02.
`2.1.0` has no date because it is not released.

The pre-2.0 line (`0.0.1+N`) used build metadata as a patch counter. From 2.0.0 the version is a
normal semver. Anything you read about `instance`, `configure()`, V1 / V2 or `camerawesome`
describes `0.0.1+N` only.

## Migrating from 0.0.1+N to 2.x

- `LivelynessDetection.instance.detectLivelyness(context, config: c)` becomes
  `LivelynessDetection.detect(context: context, config: c)`.
- `configure(...)` is gone. Thresholds and contour styling move into `DetectionConfig`
  (`thresholds`, `contourLineColor`, `contourDotColor`, `contourLineWidth`, `contourDotRadius`,
  `displayLines`, `displayDots`, `dashValues`).
- Raise your Flutter floor to `>=3.22.0`. Drop any direct use of `camerawesome`.
- Delete the captured file when you are done: `await result.delete()`.

Field-by-field reference: [api-reference.md](api-reference.md).

## Current constraints and dependencies (`pubspec.yaml`)

| Item | Value |
|---|---|
| Dart SDK | `>=3.4.3 <4.0.0` |
| Flutter | `>=3.22.0` |
| `camera` | `^0.12.2` |
| `google_mlkit_face_detection` | `^0.15.1` |
| `animate_do` | `^5.1.0` |
| `lottie` | `^3.8.2` |
| `equatable` | `^3.0.0` |
| `collection` | `^1.19.1` |
| `uuid` | `^4.6.0` |
| `plugin_platform_interface` | `^2.1.8` |
| dev: `flutter_lints` | `^6.0.0` |

2.0.0 moved these from: `google_mlkit_face_detection ^0.11.0`, `camera ^0.11.0+1`,
`animate_do ^3.3.4`, `equatable ^2.0.5`, `lottie ^3.1.2`, `collection ^1.17.0`, `uuid ^4.4.2`,
`plugin_platform_interface ^2.1.3`, `flutter_lints ^4.0.0` (from the 2.0.0 changelog).

## Repo tooling

- Contributors build with Flutter 3.50.4, pinned in `.fvmrc` (run `fvm install` then `fvm use`).
  This is the dev toolchain only; the package itself supports Flutter `>=3.22.0`.
- Lints: `flutter_lints` via `analysis_options.yaml`.
- `.github/` holds issue and pull request templates; there is no `workflows/` directory.
- Android build tooling since 2.0.0 (per the changelog): Gradle 9.3.1, AGP 9.1.0, Kotlin 2.4.0.

Full change list: [CHANGELOG.md](../CHANGELOG.md). Known limitations: [known-issues.md](known-issues.md).
