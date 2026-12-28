# FL01 audio request: Flushing ambience

No new music. Exploration keeps `cash_only`. Each zone below is in the scene and silent until
a file exists at `assets/audio/ambience/<id>.ogg` (stereo OGG, seamless loop). It then fades
in over 0.8 s while the player is inside.

| File id | What it should sound like | Loop length | Where it triggers |
|---|---|---|---|
| subway_entrance | Turnstiles, rumble from below | 30 s | Around each of the four 7 entrances |
| bus_stop | Idling bus, doors, kneeling hiss | 45 s | Each bus stop |
| main_and_roosevelt | Dense intersection: traffic, voices, horns | 60 s | The corner |
| restaurant_exhaust | Kitchen vent, clatter | 30 s | Shanghai Johnny's, BBQ, dumpling house |
| shopping_arcade | Indoor shoppers, small radios | 45 s | Arcade ground floor |
| basement_restaurant | Room tone, dishes, low talk | 45 s | Arcade basement |
| pool_hall | Ball clacks, a radio, chatter | 45 s | Arcade second floor |
| loading_court | Hand trucks, compressor, echo | 30 s | The court |
| lirr_crossing | Train overhead, crossing rumble | 40 s | Under the LIRR on Main |
