# 0029: Which brothers are in a fight is encounter data

Status: accepted (2026-12-22, playtest 03)

`EncounterData.allies` lists the characters who fight beside Sergio; `solo` overrides it.
Alex joins `GameState.party` on arriving at any 2002 level where he follows Sergio, so his
HP/SP carry to the map, menus and the save. A new encounter is solo unless it says otherwise.
Defeat needs both brothers down.

The driveway enemies were retuned for two (James: "split the difference"). Seeded,
attack only, from full HP: Sergio ends with about 56 of 100 alone against the old
enemies, 86 with Alex against the old enemies, and 73 with Alex against the new ones.
`tests/sim/brothers_sim.gd` reruns the numbers.
