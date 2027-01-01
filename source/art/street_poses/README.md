# Street combat art

The ten east-facing sheets in assets/combat/enemies/street cover all fifteen
ordinary enemy resources. The first three keep their PT06 portraits. The field
assets, encounter composition, rewards, firearm logic and stats are unchanged.

Every sheet holds idle_e, pose_guard, pose_strike, pose_hit, pose_windup,
pose_winded, pose_defeat and one signature. Defeat uses the existing street
fallback. The idle region is 48 by 64. Other regions are 128 by 64 with the
same baseline. DirectionalSprite.set_pose takes the key without pose_.

## Claude integration

Select signatures for the existing action that best matches the artwork.
Use the generic strike when the action has no special visual. Only show the
armed signatures after the game confirms a draw or shot. Never infer a draw
from carries_handgun. Keep boss and challenge orientation rules intact.

| Sheet | Also used by | Signature |
|---|---|---|
| placeholder_enemy |  | shoulder |
| tough_guy_a | ai_professional | backhand |
| tough_guy_b | ai_thug | side_kick |
| dev_heavy | ai_enforcer | slam |
| dev_shot_caller | ai_lieutenant | command |
| dev_heckler |  | taunt |
| dev_punk | ai_street_punk | haymaker |
| dev_quick |  | knee |
| armed_punk |  | draw |
| armed_thug |  | aim |

## Reproduction

Run `godot --headless -s build.gd` here, then `godot --headless --import`
from the repository root. Run `godot --headless -s tests/run_tests.gd -- street_poses`.
For the lineup reel, create a temporary directory and run
`godot --headless -s source/art/street_poses/review.gd -- /absolute/output/directory`
from the root. View the frames at 2 fps. This is an art preview with held
keyframes. Actual combat timing belongs to CombatScene.
