# Sprint audit: exploration, party and progression (2026-12-25)

## Fixed
- Rooms smaller than the 640x360 screen (all Whitestone shops and the apartment) were framed by
  the engine's default grey. The default clear color is now black
  (`rendering/environment/defaults/default_clear_color`, `project.godot`). This is project-wide:
  it applies anywhere nothing else is drawn.

## Checked, no defect found
- `tools/validate_world.gd`: 0 problems in all seven neighborhoods (exits, spawns, walls,
  reachability including NPCs as solids, story spots, seams).
- Whitestone: every exit has a way back; camera limits stay on the tiles; streets fill the screen;
  map shop markers sit within 4 tiles of their doors; room exits line up with `door_left`; the
  street cue carries through every exit without restarting.
- Walking every exit with a simulated pad stick: already covered by `test_exploration_pad.gd`.
- Party: joining twice changes nothing; a four-member party (one at 0 HP, one at 0 SP) keeps
  order, level, XP, HP, SP and gear through a save. Menus, gear rules, growth and the victory
  screen are covered by their existing tests. Alex's display name is "Alex".

New tests: `tests/unit/test_exploration_audit.gd`, `tests/unit/test_party_audit.gd`.

## Not changed (creative director's call)
- The results screen's page hint always reads "LB/RB", including for keyboard players; the field
  menu shows the device's own button names.
- There is no way to remove or bench a party member, so nothing to test there.
- The black surround around small rooms is a stopgap look; say if rooms should get art there.

## Needs manual play
- A physical controller: all pad coverage is simulated input.
- Door placement and shop entrances reading as doors on the street art.
- Collision feel along curbs, props and NPCs (reachability is checked, comfort is not).
- A save made mid-walk and loaded on a real build.
