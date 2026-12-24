# Optional challenges and personal weapon stories

James's request of 2026-12-19: the optional fights, training challenges and personal weapon
sequences from COMBAT_DESIGN.md and QUEENS_DEEP_CUTS.md, with rematches, completion tracking and
every reward reachable in play. Design: [ADR 0020](adr/0020-optional-challenges.md). Tests:
tests/unit/test_challenges.gd.

## Getting there

The brothers' car on 14th Avenue (Whitestone) has a second menu, "drive somewhere else in
Queens". For Astoria, Flushing, Jackson Heights, Jamaica and LIC it stops on the neighborhood's
street (ADR 0038); walk into the venue from there, and its door lets out onto the same street.
The EMS station and the underground card are driven into directly and let out at 14th Avenue
west. The rooms are PLACEHOLDERS in src/levels/queens/. Each plays that neighborhood's
exploration cue from docs/MUSIC.md (none for the two whose neighborhood the docs don't give).

| Room | Who's there |
|---|---|
| Astoria boxing gym | Retired boxer (lessons, mastery bout, exhibition), his sparring partner |
| Underground wrestling card | Promoter (ladder and rematches), the champion |
| Flushing club | Bouncer (lessons, mastery bout) |
| Jackson Heights restaurant | Owner (lessons, mastery bout) |
| Jamaica storefront | Darius (Paid in Full), the next tenant, PLACEHOLDER Jamaica teacher |
| LIC warehouse | Older tenant and three moving tenants (The Walking Stick), Darius's stock, PLACEHOLDER LIC teacher |
| EMS station | Tina's partner (Night Shift) |

## Challenges

All are friendly: losing puts Sergio back on his feet at 1 HP where he started, never game over.
A win that breaks a rule counts in the record but pays nothing.

| Challenge | Opens when | Rules | First counted win | Rematch |
|---|---|---|---|---|
| The retired boxer's exhibition | Astoria discipline mastered | Solo, bare hands, no items | The Golden Gloves; "He takes his time undoing the laces." / "Took you long enough, kid." | $50 |
| Underground card, bouts 1-3 | Previous bout won | One on one | $25 / $50 / $75 | $10 / $20 / $30 |
| Underground championship | Bout 3 won | One on one | Fold the World + $150 | $75 |
| Whitestone mastery | Mechanic's two lessons | Improvised weapon equipped (he hands you a steering wheel lock) | Whitestone tree step 3 | No |
| Astoria mastery | Boxer's two lessons | Bare hands, land 2 counters | Astoria tree step 3 | No |
| Flushing mastery | Bouncer's two lessons | Four opponents at once | Flushing tree step 3 | No |
| Jackson Heights mastery | Owner's two lessons | Use at least one item | Jackson Heights tree step 3, The Sunday Gravy | No |
| Jamaica mastery | Teacher's two lessons | PLACEHOLDER | Jamaica tree step 3 | No |
| LIC mastery | Teacher's two lessons | PLACEHOLDER | LIC tree step 3 | No |

The item menu's "Challenges (won/total)" row lists every challenge with its win-loss record and
whether it's won, open or locked; the footer gives the host, the rules and why it's locked.

### The retired boxer

"Superior decision-making and counters rather than excessive HP": 110 HP (the underground
champion has 170, the dev boss 420), intelligence tier 6, the boxer job, innate 28 counter and 20
evasion points, a PLACEHOLDER check hook and guard-breaking body shot, and `reads_patterns`:
repeat a move on him and his counter chance rises by 45 points ("Break a predictable pattern
before the counter").

Simulated against starting Sergio (no gear, Astoria trained, 120 fights each): a bot that only
attacks wins 0%; a bot that switches to Boxer style, varies its moves and guards when low wins
20%. The same 110 HP boxer at tier 1 without counters or pattern reading loses 99% of the time to
that bot. The underground champion (more HP, less brains) loses 40% to the same bot. All
numbers are first-pass tuning.

## Personal weapon stories

Tracked side stories (ADR 0019), shown under "Side stories".

- **The Walking Stick (Alex).** Help the older tenant with the relocation plan (he lends Alex the
  cane), finish three tenant moves, go back for the keys. The exchange is verbatim.
- **Paid in Full (Darius).** Secure the storefront, pick up Darius's stock at the LIC warehouse, bring
  it back. The next visit is the next morning: Darius's truck is out front and four boxes go on it
  (pick a box up, use the truck). The next tenant offers to pay; Sergio and Darius's lines are
  verbatim. Sets `darius_storefront_open`.
- **Night Shift (Tina).** Tina's partner at the EMS station hands her the light when her personal
  story ends. Sets `completed_tina_personal_story`.
- **His Father's Hands (Sergio).** Master all six disciplines (each mastery bout), finish Sergio's
  personal story (a PLACEHOLDER stand-in in the 2002 Morales apartment), then walk into the
  kitchen, as before.

## PLACEHOLDER, for James

- Every line except the verbatim ones above, every name (boxer, sparring partner, promoter,
  wrestlers, champion, teachers, tenants, partner), the room layouts and the bout stats.
- Jamaica and LIC teachers and their mastery rules (the docs don't name them).
- Tina's and Sergio's personal stories are one PLACEHOLDER step each.
- The Walking Stick skips "early in the warehouse story" and "after the funeral"; Paid in Full's
  "secure his Jamaica storefront" is one talk. Those gates belong to the main story.
- Prize money, rematch pay and the 1 HP friendly-loss rule are my guesses.

## Questions for James

- Where is the underground wrestling card held, and where is Tina's station?
- Should the exhibition and the title match play the boss cue (`you_got_a_problem`) instead of
  the regular battle cue?
- Is the stand-in car menu fine until the neighborhoods are built?

## Missing art

48x64 overworld sprites for everyone above; the boxing gym, club, restaurant, storefront,
warehouse, wrestling venue and EMS station interiors; battle sprites and portraits for the boxer,
sparring partner, wrestlers, champion and mastery opponents; Darius's truck and the boxes.
