# Tina's EMS station (Night Shift)

Art handoff: `source/art/ems_station/README.md`. Runtime art is copied to
`assets/environment/ems_station/`; the review project stays `.gdignore`d.

- Room: `src/levels/queens/ems_station.tscn`, built by
  `tools/build_queens_venues.gd -- --ems-only`. The 640x360 bay sits at (-128,-40);
  entrance, Alex, partner, quest marker, south door and the Whitestone return are unchanged.
- Optional close-ups: dispatch desk (upper left) and coffee counter (upper right),
  via `ViewSpot` / `ViewInsert`. They grant and save nothing.
- Handoff: once `tina_personal_story` is done, the south door first shows
  `handoff.png`, once per save (`ems_handoff_seen`). The Night Shift itself is the
  quest's reward; the insert grants nothing. A save that finished the story before this
  sees it on its next exit. Leaving earlier shows nothing.

Not used: `exterior.png`, `night_shift.png`, `partner_smile.png`.

Open for James: partner and dispatcher casting, the dawn lighting, the initials on the
flashlight and the exterior are proposals; the coffee close-up shows Tina whoever is
walking; location, agency and crew names are still open; the story lines are PLACEHOLDER.
