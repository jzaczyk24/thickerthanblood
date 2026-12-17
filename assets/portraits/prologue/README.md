# Before Eleven | Dialogue art

Copy the assets folder into the Godot project. Use 128 for the current 640×360 layout. The 64 set is for compact panels. Each expression has a transparent PNG and a matching atlas entry. Use nearest filtering, integer placement and bottom alignment. The number in each filename identifies the story year.

For single textures, append .png to the ID in index.json under the chosen size directory. For atlases, append .png to the sheet name. All have two rows. The index gives columns, zero-based frame in row-major order and native facing. To aim a speaker toward a fixed dialogue area, flip horizontally when needed. The facing changes between the two Ettore rows. Use one representation per panel.

## Suggested acting cues

| Scene | Portrait direction |
|---|---|
| The garage | Start with dad_1990_neutral. Use dad_1990_tease on the shelf punchline. Let mom_1990_tease and sergio_1990_smirk carry the parking joke. |
| One flight | alex_1990_exasperated when Sergio volunteers. lou_1990_hopeful before the climb, lou_1990_sheepish on the landing. baker_1990_deadpan for the refrigerator line. |
| Three fifty-eight | seller_1990_question on the speaker disclosure. alex_1990_smirk for the comeback. ettore_1990_tease at the car. baker_1990_amused on the deadline. |
| The kitchen phone | Use mom_1990_dinner and dad_1990_dinner if the UI shows callers. Keep the camera with Sergio. Their last expressions should feel completely ordinary. |
| Left channel | sergio_1990_focus at the wire. Save the laughter for the stereo working. Clear portraits when the music stops. Start Ettore neutral. Hold ettore_1990_news through the explanation. Leave room for sergio_1990_stunned on “Both of them?” Use ettore_1990_sorrow for “Yes.” Alex shifts from worried to pleading for “Pop, can you stay up here?” |
| The ride | sergio_1990_numb in the kitchen, downcast in the bedroom and question in the car. Keep the silent bakery stop free of dialogue portraits. alex_1990_reassure for “Top one’s yours.” |
| Twelve years later | Switch to the existing brothers adviser and heir portraits. Use ettore_2002_wry at the phone and ettore_2002_warm at the sink. |

The parents’ dinner outfits and the neighbors’ appearances are proposed visual details. No gameplay files or speaker logic are included.
