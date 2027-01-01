# Party combat 02

Each battle SpriteFrames resource uses a transparent 256×256 atlas with sixteen 64×64 cells facing west. Keep nearest filtering, battle_sprite_height 64, scale 1, center offset (0,-32). Idle south is the startup alias of idle west. These sheets belong only to battle. Leave field, portraits and the Frequent Flyer cut-in unchanged.

| Character | First specialty | Second specialty |
| --- | --- | --- |
| Sergio | watch | intercept |
| Alex | call | command |
| Darius | knee | hold_this |
| Tina | first_aid | intervene |

All four have idle_w, idle_s, pose_guard, pose_windup, pose_strike, pose_hit, pose_winded and pose_down. Call set_pose with the short name. Guard and down settle and hold. Winded and idle loop. Use clear_pose on recovery. Strike includes its own anticipation. Standalone windup and winded are available for additional events.

For QNS02 mirrored_field only, select darius_mirrored_battle.tres for Darius before applying the existing negative X scale. Its chest panels compensate for the flip. Keep the original resource on normal fields. Do not flip twice or change shared character data. See source/art/party_combat_02 for verification and source.
