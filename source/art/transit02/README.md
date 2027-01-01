# Queens | Transit 02

Open Review/project.godot in Godot 4.8, press F5. Q/E or shoulder buttons switch sequences. Enter and Escape step forward and back. Use arrows or the left stick to walk Tina along a foreground strip at field scale. H hides both Tina and the header. The seven sequences are a contact sheet you can walk through. They do not simulate fares, street spawns, followers or production navigation.

![Background index](index.png)

Each row follows the master in reading order. All PNGs in Review/art are 640×360. Keep the master atlases for crops. Use signage and route bullets from game UI so a shared vehicle can serve either direction.

| Master | Left to right in index |
| --- | --- |
| rail | 7 Redbird, N, E, city bus |
| platform | Main Street, elevated Jackson Heights, Queensboro Plaza, Astoria |
| station | Jamaica, underground Jackson Heights, fare control, elevated transfer |
| flushing | Flushing club, optional food court, pool hall, basement restaurant |
| grounds | Malba, LIC warehouse, loading court, arcade stalls |
| connections | travel agency, service corridor, Whitestone bus stop, Jamaica bus stop |
| mezzanines | Jackson Heights, Astoria, Jamaica, LIC ticket halls |

## Use

These are scenic plates. Use them as short optional arrival views or as rear layers after lining them up to the room. Furniture in the image does not define a usable collision map. Do not resize a 640×360 painting to cover the three 896×576 arcade floors or remove the interactive FL02 stalls. Keep the 640×384 service corridor distinct from the outdoor court. Preserve window triggers 5 and 13. The new food court is an alternate study. Jamaica already has mall art. Malba and LIC views are optional location inserts. Do not change tenant state, Darius's stock or the Malba gate.

For the Flushing club, preserve the 448×320 world. The image origin at (-96,-40) puts the entrance at screen (320,328), Alex at (320,288), bouncer at (192,264), exit at (320,354). The new bar is on the left. Move its old bottom center (288,128) to line up with the painted counter, then check bouncer clearance. Never leave an invisible obstacle at the former bar. The dance floor must stay accessible.

Regenerate with Godot 4.8 from this folder using godot --headless --path . -s extract.gd. From Review run godot --headless --path . -s verify.gd and check for PASS. Source masters and extraction script are in GitHub. Keep this project isolated from game imports.

## Travel presentation lookup

Review/routes.json lists ten bidirectional presentation paths. Reverse a copy for the return journey. Select the service first, then normalize Flushing to main for rail or flushing for bus **only for the art lookup**. In particular, Q44 can target main. Keep the actual destination ID, existing flag handling, and arrival spawn from the chosen command. Q14 and Q44 share a bus interior. The Whitestone roadside study is for Q14. The transfer at Jackson Heights is shown in the review for orientation. A direct E journey does not need the 7 platform. Prefer one or two short inserts per trip with skip. Never require a player to step through this entire list. Use normal travel if an image is unavailable.
