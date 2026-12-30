# Flushing shops | Playtest

Choose Development Slices → Flushing. From the Q14 at Union and Roosevelt, cross Roosevelt directly north from the arrival point, then turn right to Wushu Tea. For a shorter walk to Overtime Sports, use Pause → Development → Travel → Flushing / Main St (7) and head east on Roosevelt.

For Marlowe’s, walk east past Overtime Sports and Shanghai Johnny’s. Look for the burgundy marquee on the north side. Enter through the double doors. Follow the carpet to the far end and turn left for menswear or right for jewelry. The two counters have separate stock and share the party inventory.

### Hold the Door

For the three exchanges, use Pause → Development → Darius fights → on before entering. This DEV control also adds him to the roster. It changes combat selection, so use the Flushing slice for the playtest. This branch still draws Sergio and Alex in the field. Darius appears in the portrait strip. When Party 01 lands, switch the roster check to actual field attendance and verify solo Darius and absent Sergio.

Leave the music audible. Walk around for six seconds after entering, then leave and return. The flute complaint, the five o’clock answer and the resignation joke rotate in order. The next index advances on the reply. Without Darius, Sergio complains once per save without advancing the pair’s rotation. Continue inside the store skips the entrance joke. The shop and map hide the strip while open.

Cue 27 is an original 40-second loop in `assets/music/marlowes/` with 16 bars at 96 BPM. The supplementary manifest keeps the V3 soundtrack unchanged. The store crossfades back to Cash Only on Roosevelt.

### Accessories and fragrance

The right register under Jewelry starts with 13 products, including the original four. The header shows Sergio’s next stock level. The pairs stay on sale once unlocked. Darius’s wholesale additions can extend the list. Prices and the new pairs are playtest values.

| Sergio level | First new piece | Second new piece |
| --- | --- | --- |
| 8 | Onyx Cufflinks (+8 counter points) | Pearl Pendant (+12% Charisma) |
| 18 | Pilot’s Chronograph (+15 accuracy) | Sapphire Band (+9 evasion points) |
| 30 | Platinum Tie Bar (+35% critical damage) | Emerald Brooch (+22% Charisma) |
| 40 | Black Diamond Ring (ignore 15% VIT) | Gold Calendar Automatic (12% bonus action, cannot chain) |

Sergio’s DigiTough Watch adds 10% unarmed damage. TXTR cuts confusion odds by ten percentage points. Its summon delay reduction stays dormant until Sergio has summons. Alex’s ChirpTec adds 15% to calls. Tina’s Tec150 has a provisional 10% chance per normal Triage charge to recover another. Darius’s Spring 110 adds 10% Luck and 10% Charisma.

Buy genuine Milano (+30% Charisma) at Marlowe’s. At Corpodega highlight Swing for Men (+20% Charisma), Blue Water, Le Man, 451 Degrees, Forever or Equestrian and press Q or the left shoulder button for a free test spray. Watch the cat. Buy and apply from Items, then check Status. One scent per member lasts through their next fight, including escape. Saving and solo encounters preserve a waiting ally’s scent.

Charisma boosts the wearer’s outgoing support healing, SP recovery and call damage. The strongest worn Charisma bonus stacks with one fragrance and a separate call bonus. A call that heals applies Charisma once. Ordinary strikes, revival, buff duration and item use are unaffected by Charisma. Other scents use the strongest matching passive.

Edit the accessory definitions in `tools/build_equipment_data.gd` and stock in `data/shops/marlowes_accessories.tres`. Rerun `tools/build_flushing.gd` after changing the catalog because the room embeds the stock table.

### Shopping

Walk into a door or face it and press Interact (E or Space). Walk up to the register, face north and press Interact to shop. Cancel to leave the menu. Walk south over the arrow to return to the same block. Try buying tea, saving inside, then using Continue on the same slice and checking money, inventory and the exit.

| Street | Store | Stock for this pass |
| --- | --- | --- |
| Roosevelt Ave | Wushu Tea | Three Chillsteep flavors |
| Roosevelt Ave | Marlowe’s | Menswear, footwear, accessories and Milano |
| Roosevelt Ave | Shanghai Johnny's | Tea and soda |
| Roosevelt Ave | Overtime Sports | Sporting goods template |
| Roosevelt Ave | Electronics dealer | Electronics template and resale |
| Main St near 37th and 38th | Main Street Deli | Existing deli stock |
| Main St between 39th and Roosevelt | Dumpling house | Tea and citrus soda |
| Prince St between 38th and 39th | Golden Dragon BBQ | Soda and raspberry tea |
| 41st Ave west of Main | Kowloon Bakery | Coffee, candy and tea |

The food counters use existing items at existing prices. Signature dishes need a menu and balance decision. The Marlowe’s asides add no quests or story gates. RKO Keith's remains shuttered. The arcade and nightclub retain their existing interiors.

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

## Music and banter verification

Godot 4.8 headless with fixed 60 FPS passed 1,288 tests with zero failures. All 38 music tests also passed at normal speed. The runner still logged cleanup warnings on shutdown. In the exported pack, simulated input from the Main St landing produced four successive visits in order 1, 2, 3, 1 with Cash Only restored outside each time. Captured the first exchange in Godot with music. Verified ad hoc signature and headless startup of the extracted Mac app. No notarization or hardware controller check.

## Accessories verification

Godot 4.8 at fixed 60 FPS passed all 1,296 tests. All 38 music tests passed separately at normal speed. Certificate, dialogue and engine cleanup diagnostics remain. Verified the extracted macOS DEV app’s ad hoc signature and headless launch. With simulated input and test money in the packaged game data, walked from Main St 7 to both registers, bought the hoodie and Milano, reopened at level 40, bought the Gold Calendar Automatic and returned to Roosevelt. Loaded Corpodega separately and verified the free tester, purchase and all four Swing reactions in Items. Checked all 21 Marlowe’s accessory counter entries and 17 Corpodega entries for panel overflow at 640 by 360. No hardware controller pass or natural level 1–40 economy playthrough.

See the [accessory catalog](ACCESSORIES.md) for proposed additions.
