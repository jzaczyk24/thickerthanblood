# Alex's calls: playback contract and answer to the art review

For the art owner. Covers all ten contacts and Everybody Eats (Playtest 05, section 4).
Reviewed against `docs/art05/README.md`, "Call for Backup". Decision record: ADR 0041.

## Answer

| Item | Answer |
| --- | --- |
| Anchors and pivots | Approved as delivered, layer = live anchor + offset - pivot. One definition to note: `line` is 45 px left of the frontmost enemy hit, not a fixed point (see Anchors). |
| Hit timing | Approved. Impact at frame 9 (Site Clearance) and frame 10 (On the House, Alternate Side Parking). Damage, healing, bars and the message all appear on that frame. |
| Skip contract | Approved. Details under Skip. |
| Phone hand | Works in game: the phone replaces Alex's pose in place, with the feet matching. Two notes for James, not blockers: in `phone2` the handset is in front of his eye rather than at his ear, and his raised right fist is still visible on the other side. |
| Facing | For James to decide: the server, `drill` and `hammer` come in from the left while facing left, so they travel backwards. The server also faces away from the party she is serving. |

The remaining seven contacts and Everybody Eats can go ahead on this contract. Until their art
lands they play a stand-in built from the phone, ring, dust and recovery art, with nobody
arriving.

## Contacts

Starting phonebook, in menu order, then the four that bonds unlock. Alex starts a fight with 2
Influence, so On the House is the first finished call he can afford; Site Clearance and
Alternate Side Parking need 3.

| Order | Contact ID | Call | Reaches | Influence / cooldown | Wait | Art |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | `site_clearance` | Site Clearance | all enemies, damage | 3 / 4 | 30 | final |
| 2 | `alternate_side_parking` | Alternate Side Parking | one enemy, removed (a boss is only hurt) | 3 / 4 | 25 | final |
| 3 | `on_the_house` | On the House | whole party, HP and SP | 2 / 3 | none | final |
| 4 | `sound_check` | Sound Check | whole party, speed and critical boost | 2 / 3 | none | stand-in |
| 5 | `sunday_ride` | Sunday Ride | all enemies, four quick strikes shown as one total | 1 / 2 | none | stand-in |
| 6 | `a_friendly_conversation` | A Friendly Conversation | one enemy, damage and lowered defense | 1 / 2 | none | stand-in |
| Sergio & Alex 1 | `still_got_it` | Still Got It | one enemy, extreme damage | 3 / 4 | 30 | stand-in |
| Sergio & Alex 4 | `bulk_pickup` | Bulk Pickup | all enemies, damage and knockdown | 2 / 3 | none | stand-in |
| Alex & Darius 3 | `technical_difficulties` | Technical Difficulties | one enemy, equipment and specials disabled | 2 / 3 | none | stand-in |
| Alex & Tina 3 | `pending_litigation` | Pending Litigation | all enemies, turns delayed | 2 / 3 | none | stand-in |
| Ultimate | `everybody_eats` | Everybody Eats | all enemies and the whole party | 6 (all) / clears cooldowns | none | stand-in chain |

Cooldowns are Alex's turns. The wait is battle clock work, not milliseconds: other fighters can
act during it. No animation sets or changes it.

## Stages

| Stage | What plays | Battle |
| --- | --- | --- |
| Request | Phone comes up, rings, `connected`, then Alex's line | Frozen |
| Wait | Only the three calls with a wait. Alex holds his own call pose | Running, by the existing rules |
| Arrival | Everything after `connected` | Frozen |
| Impact | The `impact` frame: numbers, bars, message | Frozen. Already resolved, once |
| Cleanup | Exit frames, phone down, `clear` | Frozen, then resumes |

Calls without a wait run all of it in one go. Influence is spent and the result worked out by
the battle, never by a frame.

## Space and camera

- 640x360 native. The battle has no camera: no zoom, pan or shake, and 1 art pixel = 1 screen pixel.
- Draw area: rows 0 to 254, full width. Anything lower is cut. The panel starts at row 255.
- The interface draws on top of calls: turn order at x 130 to 510, y 4 to 48; message at y 54 to 84.
  Keep the action between y 88 and y 236. Each enemy's name and health bar sit about 58 px left
  of its feet, 20 to 34 px up.
- The open lane between the sides is about x 235 to 430. Entrances can start off either edge.
- Alex's line covers x 60 to 580, y 90 to 198, between `connected` and the arrival. Nothing
  should happen under it; no frames play then.
- Boss fights add bars at the left from y 86 to 142 and portraits from (300, 88).

## Anchors

All are feet positions, read live each frame.

