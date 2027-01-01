# Stag Lodge (underground wrestling)

Art handoff: `source/art/stag_lodge/README.md`. Runtime art is copied to
`assets/environment/stag_lodge/`; the review project stays `.gdignore`d.

- Room: `src/levels/queens/underground_venue.tscn`, built by
  `tools/build_queens_venues.gd -- --lodge-only`. Travel ID, entrance, south exit,
  14th Avenue return, promoter and dialogue are unchanged.
- Camera: 640x360, x = -64, top between -80 and 40. Feet stay in x 10..502, y 126..378.
- Arrival: the camera holds on the sign, then pans to the party (`stag_lodge.gd`).
  Moving cuts it short. No pan on the way back from a bout.
- Bouts: `wrestling_bout_1..3` use `battle.png`, `wrestling_championship` (and its
  rematches) `title.png`, set in `tools/build_challenges_data.gd`. First wins pay
  $25/$50/$75/$150; Fold the World once. Rules are unchanged (`docs/CHALLENGES.md`).
- Bell: one `bell.wav` hit when a card bout is accepted (`Challenges.begin_requested`).
  The project has no effects bus yet, so it plays on Master.

Not used: `outside.png` (optional arrival plate), `hall.png`, `host.png`, `chairs1.png`,
`belt.png`, `bell.png`, `chair.png`.

Open for James: promoter and champion lines are PLACEHOLDER; whether the champion stays
on the floor after losing the title; shirt marks on the battle backdrop need a check
before commercial use; physical controller review.
