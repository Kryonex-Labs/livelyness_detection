# How liveness is decided

> **Note:** Since 2.0.0 there is a
> single screen, `lib/src/screens/livelyness_detection_screen.dart`, which is authoritative.
> The V1/V2 comparison and step-overlay widget sections were removed. For what the check does
> and does not defend against, see [security-and-anti-spoofing.md](security-and-anti-spoofing.md).

> **Summary (for AI):** How a camera frame becomes a passed gesture, decided inline in
> `_detect()` of `livelyness_detection_screen.dart`. Defaults: `smile` = `smilingProbability >
> 0.75`, `turnLeft` = `headEulerAngleY > 45`, `turnRight` = `headEulerAngleY < -45`, `blink` =
> eyes below 0.25 then both back above 0.25. Thresholds are overridable via
> `DetectionConfig.thresholds`. Losing the face resets all steps; timeout returns `null` (or
> shows a manual capture button if `allowAfterMaxSec`).

How a camera frame becomes a passed/failed gesture and, eventually, a captured selfie.
Thresholds are evaluated inline in `_detect()` in
`lib/src/screens/livelyness_detection_screen.dart`.

## Inputs read from each ML-Kit `Face`

- `leftEyeOpenProbability`, `rightEyeOpenProbability` (0..1) — need classification enabled.
- `headEulerAngleY` — yaw in degrees. **+ = head turned to user's left, − = right.**
- `smilingProbability` (0..1).
- `contours` — used only to draw the overlay, never for the pass/fail decision.

`headEulerAngleZ` (roll / tilt) is **never read** — there is no tilt gesture despite the name
sometimes suggesting one.

## Per-step decision

Steps are checked one at a time, in the order given in `DetectionConfig.steps` (unless `shuffleSteps` is set). Defaults apply
when no matching `DetectionThreshold` is passed.

| Step | Passes when (default) |
|---|---|
| `smile` | `smilingProbability > 0.75` |
| `turnLeft` | `headEulerAngleY > 45` |
| `turnRight` | `headEulerAngleY < -45` |
| `blink` | both eyes below 0.25 open probability, then both back above 0.25 |

### No-face handling

Every frame with zero detected faces **resets all steps** to incomplete and returns to
step 0. Look away mid-flow and you start over.

### No anti-spoofing signal

None of these checks looks at texture, depth or camera integrity, so a video of a face can
satisfy them. See [security-and-anti-spoofing.md](security-and-anti-spoofing.md).

## Step sequencing

After a step passes, the screen animates the progress ring, waits 600 ms, then moves to the
next step. After the last step it captures automatically with
`didCaptureAutomatically: true`.

## Timeout and capture

A single timer (`maxSecToDetect`, default 15 s) runs per session:

- **Timed out, `allowAfterMaxSec == false`** (default) → the route pops with `null`.
- **Timed out, `allowAfterMaxSec == true`** → a manual capture button is shown; tapping it
  captures with `didCaptureAutomatically: false`, possibly without completing the steps.
- **All steps passed** → auto-capture with `didCaptureAutomatically: true`.
