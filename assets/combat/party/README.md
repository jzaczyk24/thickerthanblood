# Tina and Darius combat art

Copy assets/combat/party into the Godot project. Assign tina_battle.tres and darius_battle.tres to battle_frames on the matching CharacterData resources. Set battle_sprite_height to 64, with a centered sprite at (0, -32) relative to its foot anchor. Use nearest filtering.

Each transparent sheet is 192×128 with eight 48×64 held poses. Both face left from the party side. Each cell is a single pose. The combat controller supplies timing and movement.

| Sheet row | 1 | 2 | 3 | 4 |
| --- | --- | --- | --- | --- |
| Both, top | idle_w | pose_guard | pose_strike | pose_hit |
| Tina, bottom | pose_first_aid | pose_intervene | pose_winded | pose_down |
| Darius, bottom | pose_windup | pose_knee | pose_hold_this | pose_down |

idle_s shares the idle_w cell for startup. Use show_state(Direction8.WEST, false) at rest. Call set_pose(&"strike") without the pose_ prefix. Leave the west argument false to preserve the native left-facing art and jersey lettering. Call clear_pose() when the action ends.

Use hold_this for Darius's chain handoff in Everything Must Go. Use frequent_flyer.png as a wide cut-in on Tina and Darius's Frequent Flyer combo. Preserve its aspect ratio.
