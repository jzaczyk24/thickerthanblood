# 0009: Music plays from a second autoload, driven by a JSON manifest

Status: Accepted (2026-12-17)

## Context
Music has to keep playing across scene changes (street to shop and back, exploration to
combat and back, combat to Game Over to the title) and must never restart a cue that's
already playing. Scenes are freed on every change, so a player inside a scene can't do
that. James's soundtrack ships with `assets/music/cues.json`, which already records each
cue's title, tempo, bars, loop flag and render.

## Decision
- A second autoload, `MusicManager` (class `MusicManagerNode`, `src/audio/`), owns two
  `AudioStreamPlayer`s on a dedicated `Music` bus (`default_bus_layout.tres`) and
  crossfades between them. It loads each OGG render when it's first played.
- `cues.json` stays the single source of truth for cues; code reads it through
  `MusicManifest` and names cues by a key derived from the file name. Game-wide roles and
  fade times live in a `MusicConfig` resource; levels and encounters name their own cue
  in exported fields. No other code holds an audio path.
- Scenes ask for music by intent (`play_area`, `enter_battle`, `end_battle`,
  `play_game_over`, `play_confirmation`, `queue_transition`); the manager decides what
  that means (no restart, saved positions, holding a confirmation cue over a scene
  change).
- Fades and queued transitions run in `advance(delta)`, so tests drive time exactly.

## Consequences
- ADR 0006's "one piece of global state" now has a second, audio-only member. Like
  `GameState`, it never reaches into scenes, and tests make their own instances.
- `export_presets.cfg` must include `assets/music/cues.json` (it isn't a resource).
- Volume and mute are saved in `user://settings.cfg`, section `audio`, ready for an
  options menu.
