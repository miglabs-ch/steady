# ADR 0003: Score formula

- Status: accepted
- Date: 2026-12-07

## Context
Steady shows one number from 0 to 100 that sums up the day. It must be easy to explain in a short sheet,
stable from one day to the next, computable on device from three common Health signals, and honest:
Steady is **not a medical device** and the score makes no health claim.

## Options considered
1. **Heart rate variability and sleep stages.** Closer to commercial “readiness” scores, but the data is
   sparse on many watches, hard to explain, and invites medical reading.
2. **A trained or opaque model.** Impossible to explain in three lines, and impossible to verify.
3. **A transparent points system on three factors.** Chosen.

## Decision
| Factor | Max | Rule |
|---|---|---|
| Sleep | 40 | `40 × min(night duration ÷ goal, 1)`. Goal 8 h by default, adjustable from 6 to 10 h. Afternoon naps are not counted. |
| Resting heart rate | 30 | 30 at or below your own 14-day average, minus 3 points per bpm above, minimum 0. Missing until there are 3 days of history. |
| Steps | 30 | `30 × min(yesterday’s steps ÷ goal, 1)`. Goal 8,000 by default, adjustable. |

- Each factor is rounded to an integer; the score is their sum.
- **Missing factor**: the score is the available points ÷ their maximum × 100, rounded, and clearly marked
  **partial** in the UI. The displayed contributions are split with the largest-remainder method so they add
  up exactly to the score.
- The resting heart rate is compared with **your own** baseline, never with a population norm.
- Steps use **yesterday**, a complete day, so the score does not climb during the day.
- The energy and mood check-in is **not** part of the score. It is shown next to it, and in Trends.
- Labels describe the day, not your health: 0–39 “Easy day”, 40–69 “Steady day”, 70–100 “Strong day”.

Worked example (the design mock-ups and the demo data): 6 h 24 of sleep → 32; 62 bpm for an average of 60
→ 24; 6,840 steps → 26; score 82. Without sleep: (24 + 26) ÷ 60 × 100 = 83, partial.

## Consequences
- The whole rule fits in the “How the score works” sheet; users can check it by hand.
- `ScoreEngine` is a pure function in `SteadyCore`, covered by Swift Testing tests (boundaries, rounding,
  partial scores, baseline window), run on Linux in CI.
- The weights are a product choice, not science. Changing them is a new ADR, with updated tests and an
  updated sheet text in both languages.
- A missing factor never counts as zero: a day without a watch on the wrist is not a “bad” day.
