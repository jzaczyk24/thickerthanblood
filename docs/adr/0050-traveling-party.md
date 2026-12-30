# 50. The traveling party is its own ordered list

Date: 2026-12-29. Status: Proposed (Party 01; James merges).

## Context

Four people can now be in the party, but only Alex ever walked behind Sergio,
and fights recruit allies into `GameState.party` as a side effect. Who has
joined, who is standing in the street and who fights are different questions.

## Decision

- `GameState.party` and its `CharacterState`s stay the only owner of stats,
  gear and progression. It is never reordered; Sergio stays first.
- `GameState.travel` (`TravelingParty`) holds the ordered ids of who walks,
  the first leading. Story attendance, the player's reordering and a
  development custom start change it. Fights, menus and scene changes do not.
- Encounters keep choosing their own fighters.
- `Level` adds a `FieldParty` wherever a `World/Alex` follower stands and the
  scene is not a story stage. The `Player` node never moves or changes; it
  wears the leader's sprites. Each `Follower` samples the leader's own path at
  its own distance, so nobody chases another follower.
- Saves gain an optional `travel` key; the version stays 2. Older saves derive
  Sergio, plus Alex if he had joined.
- A development custom cast (`travel.custom`, ignored by release builds) holds
  back scripted beats whose people are not there (`PartyGate`) and never adds
  them.

## Consequences

- A new story join is one call, `GameState.travel.join(id)`.
- A story absence is the flag `travel_absent_<id>`.
- A scene that needs someone in front uses `travel.stage` and `release`.
