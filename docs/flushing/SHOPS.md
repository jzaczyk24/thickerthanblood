# Flushing shops | Playtest

Choose Development Slices → Flushing. From the Q14 at Union and Roosevelt, cross Roosevelt directly north from the arrival point, then turn right to Wushu Tea. For a shorter walk to Overtime Sports, use Pause → Development → Travel → Flushing / Main St (7) and head east on Roosevelt.

For Marlowe’s, walk east past Overtime Sports and Shanghai Johnny’s. Look for the burgundy marquee on the north side. Enter through the double doors. Follow the carpet to the far end and turn left for menswear or right for jewelry. The two counters have separate stock and share the party inventory.

Walk into a door or face it and press Interact (E or Space). Walk up to the register, face north and press Interact to shop. Cancel to leave the menu. Walk south over the arrow to return to the same block. Try buying tea, saving inside, then using Continue on the same slice and checking money, inventory and the exit.

| Street | Store | Stock for this pass |
| --- | --- | --- |
| Roosevelt Ave | Wushu Tea | Three Chillsteep flavors |
| Roosevelt Ave | Marlowe’s | Menswear, footwear and jewelry |
| Roosevelt Ave | Shanghai Johnny's | Tea and soda |
| Roosevelt Ave | Overtime Sports | Sporting goods template |
| Roosevelt Ave | Electronics dealer | Electronics template and resale |
| Main St near 37th and 38th | Main Street Deli | Existing deli stock |
| Main St between 39th and Roosevelt | Dumpling house | Tea and citrus soda |
| Prince St between 38th and 39th | Golden Dragon BBQ | Soda and raspberry tea |
| 41st Ave west of Main | Kowloon Bakery | Coffee, candy and tea |

The food counters use existing items at existing prices. Signature dishes need a menu and balance decision. No new dialogue, quests or story gates. RKO Keith's remains shuttered. The arcade and nightclub retain their existing interiors.

## Integration

Base commit `ab0bd17` includes Transit 01. Apply the eight-shop commit `50e437f` on top of Transit, followed by the Marlowe’s commit. Keep Party 01's follower changes when combining the branches. Check a full party and a solo leader at the counter and on the return sidewalk. The current build uses Sergio and Alex.

The storefront IDs in `tools/data/queens/flushing.json` match the keys in `tools/data/flushing_shops.json`. Keep `modells` as Overtime's internal ID. Each fixture is an image basename followed by x, y, width and height in floor pixels. The first fixture is the register. An optional `second` catalog and look turn the second fixture into another staffed register. Both staff lanes are solid up to the rear wall. Images sort at the lower edge of their collision footprint. Backdrops default to 640 by 384. Marlowe’s uses a 28 by 16 tile floor measuring 896 by 512 pixels. The camera shows 640 by 360.

Use Godot 4.8 in the project root. Regenerate scenes from the builder.

```sh
godot --headless --path . --import
godot --headless --path . -s res://tools/build_flushing.gd
godot --headless --path . -s res://tests/run_tests.gd -- test_flushing
godot --headless --path . -s res://tests/run_tests.gd
```

## Eight-shop verification

Godot 4.8 headless with `--fixed-fps 60` and an isolated user directory passed 1,286 tests with zero failures. The runner also logged certificate, dialogue and shutdown cleanup diagnostics. Rebuilding gave identical street, shop and neighborhood files. Rendered all eight rooms at native resolution. Simulated movement against the packaged PCK reached each counter and returned to the correct door. A separate Flushing slice walk crossed north from the bus and entered Wushu Tea. No hardware controller pass. The local universal macOS DEV ZIP has a verified ad hoc signature and no notarization.

## Marlowe’s verification

Godot 4.8 at fixed 60 FPS reported 1,286 passed and one failure in the Whitestone pizzeria music timing check. All 38 music tests passed at normal speed, including that check. The test process still logs certificate, dialogue and shutdown cleanup diagnostics. The nine-shop round trip and both department purchases passed. The extracted Mac DEV app passed signature verification and headless startup. Simulated movement in the packaged game data reached the store from the Main St 7 landing, bought the hoodie and lucky chain, and returned to the Marlowe’s sidewalk. Checked the marquee from the normal gameplay camera. No physical controller or four-person pass. Ad hoc signature only.
