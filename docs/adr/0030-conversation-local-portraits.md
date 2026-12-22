# ADR 0030: Portraits are chosen per conversation

Status: Accepted (Whitestone playtest 04)

## Context

Ordinary Whitestone levels never gave their dialogue box a speaker-to-portrait
table, so Sergio had no face when talking to neighbors. A single table keyed by
speaker name also can't work for neighbors: several different people are
written as "Man", "Man 1" or "Clerk".

## Decision

`src/ui/dialogue_portraits.gd` holds two tables. `PARTY_2002` is the default
for any level that doesn't set its own (the 1990 rooms keep their 1990 faces).
`CONVERSATIONS` maps a dialogue file and a speaker name to an actor id, with
art at `assets/portraits/npc/<actor id>_<mood>.png`. The box applies the
conversation's entries on top of the level's table. A speaker with no art, and
narration, show no portrait.

## Consequences

New NPC art only needs the file in place. A new conversation with a generic
speaker name needs one entry. Dialogue files are unchanged.