| Anchor | Where |
| --- | --- |
| `alex` | Whoever is calling. Slot 1 to 4: (470,150), (530,182), (458,214), (518,246). Usually slot 2 |
| `ally0` to `ally3` | The party members actually helped, in slot order. Extra ones are left out |
| `target` | The enemy actually reached, which can be a different one if someone covers him or he left during the wait |
| `line` | 45 px left of the frontmost enemy reached, at their average ground row. (165,196) for one or two enemies |
| `foes`, `allies` | One copy on every enemy or party member reached. Use these for per-person effects |

Enemies stand at (210,196) alone, plus (120,196) for a second. Three or four use the same two
columns at y 173 and 219. Party sprites are 48x64, pivot (24,64).

## Events

| Event | Meaning |
| --- | --- |
| `connected` | Last frame of the request. The line plays after it, and any wait |
| `impact` | Exactly one per call, after `connected`. The result appears |
| `clear` | Last frame, with an empty draw list |

`previewTargetOffset` moves the target only if he really left the fight. A boss or anyone else
still standing never moves; the vehicles still play and leave.

## Timing in milliseconds

From the start of the reel, without Alex's line. Repeats of a call in the same fight use the
`short` list.

| Call | Connected | Arrival | Impact | Clear | End | Repeat: impact / end |
| --- | --- | --- | --- | --- | --- | --- |
| Site Clearance | 370 | 470 | 830 | 1380 | 1490 | 180 / 480 |
| On the House | 370 | 470 | 930 | 1380 | 1490 | 280 / 590 |
| Alternate Side Parking | 370 | 470 | 930 | 1380 | 1490 | 280 / 590 |
| Stand-in, damage | 370 | 470 | 710 | 1070 | 1180 | 180 / 490 |
| Stand-in, Sunday Ride | 370 | 470 | 710 | 1270 | 1380 | 180 / 490 |
| Stand-in, support or status | 370 | 470 | 710 | 1170 | 1280 | 180 / 490 |

- Each line of dialogue holds for 1170 ms after `connected`. Before the funeral that is one line on
  every call. After it, the first call of the fight has two and later calls none.
- `clear` is stretched so the message stays for at least 900 ms after the impact.
- For a call with a wait, the request ends at `connected` (held to at least 900 ms) and the
  arrival starts its own reel, so its impact is 360 ms in (Site Clearance) or 460 ms (parking).
- Use the same shape for new calls: 370 ms request, impact between about 700 and 950 ms, end by 1500 ms.

**Everybody Eats:** Alex's line (1170 ms), then each of the six equipped contacts from arrival to
`clear` with their name in the message line (about 700 to 1000 ms each, or their `short`
frames on a repeat), then the convoy at both ends of the street (450 ms), then one combined
result. The contacts' own impacts are visual only, and the tow takes nobody. The convoy is
still two plain blocks: it needs art for x 0 to 140 and x 500 to 640, y 150 to 220, behind the fighters.

## Skip

- Interact goes to the next beat: a new line, the next contact in the chain, or the result.
  Cancel goes straight to the result.
- Neither passes a line that hasn't been shown this fight, so the answer after the funeral is
  never lost. A line already heard is skipped with the rest.
- Skipping always reports the impact once, clears the draw list, puts Alex's sprite back and
  leaves the message up for 900 ms. One more press ends that too.
- The battle, the Influence and the rewards are identical whether a call plays, repeats or is skipped.

## If something goes wrong

- A missing layer is left out. If the phone art is missing Alex keeps his own pose. A contact with
  no finished shot, or a broken one, plays the stand-in.
- Alex going down during the wait cancels the call. Nothing arrives and nothing is paid.
- If the target leaves during the wait the call goes to the next one, or Alex gets his turn back.
- A call that wins the fight finishes before the results screen opens.

## Adding a finished call

1. Art owner: add the layers to `assets/combat/backup/` and the contact ID to `backup.seq` and
   `backup.pivots` in the art manifest.
2. Run `godot --headless --path . -s res://tools/build_call_shots.gd`. It checks the events and
   writes `data/kits/calls/<id>.tres`.
3. Pictures: `tests/smoke/calls_smoke.gd`. Update the finished list in `tests/unit/test_call_stage.gd`.

## Known gaps

- There is no screen for choosing six contacts, so the four unlocked by bonds can only be called
  in the combat lab.
- The game never switches Alex to his after-funeral calls yet; only the combat lab does. When it
  does, the answer plays on the first call of each fight, because nothing saves that it was heard.
- A boss's change of movement (sprite, music) still shows as the call resolves, before the impact.
