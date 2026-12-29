# Party 01 | Field art for Claude

Use the two new folders under assets/characters/ for Tina and Darius. Reconcile any stand-ins on the systems branch. Keep the included .png.import metadata. Existing Sergio and Alex resources stay unchanged. [Motion proof](motion.gif).

| Party ID | SpriteFrames |
| --- | --- |
| player | res://assets/characters/sergio/sergio_frames.tres (existing) |
| alex | res://assets/characters/alex/alex_frames.tres (existing) |
| tina | res://assets/characters/tina/tina_frames.tres |
| darius | res://assets/characters/darius/darius_frames.tres |

Use these for leader and companions. After swapping SpriteFrames set the current idle or walk animation explicitly, then restore walk phase if moving. Check DirectionalSprite.show_state's early return when direction and moving state have not changed. Keep authored pose resources and 1990 actors separate.

Each 240×512 atlas contains 48×64 cells. Rows E SE S SW W NW N NE, columns idle then four walking frames. One held idle per direction. Four frames at 8 fps for each walk. Use project offset (0, -32), scale 1.25 around feet, nearest filtering. Darius wears a burgundy 24 jersey and Tina wears an olive jacket. Field designs for review.

Godot 4.8 isolated test used the real DirectionalSprite, MapScale and Direction8 with the existing Sergio and Alex resources. All 64 named states played without fallback, 160 frame slots, feet at y=63. Sergio and Alex each reuse a passing frame in N/S walks. All new walks have four distinct frames. Party integration still needs in-game testing in Whitestone and Flushing.

The optional verify.gd.txt is test source. Save a copy as verify.gd in a scratch Godot checkout, import first, then run godot --headless --path . -s res://verify.gd. It writes four flattened review sheets to that scratch root.

Editable Aseprite files have 40 frames and 16 animation tags each. The alternate procedural source party.cjs requires Node and pngjs. Run from a scratch folder containing empty assets/characters/tina and assets/characters/darius directories. It writes PNG and TRES only. Do not regenerate over hand edits.
