# Party 01: the four-person traveling party

Whitestone and Flushing only. No Astoria production work. James merges and releases.
Design: [ADR 0050](../adr/0050-traveling-party.md).

## How to try it (DEV build)

Title screen, **Development Slices**, then **Custom party: Whitestone 2002** or
**Custom party: Flushing**. Tick the travelers, pick the leader, **Start**.
Presets: Sergio only, the brothers, all four. **Continue** reopens that
neighborhood's own save under `user://dev/`. Your normal save is never touched.

Suggested route: all four, Tina in front, 150th and 12th Road down to Jimmy's,
the Q14 pole, Overtime Sports on Roosevelt Ave, out, Save, quit, Continue.
Then Flushing with Darius alone.

| Action | Controller | Keyboard |
|---|---|---|
| Next / previous leader on foot | RT / LT | R / Q |
| Field menu, then Formation | Start | Tab |
| Formation: pick person, pick place, confirm | A | E |
| Back | B | Escape |

The triggers were unused. The right shoulder is already Run.

## What it does

- One ordered list of who is walking (`GameState.travel`). Stats, gear and XP
  stay with `GameState.party`; fights use their own encounter rules.
- Followers walk the leader's actual path at their own distances, step slightly
  aside on open sidewalks and fall back in line at corners and doors.
- Normal play still derives Sergio, then Alex once he has joined. The 1990
  prologue and scripted scenes are unchanged.
- In a custom lineup, a scripted beat that needs someone missing shows a
  "DEV · Held back" note and sets no flags.
- Saves gain an optional `travel` entry. Older saves load with the story lineup.
- Tina and Darius use the field art from PR #98, included in this branch.

## Choices to check

- **Update 2026-12-29:** PR 101 gave Overtime Sports a real shop, which replaced the blockout below at merge. The PLACEHOLDER clerk now stands in that shop in development sessions.
- **Overtime Sports** had no interior. This adds a blockout room that opens only
  in a development session. Normal play keeps the closed storefront.
- **Dialogue test lines** at Jimmy's and Overtime are PLACEHOLDER, development
  only (`data/dev/party/`).

## Checks

- Full suite on Linux: 1306 passed, 0 failed, no script errors. Asset validators pass.
- Rendered pass: `tools/capture_party01.gd` walks the route with **simulated
  joypad events** on Linux software rendering. No physical controller and no Mac
  playtest has been done for this feature.
- Frame cost on a Roosevelt Ave walk (headless, cloud CPU, three runs each):
  main with the brothers 0.96 to 1.03 ms per frame, this branch with the
  brothers 0.91 to 1.01 ms, with all four 1.25 to 1.30 ms. Not a GPU measurement.

## Remaining issues

- Followers can overlap ambient pedestrians on the busy Flushing sidewalk, and
  people standing side by side on the same line can partly cover each other.
- Overtime Sports interior and clerk are stand-ins ([assets](PARTY01_ASSETS.md)).
- No in-game rebinding screen exists; the new actions are ordinary input actions.
