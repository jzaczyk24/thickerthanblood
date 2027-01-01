# Viktor | Gantry poses

The PNGs here are high-resolution art sources. Runtime sheets in assets/bosses/viktor keep all three existing idle cells and use 48×64 left-facing frames. Phase I takes source cells 2 through 8. Phase II uses cells 1 through 7. Phase III uses 2, 3, 4, 5, 6, 1 and 7. Cell numbering starts at one.

| Movement | Top row after idle | Bottom row |
| --- | --- | --- |
| I | guard, strike, hit | tie, beckon, sleeves, blood |
| II | guard, strike, hit | crouch, lunge, winded, point |
| III | guard, strike, hit | shout, lunge, winded, down |

Phase II guard and III winded now have their own regions. Preserve these mappings if regenerating resources. Existing single-frame clips use controller timing. No combat logic changed.

Before merge, import in Godot, sample each pose through the boss gallery and check foot anchors, hit flashes, transitions, Sergio on the left and Viktor on the right, and final down hold in Gantry. Verify that scripted beats actually request the specialty poses. Keep story, music and combat timings intact.
