# QNS02: Queens playtest build

Integrates art PRs 120, 121 and 122, Malba (118, with art 117), Gantry Plaza (123, with art 119)
and James's Challenge 01 package onto `claude/project-thread-3uru4q`. James merges.

## In the build

| Area | What | Detail |
|---|---|---|
| Counters | 13 attendants | `assets/characters/queens/`, keyed by shop id; stock and prices unchanged |
| Cast | Astoria coach and sparring partner, Jackson Heights owner, Jamaica teacher and next tenant, LIC teacher, tenants and movers | the older tenant is empty-handed only at stage 2 of The Walking Stick (`FlagLook`) |
| Streets | upper storeys on deep blocks, painted subway entrances, new bus poles | LIC keeps the underground 7 entrance |
| Dhaka Sweets | elevated bay moved to straddle the shop | `_clear_fronts` in `tools/build_queens_streets.gd` |
| Traffic | four neighborhoods | [traffic/QUEENS_TRAFFIC.md](traffic/QUEENS_TRAFFIC.md) |
| Sound | six local cues | `LocalSound`, files in `assets/audio/queens/`; the score is untouched |
| Bosses | four chapter designs, three Viktor movements | [bosses/BOSS_ART.md](bosses/BOSS_ART.md) |
| Challenge 01 | eight opponents in their bouts | [bosses/CHALLENGE_01.md](bosses/CHALLENGE_01.md) |
| Boss Gallery | title, Development Slices, Boss Gallery / Battle Preview | DEV build only |

Where each sound plays: N train along 31st St (every 55 to 100 s), 7 train along Roosevelt
(65 to 115 s), air brakes on arriving in Jamaica by the Q44, river loop by LIC's west shore,
bag hits in the Astoria gym (8 to 20 s), fan loop in the LIC warehouse.

## Left to James

- **Boss sides:** fights with the new left-facing art put the boss on the right and mirror the
  party (jersey lettering reverses). Other fights are unchanged.
- **Chapter bosses** are in no story encounter; the gallery gives them the underground
  champion's stats.
- **Ring names** in Challenge 01 are proposals; in-game names are unchanged.
- **Bus routes:** no stop in the four neighborhoods has a confirmed route number, so their
  poles are blank. Whitestone and Flushing keep Q14, Q20 and Q44.
- **Traffic directions** are unverified proposals. The parked car keeps the arrival avenues
  empty, which moved LIC's pilot junction to 48th Ave.
- **Casting** of `training_teacher` (proposal) and the red ring guard is not used.
- **Gym bag** plays at intervals; there is no bag-work animation to tie it to.
- Earlier open items stand: Malba's "after Ettore" year, Gantry's four free nights and sunset.

## Not checked

Physical controller, macOS audio mix by ear, and frame rate with traffic on the four maps.

## Art and audio requests for ChatGPT

- Viktor I: guard, strike, hit, tie, beckon, sleeves, blood.
- Viktor II: strike, hit, crouch, lunge, winded, point.
- Viktor III: guard, strike, hit, shout, lunge, down.
- Chapter bosses and the eight Challenge 01 opponents (idle only): guard, strike, hit, windup,
  winded, down. A guard-up idle for Garage Brawler and Frosted Tips.
- Challenge opponents still without art: Flushing mastery 2, 3, 4, Jackson Heights, Jamaica, LIC.
- Station interiors and a bag-work animation for the Astoria gym.
