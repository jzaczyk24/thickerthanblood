# 0024: Props are found through a contextual interact prompt, not captions

## Status

Accepted (polish pass, James's request of 2026-12-20: "Remove permanently visible floating object
labels ... Replace them with contextual interaction prompts.").

## Context

Placeholder props (`StoryProp`, `LootContainer`) drew their reviewer caption over the block at all
times: COFFEE, GLORIA PIZZA PLATE, JHS 194 GYM SHIRT (MORALES), carried items over Sergio's head.
Every 2002 level also opened with the F3 debug overlay on, which showed every `debug_only` label
(OpenStreetMap shop names, DebugName captions). The house read as a labelled set, not a home.

## Decision

- **One query.** `Player.find_interact_target()` returns what a press of Interact would use (the
  facing probe, point-blank hits, the in-front-wins rule from PR 42). `try_interact()` uses it, and
  so does the prompt, so the two can't disagree.
- **InteractPrompt** (src/ui/interact_prompt.gd), a CanvasLayer that `Level._ready()` adds to every
  level, so tool-built and hand-built scenes get the same one. Each frame it shows a key cap and a
  verb ("E Check", "A Talk") just above the target, or nothing. Hidden while any lock holds the
  controls (dialogue, menus, staged moves), for disabled targets and when the tree is paused.
- **Placement** in screen space: centred over `Interactable.get_prompt_anchor()` (owners answer:
  the drawn top of a `PlaceholderBlock` or `StoryProp`'s art, an NPC's head, the cart's handles),
  moved above Sergio's head if it would cover him, clamped on screen.
- **Verb** from `Interactable.prompt_verb`, else the owner's `get_prompt_verb()` (NPC "Talk",
  hand truck "Push"), else "Check".
- **Glyph** follows the last device: the interact action's key, or the pad's bottom face button
  (A, Cross shown as X, B on Nintendo pads).
- **Captions stay** in the scene as `DebugLabel`, in the `debug_only` group: F3 shows them to
  reviewers. The overlay itself now starts hidden everywhere.

## Consequences

- Props that aren't interactive (the coffee, the plate, the gym shirt) no longer say what they are.
  Until James supplies art they read as coloured blocks; listed in docs/MISSING_ASSETS.md.
- Interaction behaviour is unchanged: the same targets, the same reach, the same dialogue.
