# 0041: Alex's calls are resolved first and staged afterwards

## Status

Proposed (2026-12-24, James's Playtest 05 brief, section 4).

## Context

Calls for Backup need a phone request, an arrival, an impact and an exit, for ten contacts and
the six-contact ultimate, while most of the art is still being made. ADR 0037 keeps animation
length out of combat, and a skip must not charge, hit or pay twice.

## Decision

- `Battle` resolves a call exactly as before. `CombatScene` then stages the finished
  `BattleAction`, holding back the bars, numbers, message and turn order until the impact
  frame. The clock is frozen meanwhile, like any other presentation.
- One interface: `CallShot` (frames on named anchors, as data), `CallReel` (the running order)
  and `CallStage` (draws, skips, reports). A contact without finished art gets a generated shot.
- Shots are generated from the art manifest by `tools/build_call_shots.gd` into
  `data/kits/calls/`, because `docs/` isn't in the exported game.
- A charged call's request is staged with the charge announcement and its arrival when the
  charge goes off, so the wait stays the battle's. Alex's line moves to the request with it
  (`CombatKit.on_charge`); Influence is still spent when the charge goes off.
- Battle end waits for the reel, so the fight is settled and recorded once, after it.

## Consequences

- Playing, repeating or skipping a call gives the same fight; tests compare them.
- With no turn delay (tests, simulations) calls aren't staged at all.
- Anything that shows battle state live has to ask `CombatScene.is_result_pending()`.
