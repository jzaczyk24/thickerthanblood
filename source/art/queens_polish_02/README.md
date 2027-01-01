# Queens polish 02 | Claude integration

![Cast and bus poles at twice game scale](review.png)

Pair with PR 120. Copy selected PNG, JSON and OGG files to production, keeping this review directory ignored by Godot. Update source builders and regenerate. No runtime changes in the handoff.

## Cast

All are idle poses, 48 by 64, bottom center, feet on row 60. Keep scene IDs, prompts, flags, dialogue, schedule and quest logic. Treat new appearances as proposals.

| Scene | Assignment |
| --- | --- |
| astoria_gym | Boxer is the retired teacher per queens_boxer.txt. Use astoria_coach for conversation. Use PR 120's blue guard for SparringPartner and keep red for ring action only. This supersedes the two static ring assignment. |
| jackson_heights_restaurant | Owner teaches food use. Use jackson_owner instead of the provisional martial arts sprite in 120. |
| jamaica_storefront | Teacher uses jamaica_teacher. NextTenant uses next_tenant with existing visibility gate. |
| lic_warehouse | Teacher uses lic_teacher. Map TenantMove1 through TenantMove3 to move1 through move3. OlderTenant uses older_tenant. Use older_tenant_empty only while Alex has the borrowed cane. Restore on return and verify reload at every quest stage. |

## Signs

Use stop_blue at maintained stops, stop_green on older corridors and stop_steel around industrial LIC. Each 24 by 84 texture uses base (12,84) and a clear panel centered at y 32.5. Use BusStop.routes in tools/queens_crowd_builder.gd. The generated poles currently have no assignments. Test Q14 and Q44 in the existing confirmed network. Do not advertise those routes at unrelated stops. Leave unknown assignments pending stop-specific period evidence. Verify label width, queue clearance and interaction reach.

## Moving traffic pilot

traffic/ has four candidate tables derived from fef5076 neighborhood resources at 32 pixels per tile. Each runs one centered stream per axis at one controlled junction. Seven tiles include sidewalks. Do not transplant the wider Flushing lane offsets. Directions are gameplay proposals, not verified historical street directions.

| Map | Test junction | Flow |
| --- | --- | --- |
| Astoria | 31st Ave and 31st St | east and north |
| Jackson Heights | 37th Rd and 75th St | west and south |
| Jamaica | Jamaica Ave and Parsons Blvd | east and south |
| LIC | 49th Ave and Vernon Blvd | west and north |

Refactor TrafficDirector to load per-map data before indexing lanes. Keep Flushing as default and guard Q14 departure and bay access when absent. Reuse FL02 skins, pivots and pass sounds. Check each lane against actual road paint, parked cars, player spawns, arrival markers, columns and all crossing routes. Shorten or reroute blocked spans. Yield to pedestrians throughout, including secondary intersections. Test camera-edge spawning, simultaneous approaches, followers and full stops without pushing, clipping or deadlock. Keep 165th pedestrian-only. No autonomous traffic inside Gantry or Malba.

## Sound proposals

Six original synthesized mono Vorbis effects at 32 kHz. Audition below music on the effects bus. Avoid overlapping train events, pause on interior transitions and stop on scene exit. Preserve the score and dialogue mix.

| File | Trigger |
| --- | --- |
| astoria_n_pass | 12 s one-shot on 31st St near steel, stagger 55 to 100 s |
| roosevelt_7_pass | 15 s one-shot over Roosevelt, stagger 65 to 115 s |
| jamaica_air_brakes | 6 s one-shot at a bus stop on arrival only |
| gym_bag | 5 s one-shot during bag work only |
| lic_river | 24 s loop by the waterfront, fade inland and out before finale |
| warehouse_fan | 18 s loop inside warehouse near ventilation |

Run traffic, crowd, travel, challenge and save regressions plus full suite. Return controller footage of each junction, cast and sign captures, audio review and signed development build in an integration PR. Report any unverified directions or route assignments.
