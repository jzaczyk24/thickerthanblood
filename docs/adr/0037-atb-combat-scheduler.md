# 0037: Combat runs on an ATB clock, on the same rules and the same gauges

Status: Accepted (James, 2026-12-26; proposed 2026-12-21, his ATB migration brief). Supersedes the "turns come
from a queue the system steps" part of ADR 0010; the work-and-speed arithmetic stays.

## Context
James asked to move combat from strict turns to an Active Time Battle system in the
spirit of FFVI and FFVII, adapted to what exists: four kits, firearms, enemy minds,
Volkov's three movements. It must be deterministic, independent of rendering, frame
rate, animation length and menu speed, offer Wait (default) and Active modes, and must
not become a second combat engine beside the old one.

The ADR 0010 timeline was already continuous time underneath: every fighter has work
left, the clock runs until someone's work reaches zero, faster fighters get there
sooner. What made it turn-based was only that the system stopped the clock at every
ready fighter and waited, so only one fighter could ever be ready.

## Decision
- **One scheduler.** `TurnTimeline` stays the single source of timing and becomes the
  ATB clock: work remaining is the inverse of the ATB gauge (gauge = 1 - work / fill),
  SPD is the fill rate, the quick/standard/heavy refill (70/100/140) is the ATB cost.
  New verbs: `advance(limit)` runs the clock exactly to the next event or the limit;
  `hold` keeps a ready fighter waiting without stopping the clock; `start_charge` spends
  work preparing an action; `finish_turn(..., recovering)` adds recovery during which
  the fighter is vulnerable. `next()` is `advance(INF)`.
- **Battle drives events, the scene drives time.** An enemy whose gauge fills acts at
  once through its existing AI (the scene may show its intent first; the clock is
  frozen meanwhile). A party member whose gauge fills joins `Battle.ready_party` and
  waits indefinitely; `select(member)` switches between ready members. Commands act for
  the selected member exactly as before. With `Battle.realtime` off (tests,
  simulations, bots) the clock jumps to the next event after every action: Wait mode
  with instant decisions, which reproduces the old turn order exactly, so every
  existing rule, test and simulation runs through the ATB scheduler unchanged. The
  combat scene sets `realtime` and calls `advance()` with a fixed simulation step.
- **A turn begins when the gauge fills**: guard ends, kits' turn-start hooks run, a
  stun or Double or Nothing's lost turn is spent then (a held turn hit by a stun is
  lost). The action executes when the command is confirmed.
- **Determinism.** Events happen at exact clock times; ties go to charge priority,
  then the longest wait, then encounter order. The scene accumulates real time times
  battle speed into whole fixed steps, so frame rate never changes the step sequence
  and battle speed only changes how many steps a second of real time holds (pacing,
  never balance). Presentations (an action's message, cut-ins, enemy intent) freeze the
  clock, so animation length never changes outcomes.
- **Modes (scene only).** Wait: the clock is frozen while a command menu is open for a
  ready member; Hold (Cancel on the top menu) closes it and lets time run with the
  member still ready. Active: the clock runs during menus; an enemy acting in between
  returns the menu to its top. Neither mode changes a rule, a reward or an encounter.
- **Action economy (data, opt-in).** `AbilityData` gains `charge_work`,
  `interruptible`, `priority`, `recovery_work` and `interrupt_work`; all default to 0
  so nothing charges or recovers unless authored. Charged party actions are queued
  closures of the normal command and go off by themselves; if the target is gone they
  retarget, else the turn comes back. Enemy telegraphs (ADR 0016) are the enemy-side
  charge: the time between windup and strike, still held until the party has answered.
- **Interruption** (`Battle.interrupt`) delays a charging party action or a held
  telegraph by `interrupt_work`, halved for bosses, divided by one more for every
  interruption that fighter already took this fight, and refused by moves authored
  `interruptible = false`. Nothing interrupts permanently.
- **Status durations** (`StatusData.clock`): purely protective buffs (defense,
  evasion, counters, dodges, surviving a fatal hit, prevention) run on beats of the
  clock (`TurnTimeline.BEAT` = a SPD 10 standard refill), so a slow fighter isn't
  protected for longer than a fast one. Everything else keeps counting the affected
  fighter's own actions: offense and debuffs (a number of actions, whatever the speed),
  damage over time and regeneration (the same total, so a fast fighter neither bleeds
  nor heals more overall). Taunts keep counting enemy actions. Explicit `clock` values
  override the automatic choice.
- **Fill-rate modifiers** come from kits (`CombatKit.atb_rate_percent`) and refill
  efficiency from statuses (`StatusData.recovery_percent`, at least -50%), so identity
  mechanics such as Running on Fumes or His Father's Son change the action economy
  rather than raw stats.

## Consequences
- Old behaviour is the Wait-mode, instant-decision special case, verified by the whole
  pre-ATB suite passing through the new scheduler.
- Enemy minds still see only resolved actions; a charge announcement is not an action
  for kits or minds, a player's menu is invisible to Battle, so neither Active mode nor
  menu speed can be read or punished.
- New exploit surfaces are bounded by construction: a held member never banks a second
  turn (holding keeps the gauge at full), refunds and advances clamp at zero work,
  a bonus action can't grant another, interruptions diminish.
- The 8-action turn-order strip stays as the projected order assuming everyone acts
  when ready; it is exact in Wait mode.
- Battle state is never saved mid-fight, so saves are unaffected; combat settings live
  in `user://settings.cfg`.
