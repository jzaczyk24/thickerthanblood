# Thicker Than Blood | Combat design

**Draft 0.5 · Queens, 2002 · Full story spoilers**

[Story bible](STORY_BIBLE.md) · [Data schemas](DATA_SCHEMAS.md) · [Music](MUSIC.md) · [Gantry Plaza](#gantry-plaza)

Four people, four different questions every turn. Sergio decides who needs him. Alex decides whose favor is worth calling in. Darius decides whether to risk one more hit. Tina decides how much trouble she can afford to let happen.

This is a design target. SP costs, percentages, timing and meter rules below are first-pass playtest values. Keep them in data. The player should be able to finish the story without clearing every neighborhood.

## One difficulty

> For a game about what family means, you better fucking know your found family

James Zaczyk, creative direction

Every player faces the same encounter rules. No difficulty selector, hidden adjustment after a loss, or scaling enemy HP to match the party. A boss earns its reputation through the decisions it makes. Give it enough health to show its tactics. If a player builds Darius well enough to finish the fight in three turns, let the fight end in three turns.

A player who follows the main story and understands the crew can beat Volkov. That should be a hard fight. Someone who spent evenings in Astoria, ate with the crew and helped people across Queens should have more ways to win. Keep the tools for answering every mandatory threat on the main path. Optional relationships reward the time spent together.

### What the player learns over dinner

| Time spent | What changes in battle |
| --- | --- |
| Darius | He opens up wholesale connections and better equipment. Practice together reveals when to protect Heat and when to cash it out. His pair attacks give him safer openings. |
| Tina | She becomes more efficient at healing. Relationship milestones improve interventions and defensive coverage. Teach players to reserve charges before a crisis. |
| Alex | More people answer the phone. Existing contacts get stronger. Leadership upgrades give him more control over who gets to act next. |
| Sergio | Neighborhood teachers expand his styles and give him ways to cover a missing role. Learning first aid matters when Tina is the one on the ground. |
| All six pairs | Shared meals, favors and side stories unlock the [combination attacks](#relationships). Give the others reasons to spend time together even when Sergio is elsewhere. |

**The payoff at Gantry.** Volkov marks Tina. One player burns through expensive items trying to recover after every hit. Another has Sergio step in with I Got You. Alex pulls Darius forward in the queue. Darius spends a full Heat meter while Tina still has time to patch Sergio up. Same attack, same stats, same rules. The second player saw what four people could do with the next opening.

### Accessibility

Offer adjustable text speed, remappable controls, animation skips, readable status descriptions and frequent safe saves, including before major fights. Pair color with icons and text for target warnings, queue changes and status effects. Give players time to inspect the forecast. Skips must preserve the decision window, announced targets and outcomes. All options are available from the start and leave combat rules unchanged.

## Turn order

Show the next eight actions, including repeated portraits. Preview the revised queue when the player highlights a move or target. Give delayed turns a ghost of their original position. Show the source and remaining duration of each status on inspection. Pause the clock during command selection, dialogue and animations.

| Command | Decision |
| --- | --- |
| Attack | Hit one target and recover 5 SP on contact. |
| Skills | Spend SP. Preview damage range, recovery and status chances. |
| Signature | Change style, call a contact, inspect Heat or set medical orders. |
| Guard | Halve incoming damage until the next turn and restore 10 SP. |
| Item | Spend a turn and an item. Food restores HP, drinks restore SP. Preview both effects of Turbolixr. |
| Ultimate | Spend the character’s full meter. Show the missing condition when unavailable. |
| Escape | Leave eligible encounters. At Gantry offer a separate return to the pre-fight save. |

**Scheduling prototype.** Each actor starts with 100 work remaining. Advance time until the next actor reaches zero, subtracting elapsed time × effective SPD from everyone. Resolve ties by longest wait, then stable encounter order. Refill the actor with 70 work for quick actions, 100 for standard, 140 for heavy. Recalculate from remaining work when speed changes. A speed buff changes the forecast immediately. It never erases progress already made.

- Advance or delay shifts remaining work by 35, clamped to 0–160. An immediate turn brings a normal turn forward. It cannot duplicate it. Bonus actions cannot grant another bonus action.
- Unless specified, effects last two turns of the affected actor, ticking at the end of their turns. Matching effects refresh. Opposing speed effects offset each other. A cleanse removes harmful effects, a dispel removes benefits. A stun loses one action, followed by one action of stun immunity.
- A broken guard exposes the target to the next hit. Stagger delays the target once and opens a finisher window until its next action. Bosses can be delayed, exposed and slowed. Replace instant kills and forced removal with heavy damage against bosses.
- Resolve protection, hit or dodge, damage, fatal protection, then medical reactions. Trigger each reaction once per incoming action. A multi-hit animation grants one base meter gain. No recursive counters.
- At zero HP, drop out of the queue until revived. Defeat follows when nobody is standing after reactions. A revived ally rejoins with 100 work. Victory cancels pending enemy actions.

### Attributes and equipment

Use existing health, stamina, attack, defense and speed as HP, SP, STR, VIT and SPD. TEC governs accuracy, healing and status application. LCK governs criticals, evasion and secondary effects. Start with the [existing damage rule](DATA_SCHEMAS.md) applied once per move per target, then divide the result across cosmetic hits. A dozen animation frames should never pay defense twelve times.

| Starting aptitude | HP | SP | STR | VIT | SPD | TEC | LCK |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Sergio | A | B | A | A | B | B | B |
| Alex | A | A | B | B | C | B | B |
| Darius | D | C | A | D | S | A | S |
| Tina | B | S | C | B | B | S | C |

Clothes, shoes and accessories modify these baselines. Show a queue preview when changing speed gear. Leave room for a defensive Darius build or an aggressive Tina. All four can land the winning hit.

## Equipment

The full game gives each character seven regular slots and a separate optional holster. There is no shield slot. The prototype currently supports one clothing piece, one weapon and one accessory. When expanding existing saves, put jackets in Top and the equipped accessory in Accessory 1. Preserve the weapon and leave the new slots empty.

| Slot | Examples | What to compare |
| --- | --- | --- |
| Headgear | Fitteds, beanies, caps, motorcycle helmets | VIT and status resistance |
| Top | Tees, hoodies, shirts, leather jackets, suit jackets | VIT and damage reduction |
| Bottom | Jeans, cargos, dress pants, track pants | VIT and SPD |
| Footwear | Shoes, boots, sneakers | SPD and evasion |
| Accessory 1 | Watches, chains, rings, sunglasses | Passive abilities |
| Accessory 2 | Same pool as the first slot | A second passive and how it interacts with the first |
| Weapon | Melee weapon | Leave empty to fight unarmed |
| Holster | One handgun or a Taser | Independent of the melee slot |

A hoodie and a jacket compete for one slot. Each piece works independently. No required sets, durability or randomized stat rolls. A $150 leather jacket can protect you better than a $5,000 suit. Once acquired, a look stays available as a cosmetic override. Only equipped gear supplies stats and abilities. Show both the worn item and the appearance in the menu.

### Ettore’s Watch

*An understated gold automatic. The crystal is scratched. It still keeps perfect time.*

Give the brothers **one** watch after Ettore’s death. Put it in shared inventory. Only Sergio or Alex can wear it. Either can hand it to the other between fights. It takes one accessory slot and cannot be sold, discarded or duplicated. Leave the first choice to the player.

- **+10% to all base stats.** Apply once to base maximum HP, maximum SP, STR, VIT, SPD, TEC and LCK before other equipment and buffs. Equipping it grants no free healing or SP.
- **Automatic interception.** When another living party member drops from at least 25% HP to below 25%, the wearer steps in for the next interceptable single-target attack against that ally. Show the wearer’s portrait beside the protected ally. At Gantry, leave Volkov’s target visible so the player can see who he picked and which son will take the hit.
- **Timing to playtest.** Mark the ally after fatal protection and before Stabilize. If Tina patches them up, the promise still stands. Allow one pending interception per ally. Remaining at low HP cannot renew it. Clear it on either participant’s knockout or at battle end.
- Resolve deliberate cover such as I Got You first. If it takes the hit, leave the watch ready. Otherwise consume the mark once for the entire incoming action, even on a dodge. Never redirect twice. Group damage and damage over time bypass cover without spending it.

**Gantry example.** Alex wears it. Darius drops to 22%. Tina spends a charge on Stabilize. Volkov marks Darius for Neutralize. Alex will take it, so Sergio can spend his turn covering Tina. Give the watch to Sergio instead and he can protect Darius while Alex spends both accessory slots on his contacts.

Keep Made in Queens available regardless of equipment. The player should never have to take his father’s watch off Alex to use Sergio’s ultimate.

### Accessory prototypes

Treat the numbers as first playtest values. Show the affected actions in the comparison panel, especially when only one character can use a benefit.

| Item | Passive |
| --- | --- |
| Digital Shock Watch | +15% unarmed damage. |
| Swiss Automatic | +20% to damage and recovery from Alex’s calls. Fixed outcomes such as removing a foe stay fixed. |
| Gold Cuban Link | Enemies are more likely to target the wearer when choosing their next target. |
| Mirrored Aviators | Immunity to Blind. |
| EMS Trauma Shears | Healing items used by the wearer restore 50% more HP. |
| Lucky Subway Token | 10% chance of a bonus action after a normal action. Cannot chain. |
| Diamond Studs | +10 percentage points to critical chance. |
| Rosary | Survive a fatal blow at 1 HP once per battle. Resolve before Tina spends charges on Emergency Response. |
| Two-Way Pager | Backup arrives one turn sooner. Instant calls stay instant. |
| Knicks Championship Ring (1973) | Immunity to Despair. *You’ve suffered enough.* |

### Sample loadouts

| Build | Headgear | Top | Bottom | Footwear | Accessories |
| --- | --- | --- | --- | --- | --- |
| Sergio · Street Brawler | Black fitted | Heavyweight hoodie | Cargo pants | White Uptowns | Digital Shock Watch and Gold Cuban Link |
| Alex · The Underboss | Empty | Italian suit jacket | Tailored trousers | Italian loafers | Swiss Automatic and Two-Way Pager |
| Darius · Glass Cannon | Durag | Throwback jersey | Baggy denim | Basketball sneakers | Diamond Studs and Lucky Subway Token |
| Tina · Combat Medic | EMS cap | EMS duty jacket | Tactical trousers | Duty boots | EMS Trauma Shears and Rosary |

## Grail items

These are optional reward pitches. Keep the story clearable without them. See [Ettore’s Watch](#ettores-watch) for the shared heirloom and [the handgun collection](#handgun-collection) for his .45.

### Personal pieces

| Piece | Where it comes from | Effect |
| --- | --- | --- |
| Morales Family Rosary | Sergio revisits the apartment. He remembers his mother’s hands on the worn beads. | Sergio survives a fatal hit at 1 HP once per battle and recovers all SP. Shares the ordinary Rosary’s save. |
| Ettore’s Signet Ring | Alex settles his father’s outstanding obligations around Queens. The initials inside are almost illegible. | Alex starts at full Influence and has better odds when terms are possible. |
| Darius’s First Chain | Darius’s relationship arc. It’s gold plated. He’s had the money to replace it for years. | Darius keeps half his Heat on a clean hit, rounded down. Spending Heat still empties the meter. |
| Tina’s First Responder Badge | Tina’s relationship arc. She remembers every name from that shift. | Tina’s first Emergency Response each battle costs no charges, even if she starts the emergency at zero. |

### Around Queens

| Neighborhood | Find | Effect |
| --- | --- | --- |
| Whitestone | Whitestone Athletic Club Jacket | Counter after successfully covering an ally. |
| Flushing | King of Main Street | Recover SP when stripping an enemy buff. |
| Jackson Heights | Last Train Home | Advance the wearer’s turn when a teammate falls. |
| Astoria | The Golden Gloves | Equip in Weapon. Counts as unarmed and ignores 30% of defense. |
| Jamaica | Jamaica Avenue Exclusive | Darius earns one additional Heat on a critical, capped at five. |
| LIC | Local 912 Work Boots | Resist all knockback, stagger and turn delay. |

### Collectibles

Use fictional designs that belong in 2002. Treat later sneaker references as inspiration only. Keep reward values open for testing.

| Find | Effect |
| --- | --- |
| Deadstock ’85s | Guarantee a critical on the opening strike. |
| Paris Low | Improve rare drop odds. |
| Pigeon Grey Runners | Increase evasion while outnumbered. |
| Six-Inch Construction Boots | Increase kick damage and stagger. |
| Snow Beach Pullover | Prevent fear and intimidation. |
| Purple Tape Edition | Deal extra damage to an isolated enemy. |
| The 41 | Build accuracy and critical chance on consecutive turns. |
| Queens 1683 | Increase relationship experience. |
| 1986 Championship Ring | *It gets by Buckner.* Once per battle, an enemy left alive below 5% HP after the wearer’s attack fumbles the recovery and loses the remaining HP in that bar. Respect phase boundaries. |

## Melee weapons

The weapon slot sets the rhythm of a fight. Compare recovery in the queue, show which passives apply to the selected action and let the player preview an empty slot. Bare hands must carry Sergio through Gantry even without his personal unlock. The holster is independent.

| Family | Damage | Speed | Stagger | Specialty |
| --- | --- | --- | --- | --- |
| Unarmed | B | S | C | Combos, counters and SP recovery |
| Fist weapons | A | A | C | Critical hits and defense penetration at the cost of defensive options |
| One-handed blunt | A | B | A | Disarming and flexible recovery |
| Two-handed blunt | S | D | S | Guard breaks and crowd control |
| Blades | A | A | D | Bleeding and pressure against lightly armored targets |
| Defensive | C | B | A | Interception and incapacitation |
| Improvised | Varies | Varies | Varies | Item-specific tricks |

Use quick recovery for bare-handed basics, standard for the nightstick and heavy for the sledgehammer. Explicit skill timing wins. Sergio can learn every family. Alex favors one-handed blunt weapons and handguns. Darius favors unarmed, fist weapons and blades. Tina uses defensive gear, batons and suitable improvised items. She refuses lethal blades and firearms. Personal weapons stay with their owners.

### Ordinary finds

Each entry gives the reason to keep the piece. A new neighborhood should add a choice even if the player likes their current weapon.

| Family | Weapons and effects |
| --- | --- |
| Unarmed and fists | Bare Knuckles restore extra SP on contact. Boxing Wraps raise combo damage. Leather Gloves strengthen counters. Weighted Gloves add stagger. Brass Knuckles bypass part of defense. Imported Fighting Gloves raise critical chance. |
| One-handed blunt | Wooden Baton adds stagger. Tire Iron punishes protected foes. Police Nightstick improves disarms. Claw Hammer raises critical damage. Lead Pipe adds heavy stagger. Black Walnut Cane improves counter chance. |
| Two-handed blunt | Wooden Baseball Bat balances damage and recovery. Aluminum Baseball Bat adds stagger. Hockey Stick improves sweeps. Crowbar damages guard. Sledgehammer trades speed for raw power. Demolition Hammer always damages guard on contact. |
| Blades | Pocketknife recovers quickly. Box Cutter trades damage for bleeding. Switchblade raises critical chance. Hunting Knife hits one foe hard. Stiletto pierces defense. Straight Razor punishes bleeding targets. |
| Defensive | Heavy Flashlight improves accuracy. Collapsible Baton improves disarms. Reinforced Flashlight adds stagger. Rescue Tool breaks guards. Training Baton improves counters. |
| Improvised | Rolled-Up Newspaper can blind. Frozen Turkey adds heavy stagger. Pool Cue improves precision. Umbrella raises evasion. Folding Chair punishes stunned enemies. Snow Shovel improves sweeps. Steering Wheel Lock damages guard. Boombox can confuse. |

### Neighborhood gear

| Find | Slot | Playtest rule |
| --- | --- | --- |
| [JHS 914 Gym Shirt](QUEENS_DEEP_CUTS.md#whitestone) | Top | +5 VIT, +5 SPD and resistance to intimidation. *The lettering is peeling. Your last name is still on the tag in permanent marker.* |
| Forty Seconds of Anti-Skip | Accessory | Prevent interruptions during preparation. Stun still works. Occasionally display LOW BATTERY on victory. The sellable CD player has no passive. |
| The International | Accessory | Alex’s first successful call costs one less Influence, minimum zero. Preview the discount. |
| 100% Genuine | Accessory | *According to the gentleman who sold it to you.* Enemy appraisals return false information. Better odds when bluffing. Worth $12, excluded from bulk sales. |

Buy ordinary equipment at [Modell’s](QUEENS_DEEP_CUTS.md#flushing). Keep [electronic valuables](QUEENS_DEEP_CUTS.md#electronics) out of all slots and combat menus. No passive bonuses, even on legendary drops.

### Neighborhood grails

#### La Chancla

*Size 7. Floral pattern. Covered in blood.*

Find it in Jackson Heights after [The Wedding Tape](QUEENS_DEEP_CUTS.md#jackson-heights). One-handed blunt. It always connects against a valid target anywhere on the field, adds 25 percentage points to critical chance, inflicts heavy intimidation and cannot be disarmed. The throw returns it to the wielder.

> **Tina**  It's covered in blood!
>
> **Sergio**  That's how you know it works

**Cuando Lleguemos a Casa.** Apply Dread to all present enemies. Show a countdown on each portrait. At the end of each target’s third subsequent turn, resolve one unavoidable hit. No dodge, counter or new accuracy check. Reapplying cannot stack hits or postpone the original deadline. Clear on defeat, surrender, escape or the end of a boss phase. Respect normal damage caps. *You knew this was coming.*

#### Other neighborhood grails

**The Golden Gloves · Astoria · Fist weapons**

*The leather is cracked. The stitching has been repaired three times. The man who wore them went 38–2.*

Finish the retired boxer’s lessons. Beat him in a solo exhibition with bare hands, no items and no backup. Make this one of the hardest optional fights in Queens. When he loses, he takes his time undoing the laces. “Took you long enough, kid.”

Occupies Weapon and counts as unarmed for skills and accessories. Ignore 30% of defense. Each consecutive successful attack adds 5% damage up to 15%. A miss resets the streak. A successful counter advances the wearer once per incoming action.

**The Shop Steward · LIC · One-handed blunt**

*A framing hammer. D.S. is stamped into the handle, somewhere under forty years of concrete dust.*

Finish the DiStefano Construction story. Learn who swung this hammer alongside Ettore back when the two of them still spent their days building things. Counter after covering an ally, deal extra damage to an enemy targeting an ally below 25% HP and restore 5 SP on breaking guard. During Site Clearance the wearer taps the handle twice. The crew hits the marked target’s guard first. The jacket and hammer together still give one counter.

**The Kid · Flushing · Two-handed blunt**

*White ash. Black lettering. A faded number 8 on the knob. Somebody wrote “Believe” underneath the tape.*

Finish the baseball story near Shea. The Gary Carter tribute builds STR by 5% per consecutive connecting attack, up to 15%. Every fourth consecutive connection is a guaranteed critical. Reset the count on a miss. Criticals ignore Guard. Record a clean wooden crack and a few bars of original ballpark organ on a knockout.

**The Heavyweight · LIC · Two-handed blunt**

*A demolition hammer from a building that no longer exists.*

Finish the waterfront construction story. Massive STR, severe SPD penalty and heavy recovery. Break an ordinary guard on contact. Build double stagger against bosses. A guard break deals splash damage once. Splash cannot trigger another splash.

**Sunday Best · Whitestone · Blade**

*An imported Italian straight razor with a mother-of-pearl handle. The barber who owned it shaved three generations of the same families.*

Finish the barber’s story. Keep the shop open for gossip and side leads. Criticals inflict Bleeding and raise evasion until the wielder’s next turn. Hitting an already bleeding target advances the wielder once per action. Darius can ride the extra tempo as long as he protects his Heat.

**The Sunday Gravy · Jackson Heights · Improvised**

*A cast-iron skillet. Older than everyone in your party. Better maintained, too.*

Finish the restaurant owner’s lessons. Food served by the wielder restores double HP. Use the stronger healing multiplier if Trauma Shears are equipped. Immune to disarming. Hits can stun. Give every critical a ludicrously loud **CLANG**.

**Fold the World · Queens · Improvised steel folding chair**

*A “souvenir” from the Stag Lodge from the night Tank Malone declared himself Fold the World champion.*

Beat the underground wrestling champion. Under the seat, in orange paint, put **FTW · 5/14/98**. The event was [It Ain’t Seinfeld](https://ecwwrestling.com/champions). Let the initials do the work in the inventory.

Hits raise threat and deal bonus damage to incapacitated opponents. Unlock **BAH GAWD** for 18 SP, a heavy single-target swing. Against a staggered boss, spend the finisher window for the same damage bonus. Save the full metallic crash for impact. The ordinary Folding Chair stays in shops.

### Personal ultimate weapons

These are optional endgame choices. Give the player a reason to go back to a familiar place after the practical problem there has been solved.

#### Sergio · His Father’s Hands

*He taught you more than you realized.*

Complete Sergio’s personal story, master every neighborhood fighting discipline and revisit his childhood home. See [the lesson in 1990](STORY_BIBLE.md#his-fathers-hands). The empty Weapon slot now reads **His Father’s Hands**. This is a permanent mastery. Equipping a weapon suspends it. Unequipping restores it. It cannot be sold, taken or disarmed.

- Inherit the passive proficiency bonuses of mastered families on unarmed attacks. Cap combined offense at +20% damage and 30% defense bypass. Exclude item effects, exclusive moves and extra actions. Keep bare-hand speed.
- Counters restore 5 SP on contact. The first successful interception after each normal Sergio turn earns a second Made in Queens mark, the sole exception to its one-mark limit. Cap at four. One incoming action can never award more than two.
- For Made in Queens, keep the watch adjustment. Finish with the little combination his father taught him. If the fight ends, Sergio turns and offers a hand to the nearest kneeling friend. No free revive.

**Gantry loadout.** Black fitted, heavyweight hoodie, cargo pants, white Uptowns. His Father’s Hands, Morales Family Rosary, Ettore’s Watch. Empty holster. All three parents are with him. Keep the same ending available if Alex wears the watch.

#### Alex · The Walking Stick

*Black walnut. A brass ferrule. Somebody’s put a rubber tip on it so it won’t mark up the good floors.*

**One-handed blunt · Alex only.** Early in the warehouse story an older tenant lends Alex his cane to point out which businesses are missing from the relocation plan pinned high on the wall. Alex circles the names. After the funeral, finish every tenant move and go back for the last set of keys. The man has a new cane. Alex is still carrying the old list.

> **Alex**  I got everybody on here squared away.
>
> **Tenant**  I know. You called me six times.
>
> **Alex**  You want this back?
>
> **Tenant**  Keep it. You’re gonna find more names.

**I’m Here.** When Alex Guards, choose another standing ally. He takes the next interceptable hit for them before his next normal turn, with Guard applied. If he takes the hit, earn one Influence and tick one cooling contact down by one Alex turn. Choose the contact in the phonebook when guarding. Show the revised availability. If nobody is cooling, the cover still works.

He spends a turn he could have used to make a call. At full Influence he still has a reason to step in. Resolve this deliberate cover before Ettore’s Watch. Show a single chosen protector when it overlaps I Got You. A miss spends cover but earns nothing. No Influence for calling, no cooldown below zero and no free call.

**Everybody Eats.** Alex sets the cane against the wall and takes the heavy end of a table as the crew arrives. The phone rings in his pocket. Somebody else picks it up.

#### Darius · Paid in Full

*Gray work gloves. Black rubber palms. A strip of masking tape across each wrist says DARIUS in somebody else’s handwriting.*

**Fist weapons · Darius only.** Secure his Jamaica storefront and get his stock out of LIC. Come back the next morning. Darius’s truck is already there. Spend a short playable stretch loading the next tenant’s boxes. The tenant offers to pay him. Darius checks the invoice, writes PAID IN FULL across the bottom and hands it back. The gloves are the first thing he puts on the shelf in his empty store.

> **Sergio**  You gonna sell those?
>
> **Darius**  You see a price on ’em?

**Put It on My Tab.** At three or more Heat, spend exactly three to advance another standing ally by 35 work and give their next ordinary damaging action a guaranteed critical against one chosen target. Quick recovery for Darius. Show both queue changes and the Heat bonuses he’ll lose before confirmation. No self-target, stacking, bonus action or Heat gain from the handoff. Expire after the recipient’s next normal turn, even if they Guard. Exclude guns, calls, counters and ultimates.

At five Heat he can keep dancing, cash out Everything Must Go or drop to two so Tina moves ahead of a lethal attack. She can use the turn to heal and let the critical expire. Darius’s First Chain never refunds voluntary spending. The gloves count as unarmed for the Digital Shock Watch.

**Everything Must Go.** Keep the chain handoff and scuffed sneaker. Before the beat drops, he tightens the tape with his teeth. The first time through, let the player see his name.

#### Tina · Night Shift

*A battered six-cell flashlight. The initials of half a dozen EMTs are scratched into the casing. They used to pass it to whoever was going out next.*

**Defensive · Tina only.** Finish Tina’s personal story. On the way out, her partner hands her the light. Leave enough space beside the other initials for hers.

A successful incapacitation restores one Triage charge up to three. A successful disarm restores 5 SP. Guard can cover one chosen ally against the next interceptable hit before Tina’s next normal turn. Take 25% less damage on that interception after Guard. When another ally crosses below 25% HP, advance Tina once between her normal turns. A group hit advances her once. Reactions cannot recharge Triage. A boss delay alone never counts as incapacitation. Her holster remains available for the Taser.

### Shared weapon rules

Resolve streaks, advances and resource awards once per action, regardless of hit count or targets. Use the existing 35-work advance. An advance can bring a turn to zero work but never creates a turn. Merge duplicate counters. Apply the strongest duplicate passive. Keep existing meter caps and phase boundaries.

## Firearms and escalation

**“DELETE THIS ONE GUY NOW”** is the temptation. Before confirming Fire, show the target, the next eight actions and every known opponent who will get a free draw. Keep concealed weapons hidden until revealed. The player knows what firing permits, even when they don’t know who’s carrying.

### One shared encounter state

| State | How it starts | What changes |
| --- | --- | --- |
| Unarmed | No handgun has been drawn. | Either side can spend a full turn drawing first. |
| Threatened | The first handgun clears its holster. | Roll morale once against the opposing side. Every further manual draw still costs a turn. Anyone can choose to holster without firing. |
| Shots Fired | The first shot leaves the barrel, even on a miss. | Resolve the shot. All surviving, conscious combatants on both sides with a holstered handgun draw for free. Preserve queue positions. |

Draw and Fire are separate actions. A free draw gives no attack, ammunition, reload or extra turn. Never return a disarmed weapon, ready a Taser or force anyone to shoot. The first discharge grants the free draws once. Later holstering, disarms, knockouts, reinforcements and all three Gantry movements leave the encounter state intact. Track the weapon in each person’s hand separately.

**The first draw.** Cut the music briefly. Let the sound carry, show who drew, mark the threat in the queue and show the result over the affected side. Flip one fair coin for the entire encounter, whoever starts it. No individual rolls, second roll for the other side or reroll after holstering. Ordinary morale checks still apply to later, distinct events.

| Outcome | Party draws first | Enemy draws first |
| --- | --- | --- |
| Panic · 50% | Enemy morale plummets. Apply personality rules for hesitation, surrender or flight. | Party accuracy drops, recovery slows and intimidation lands more easily. Keep every command and turn. |
| Resolve · 50% | Restore enemy morale to maximum, even if they were about to break. | Clear negative morale effects and increase resistance to intimidation. |

Volkov ignores morale effects. Drawing against him still spends the encounter’s roll. Test faster recovery from Panic through relationships without changing the odds. If everyone surrenders, settle the fight immediately with full progression.

**The first shot.** A clean hit should take an ordinary opponent out of the fight, seriously hurt an elite and deal heavy damage to a boss within the current bar. Preserve cover, fatal protection and phase boundaries. Award no bonus XP or loot for shooting. Shift to a more frantic percussion arrangement of the current battle theme, keeping its melody and key.

**A fair response.** After any enemy readies a handgun, guarantee at least one actionable party decision before that enemy can fire. This includes free draws. Several enemies readied together can share the same response window. Keep their turns in place. If an enemy acts too soon, Fire remains unavailable and they must choose another legal move. A skipped turn never counts as a decision. Preview the potential return fire before the player commits.

### Who draws first

| Opponent | What prompts a draw |
| --- | --- |
| Street punk | Starts losing and panics. |
| Experienced thug | Gets badly hurt or outnumbered. |
| Enforcer | An ally needs protection or a dangerous opponent is exposed. |
| Professional hitman | Sees a vulnerable target and a favorable queue. |
| Volkov | Sees a decisive advantage. He can leave his gun holstered even when threatened. |

Sergio can disarm, intercept or incapacitate. Alex can intimidate, call backup or move an ally up the queue. Darius can finish the threat. Tina can make the shooter drop the weapon. Drawing in response costs a turn while the other side is ready to fire.

**Flushing playtest.** Five opponents, one bat, two concealed handguns. Sergio draws. Two unarmed opponents flee. Tina has 30% HP. Play out holstering and facing three, dropping the bat carrier and facing two ready guns, or picking off a suspected shooter and leaving the bat in play. Repeat with the enemy drawing first and with Resolve.

**Gantry staging.** If Volkov draws first in III, let the sound and the queue tell the player. No cutscene or QTE. If Sergio draws first, try one quiet line from Volkov. “Are you going to use it?” Never force an answer or a shot.

### Handgun collection

Handguns only. Every model reads the same combat data for damage, accuracy, action costs, ammunition capacity and reload timing. Use a shared abstract capacity for the first playtest. Ammunition is scarce, expensive and persistent between encounters. Reloading costs a full turn. No attachments, upgrade trees, rarity bonuses or unique combat effects. Differentiate the pieces through names, descriptions, sprites, animations and sound. Keep every draw equally readable.

| In-game name | Visual reference | Acquisition pitch |
| --- | --- | --- |
| Service Nine | Glock 17 | Standard acquisition |
| Metropolitan | Beretta 92FS | Story progression |
| Detective Special | Snub-nosed revolver | Side story |
| Government .45 | M1911 | Optional purchase |
| West German | SIG P226 | Late-game side story |
| Brighton | Makarov PM | Russian mob storyline |
| The Gentleman’s .45 | Ivory-gripped 1911 | Ettore’s personal effects |

**The Gentleman’s .45.** *Ivory grips. Blued steel. His initials engraved beneath the slide. You’ve seen it exactly twice in your life.*

One copy, unsellable. Collecting it grants completion credit. No need to equip or fire it. It performs exactly like the Service Nine. See [what Ettore leaves behind](STORY_BIBLE.md#what-ettore-leaves-behind).

### Tina’s Taser

*“I spend twelve hours a day keeping people alive. I’m not spending my nights undoing that.”*

Tina carries a Taser in the holster. Drawing costs a turn. A ranged discharge spends one cartridge and reloading takes a turn. Damage is minimal. Drawing or using it never changes escalation, spends the morale flip or grants free draws. If an enemy fires first, Tina keeps her current equipment state. Sergio can learn basic Taser use through Tina’s relationship arc, choosing it instead of a handgun. Tina alone gets the advanced techniques.

| Move | Effect |
| --- | --- |
| Ride the Lightning | Basic ranged incapacitation for three target turns against ordinary enemies. |
| Drop It | Interrupt a visible weapon preparation or disarm a readied shooter before they fire. |
| Contact Stun | Stun at close range without spending a cartridge. |
| Stay Down | Extend an existing incapacitation by one target turn. |

Against bosses, replace prolonged incapacitation with an interrupt and turn delay. Respect stun immunity. If Tina stops the first shooter after the draw, the encounter remains Threatened. She can still prevent the first shot.

### Optional party dialogue

When Alex offers Tina a handgun, give her the last word on what she carries.

> **Alex:** I’d feel better if you carried something.<br>
> **Tina:** I do.<br>
> **Alex:** Something that works.<br>
> **Tina:** You wanna find out?<br>
> **Alex:** ...<br>
> **Sergio:** I’d let that one go, Al.

Pick one available voice per beat. Leave room for the weapon sound.

| Beat | Alex | Darius | Tina |
| --- | --- | --- | --- |
| Sergio draws | You sure about this? | Oh, we doin’ THAT now? | Sergio. Think. |
| Sergio fires | Everybody get down! | FUCK! | Who’s hit?! |

## Sergio Morales

**Adaptability.** One free style change before committing an action. Preview freely, commit once. Each style has a progression tree. Most players can specialize in one during the story. Side stories let completionists master all four.

| Style | Advantage | Tradeoff |
| --- | --- | --- |
| Brawler | STR and stagger | Longer recovery |
| Boxer | Speed, evasion and counters | Limited crowd control |
| Enforcer | VIT, threat and interception | Slower turns |
| Operator | TEC, item potency and status damage | Less direct damage |

| Skill | SP | Effect |
| --- | ---: | --- |
| One-Two | 4 | Quick two-hit attack. |
| Bell Ringer | 8 | Heavy strike with a stun chance. |
| Queens Handshake | 10 | Grab and headbutt that bypass part of defense. |
| Mind Your Business | 8 | Draw attention for two enemy actions. |
| Take It Outside | 12 | Isolate an eligible foe for a duel. Against bosses, draw the next eligible single hit. |
| Read the Room | 6 | Reveal weaknesses and enemy intent. |
| I Got You | 10 | Intercept the next single-target attack on a chosen ally before Sergio acts again. |
| Enough | 18 | Heavy damage to all enemies. |
| Handle It | 20 | Guaranteed critical on a staggered target. |
| Say Goodnight | 28 | Massive single-target damage with heavy recovery. |

**Teachers.** Alex teaches a basic favor, Darius theft and counters, Tina emergency first aid. A retired Astoria boxer teaches advanced counters, a Flushing bouncer crowd control, a Whitestone mechanic improvised weapons and a Jackson Heights restaurant owner better use of food. Sergio can collect the full conventional toolkit. He still has one turn, and the others retain their exclusive meters, reactions and ultimates.

**Made in Queens.** Fill four marks through exploiting a weakness, intercepting an attack or landing a skill in a different style from the previous action. Maximum one mark per action except for the interception bonus from His Father’s Hands. Sergio adjusts his watch. A base strike finds the weakest resistance. Each completed neighborhood tree adds a hit and a backdrop, in order from Whitestone through Flushing, Jamaica, Jackson Heights, Astoria and LIC. Finish with the watch, paying off Alex’s brass-knuckles joke. Usable with zero trees completed.

## Alessandro “Alex” DiStefano

**Connections · Call for Backup.** Equip six contacts before battle. Relationship quests improve effects and unlock more names. Start at 2 of 6 Influence. Gain one for a successful command, assist or negotiation and two for the first successful buff theft. One award per action. Calls cost 1–3 Influence and trigger individual cooldowns of 2–4 Alex turns. Show cost, effect, cooldown and availability in the phonebook. Maintain at least one accessible early call.

Before the funeral, Alex opens with “It’s me. My father needs a favor.” Keep the same phonebook afterward. The first time he gets as far as “It’s me,” the answer comes back. “Yeah, kid. Where are you?”

| Skill | SP | Effect |
| --- | ---: | --- |
| Straighten the Tie | 4 | Clear one personal debuff. |
| Family Business | 8 | Raise an ally’s STR. |
| Watch Your Tone | 8 | Reduce enemy STR. |
| Make Yourself Useful | 12 | Advance an ally. |
| Hostile Takeover | 14 | Transfer one selected enemy buff to Alex for its remaining duration. |
| Non-Negotiable | 16 | Heavy guard break. |
| Cease and Desist | 18 | Temporarily seal eligible specials. Preview exceptions. |
| Consider This a Warning | 20 | Damage and intimidate all enemies. |
| Executive Decision | 24 | Pull another ally’s next turn to the front. |
| The Sit-Down | 30 | Seek a peaceful resolution in eligible encounters. Show eligibility before spending. |

| Contact | Call | Effect |
| --- | --- | --- |
| DiStefano Construction | Site Clearance | Heavy area damage. |
| Tow truck operator | Alternate Side Parking | Remove one ordinary foe. |
| Astoria diner owner | On the House | Party HP and SP recovery. |
| Flushing electronics dealer | Technical Difficulties | Disable equipment and eligible specials. |
| Whitestone sanitation crew | Bulk Pickup | Area damage and knockdown. |
| Retired boxer | Still Got It | Extreme single-target damage. |
| Local DJ | Sound Check | Party speed and critical boost. |
| Personal injury attorney | Pending Litigation | Delay enemy turns. |
| Motorcycle club | Sunday Ride | Multiple quick strikes. |
| Social club regulars | A Friendly Conversation | Damage, intimidation and defense reduction. |

**Everybody Eats.** At six Influence, Alex says “Yeah. Everybody.” Spend the meter. Run the equipped roster in sequence, including cooling contacts. Combine their contributions into one area attack, party heal and stat boost, scaled by relationship progress. Clear cooldowns. No Influence from this action. End on a convoy blocking both ends of the street. Allow repeat animation skips.

## Darius Campbell

**Heat Check.** A clean hit against Darius resets Heat. Guarded damage removes one level. Damage over time leaves it alone. A successful attack, dodge or counter adds one, a critical adds one extra, capped at five. Resolve per action. Intercepting a hit protects his streak. Each level adds to previous bonuses.

| Heat | Effect | Sprite direction |
| ---: | --- | --- |
| 0 | Baseline | Bouncing on his toes |
| 1 | +10% SPD | Shoulders loosen |
| 2 | +15 percentage points to critical chance | Crooked grin |
| 3 | Extra basic attack hit | Crossover step |
| 4 | +25 points to evasion and counter chance | Ducks and slips in rhythm |
| 5 | Damage bonus and ultimate available | Practically dancing |

Mix blacktop crossovers, breaking and short street-fighting combinations. Sell changes of direction with held anticipation frames, afterimages and hard stops. He can spend a quiet hour discussing invoices with Alex. The first fight should surprise the player.

| Skill | SP | Effect |
| --- | ---: | --- |
| Ankle Breaker | 4 | Quick crossover and sweep, lowers SPD. |
| Five Finger Discount | 6 | Strike and steal once per target. |
| Limited Release | 8 | Exceptional damage on his opening turn. |
| Check Your Pockets | 8 | Fast multi-hit flurry. |
| Windmill | 12 | Area sweep with knockdown chance. |
| Catch a Brick | 10 | Ranged blunt damage. Nobody saw where he got it. |
| Deadstock | 14 | Heavy kick with increased critical chance. |
| You Missed | 12 | Dodge and counter the next eligible attack. |
| Double or Nothing | 16 | Even odds of a bonus action or losing the next turn. |
| No Refunds | 20 | Finish a weakened regular enemy. Heavy damage against bosses. |
| Final Sale | 24 | Cash out current Heat for guaranteed multi-hit damage. |
| Run It Back | 28 | Repeat the last ordinary damaging skill at increased power. Exclude self, finishers and bonus turns. |

**Passives.** First Come, First Served improves opening initiative. Friends and Family lowers participating vendors’ prices. Sold Out improves rare drops. Fresh Out the Box boosts speed in premium sneakers.

**Everything Must Go.** At five Heat, spend the streak. Music cuts. Darius hands Sergio his chain. “Hold this.” If Sergio is down, Darius pockets it himself. The beat drops. Draw choreography from unlocked moves while keeping total power stable. Concentrate on the selected enemy and spread spare hits among other foes. A lone boss takes the entire sequence. Darius straightens his jersey, sees the scuff and looks down.

> Oh, you motherfucker.

One more hit. Always a critical. Return to zero Heat.

## Christina “Tina” Markou

**Triage.** Three intervention charges, separate from SP and her ultimate. Start full. Set standing orders and priority on Tina’s turn for free. Regain one after a normal action plus one for preventing damage or cleansing a status. Reactions cannot recharge themselves. Show reserved charges so a minor injury needn’t spend the last chance to save somebody. No interventions while incapacitated.

| Order | Trigger | Cost | Response |
| --- | --- | ---: | --- |
| Stabilize | Living ally drops below 25% HP | 1 | Heal the most injured eligible ally by HP percentage. |
| Clear Head | Stun or confusion | 1 | Remove it before the lost action. |
| Keep Moving | Speed penalty applied | 1 | Clear the penalty and redraw the queue. |
| Emergency Response | Otherwise fatal hit | 3 | Leave one ally at 1 HP. Resolve before other orders. |

| Skill | SP | Effect |
| --- | ---: | --- |
| First Aid | 6 | Restore one ally’s HP. |
| Walk It Off | 8 | Clear one ally’s harmful statuses. |
| Second Wind | 10 | Heal over time. |
| Eyes on Me | 8 | Improve accuracy. |
| Scene Safe | 14 | Raise party defense. |
| Take Five | 12 | Restore another ally’s SP. |
| Knock It Off | 8 | Physical counter with stun chance. |
| Stay With Me | 20 | Revive one ally. |
| I’ve Seen Worse | 16 | Prevent fear and intimidation. |
| On Your Feet | 20 | Heal and advance one living ally. |
| All Clear | 24 | Cleanse the entire party. |
| Mass Casualty | 30 | Group heal scaled to missing HP. |

**Passives.** Professional Courtesy improves healing items. Situational Awareness reduces ambushes. Long Shift improves SP efficiency over long fights. Do No Harm makes her finishing hits nonlethal.

**Golden Hour.** Fill five marks from actual healing, cleanses, successful interventions and prevented damage. One mark per resolved action, no gain from overhealing. Music gives way to a heartbeat. Color drains. Tina looks around.

> Everybody look at me. We’re going home.

Restore color, revive everyone, refill party HP, clear debuffs and replenish all interventions. Each ally can survive one fatal hit until their next action. Spend the meter. Zero damage.

## Relationships

Build all six bonds through meals, optional conversations, shared fights and side stories. For the prototype, a duo spends the initiator’s turn and delays the partner by 35 work. Both must be standing and able to act. Once per pair per encounter. Show both costs in the preview.

| Pair | Move | Payoff |
| --- | --- | --- |
| Sergio and Alex | Since ’90 | Synchronized physical combination. |
| Sergio and Darius | Loose Wire | Improvised strike, stun and heavy stagger. |
| Sergio and Tina | Got Your Back | Intercept, counter and heal. |
| Alex and Darius | Supply and Demand | Summoned attack with extra damage and loot. |
| Alex and Tina | Old Friends | Party recovery and initiative advance. |
| Darius and Tina | Frequent Flyer | A reckless combo covered by Tina’s protection. |

> **Tina**  I’m not taking you to the hospital again.
>
> **Darius**  You say that every time.
>
> **Tina**  AND YET.

**Thicker Than Blood.** Complete all six arcs. All four must be conscious with ultimates ready. Consume all four meters on one command. Alex calls backup, Tina prepares the crew, Darius opens, Sergio finishes. Layer all four musical motifs. Overwhelming damage and party recovery. Optional completionist reward. Respect phase boundaries and restore the current score afterward.

## Teach the counters before Gantry

| Opponent | Lesson |
| --- | --- |
| Street tough | Basic attack, guard and recovery. |
| Boxer | Break a predictable pattern before the counter. |
| Heavy | Stagger and defense bypass. |
| Hustler | Recover stolen items and repair turn order. |
| Enforcer | Remove protection before attacking the priority target. |
| Shot caller | Strip buffs and interrupt reinforcements. |
| Professional | Vary repeated actions and read intent. |
| Gunman | Change the audio immediately. Show target, impact time and a defensive answer before a high-damage shot. |

## How enemies make decisions

An enemy’s job determines what they can do. Experience determines how well they choose. A rookie and a veteran boxer can share a moveset while punishing very different mistakes.

| Tier | Opponent | What the player sees |
| --- | --- | --- |
| I | Street punk | Swings at the nearest threat. Little coordination. |
| II | Experienced thug | Guards occasionally and goes after an obviously vulnerable target. |
| III | Enforcer | Protects a partner, interrupts a visible setup or exploits an exposed ally. |
| IV | Capo or lieutenant | Coordinates subordinates, saves resources for openings and combines status effects. |
| V | Professional | Recognizes repeated tactics and changes approach while the fight is underway. |
| VI | Volkov | Reads the whole crew, then chooses counters within the current movement. Fear narrows his options in the last movement. |

### What an enemy is allowed to know

**Enemies cannot cheat.** Pick an action from the actor’s existing moves, resources and cooldowns. Use visible conditions, actions that have already resolved and preparations announced in the world. Never read a highlighted command, an uncommitted target, private inventory, unused abilities or future random rolls. A locked target stays locked. A player who baits a counter gets to exploit the opening.

For the first prototype, keep a short history per observer for this encounter only. Count distinct actions, including who acted, who was targeted and the result. A flurry counts once. Let a recognized pattern raise the priority of an available response. Show the change in stance, a glance or a call to a teammate before it lands. Let that priority fade when the tactic stops. Never grant a new immunity, a free action or a move outside the enemy’s kit.

| Observed pattern | Eligible response | Opening for the player |
| --- | --- | --- |
| Darius dodges three attacks | Spend a turn improving accuracy or signal an area sweep. | Strip the buff or guard the sweep. |
| Sergio repeatedly covers Tina | Telegraph a two-target attack. | Use Scene Safe and free Sergio to attack. |
| Alex keeps calling backup | Save an interrupt for the next visible call with a preparation window. Instant calls stay instant. | Draw out the interrupt with another setup or use a command. |
| Tina brings allies back repeatedly | Mark her as a priority on the next decision. | Intercept or redirect the hit. |
| The party keeps guarding | Wind up a guard break. | Use the windup to attack or delay the enemy. |

### Personality and morale

The following are encounter pitches. A player should be able to describe each boss after a fight even if they skipped every line of dialogue.

| Boss | Tells and commitments |
| --- | --- |
| Former heavyweight | Waits for heavy recovery, then counters. A quick jab can draw him out. |
| Racing crew leader | Spends resources early to own the queue. Falls behind when slowed. |
| Old-school captain | Keeps a bodyguard close and spends turns directing the crew. Isolate him. |
| Businessman | Offers bribes, weakens the party and pays others to take risks. Break the arrangement. |
| Young lieutenant | Gets more aggressive with every fallen ally. Leaves longer openings as his guard drops. |
| Volkov | Measures the group, takes away their time, then gambles on removing the medic. |

Check morale after a visible turning point such as a leader going down, an ally getting flattened or Alex offering terms. Resolve once per event. A street punk may surrender. A hired gun may run when the employer falls. A loyal soldier may become enraged. A professional may cover a retreat. Volkov never surrenders.

Show a wavering enemy through posture and the target panel. The Sit-Down should reveal when terms are possible before Alex spends SP. A surrendered or escaped enemy leaves the queue. Resolve the encounter when no hostiles remain. Give full encounter progression for a peaceful win so players never need to reload and beat up someone who already surrendered.

### Pacing targets

Time a reasonably prepared first clear with ordinary command selection. Track animation and menu time separately. These are playtest targets, never minimum durations or scripted gates.

| Encounter | Target |
| --- | --- |
| Street fight | 20–45 seconds |
| Elite | 1–2 minutes |
| Mini-boss | 2–4 minutes |
| Chapter boss | 4–7 minutes |
| Volkov, all three movements | 10–15 minutes |

If a fight runs long, look for repeated healing, dead turns, excessive defense or long animations before changing health. If a boss rarely shows its defining tactic, try moving that decision earlier. Preserve decisive wins.

## Gantry Plaza

**Viktor Andreyevich Volkov · Long Island City.** Three visible health bars, three AI patterns, three movements. [Story and portrait direction](STORY_BIBLE.md#final-battle). The player wins each phase through combat. No forced defeat, timed immunity or prescribed last hitter.

| Movement | ATK | DEF | SPD | TEC | Test |
| --- | --- | --- | --- | --- | --- |
| I · Just Business | C | S | B | S+ | Can you outdamage his recovery? |
| II · Collateral Damage | B | B | S+ | S | Can you take back the queue? |
| III · His Father’s Son | S+ | B | A | A | Can you keep each other alive? |

**Volkov’s judgment deteriorates as his damage rises.** In I he will happily spend a turn undoing the party’s best work. In II he spends more to keep them from acting. In III he still recognizes the value of dropping Tina, but fear makes him commit to swings he would have waited out earlier. Leave the resulting openings intact even if the AI could choose a safer move.

**Handoff.** Resolve the winning action once. Discard excess boss damage and cancel queued actions from the old phase. Preserve party HP, SP, KOs, charges, timers and items. Clear outgoing boss-only patterns, particularly regeneration and queued bonus actions. Give the party a visible decision before the next phase’s first dangerous sequence. Never advance a phase because a track ended.

### I · Just Business

Volkov expects the four to exhaust themselves. He spends his best turns maintaining advantages. The underleveled party survives and sees its damage erased. During this phase his damage cannot reduce a party member below 1 HP. Do not add an enrage timer.

| Move | Behavior |
| --- | --- |
| Professional Courtesy | Cleanse his negative effects. |
| Contingency Plan | Restore 15% of the current bar. |
| Defensive Posture | Raise defense for three personal turns. |
| Assessment | Reduce party critical rate. |
| Divide and Conquer | Lower attack on the two biggest recent damage dealers. |
| Suppression | Drain SP, leaving Attack and Guard available. |
| Dismissal | Moderate single-target hit. |
| Calculated Risk | Counter the next physical attack. Display the stance. |
| Second Opinion | Visible, stealable regeneration. |

**First tuning pass.** Show Contingency Plan one action ahead. He attempts it every third personal action while injured. Between heals, prioritize missing defense, then regeneration, then suppression of the strongest threat. Let regeneration tick for 2% at the end of each of his turns while active. Avoid back-to-back dispels. Every buff costs him an action.

**Balance pass (2026-12-20, implementation note).** Each disruption the party lands on him between heals (a buff taken, a fresh slow, a stagger, a stun) takes 5% off the next Contingency Plan, down to 5%; the cadence and the 15% stay as written. A fresh slow costs him a little ground once between his turns. Details and numbers: docs/GANTRY_BALANCE.md.

**Worked example.** With a 10,000 HP bar and three active regeneration ticks, he can recover 2,100 per cycle. A party dealing 1,800 sees him climb back to full. At 2,700 it gains 600. Stealing regeneration or breaking his defense improves that margin immediately. A concentrated burst can finish him before the heal.

**Routes.** Protect Darius until Everything Must Go lands. Set up Alex’s high-level boxer or construction call. Build late-game Sergio for coverage and stagger. Let Tina remove damage penalties and feed SP. Each primary route should clear independently with competent support. No mandatory summon or postgame grind.

After two cycles with no net progress, show damage dealt against HP recovered, plus options to adjust the loadout, retry or return to Queens. Keep the pre-fight save. Do not trap the player in a technically unwinnable loop.

### II · Collateral Damage

The moment the party proves it can hurt him, Volkov takes away time. **Three or four consecutive actions** are the punishment for ignoring speed and status. A player who manages both can break the chain.

| Move | Behavior |
| --- | --- |
| Initiative | Large, stealable speed increase. |
| Interruption | Push one ally back in the queue. |
| Disorientation | Lower accuracy and SPD. |
| Follow Through | Immediate bonus strike against a debuffed target. |
| Isolation | Temporarily disable duo attacks. |
| Pressure | Reduce stamina recovery. |
| No Time | Cancel a visibly prepared action. Skip when none exists. |
| Exploit | Increase damage per active harmful status on the target. |
| Field Dressing | One small heal per phase. |

**Sequence.** Show Initiative and its projected queue before it lands. If unopposed, prioritize Disorientation, then Interruption on the next party actor, then Exploit or Follow Through. Re-evaluate at each action. On a clean target the bonus strike fails. Cap uninterrupted actions at four including bonuses. Bring the nearest living party member forward at the cap and expire any outstanding bonus. Never cancel the only remaining response window.

**Balance pass (2026-12-20, implementation note).** II hits harder (ATK 18, Follow Through and Exploit around double) so that ignoring Disorientation and Interruption costs HP and knockouts, and he values striking an opening more while his Initiative runs. docs/GANTRY_BALANCE.md.

**Answers.** Alex can steal Initiative or advance an ally. Ankle Breaker actually slows Volkov. Tina can reserve Keep Moving, cleanse with Walk It Off or advance a teammate with On Your Feet. Boxer Sergio can contest the queue. Hard stun resistance must never invalidate speed control. Preview all changes before commitment.

### III · His Father’s Son

No healing, buff maintenance or status rotation. The first time he looks at Tina, mark her portrait and show the upcoming hit. Even at his most frightened he understands who keeps the others upright.

| Move | Behavior |
| --- | --- |
| Neutralize | Massive, interceptable single-target hit. |
| Follow-Up | Punish a critically wounded survivor on a later action. |
| Crossfire | Heavy damage to two marked targets. |
| Kill Zone | Heavy party-wide damage. |
| Breakthrough | Ignore part of defense. Guard still matters. |
| Last Resort | Devastating party attack with a full visible preparation window. |
| Survival Instinct | Passive increase to damage as HP falls. Never restores HP. |

**Target selection.** Start with weights of 8 for Tina, 4 for Darius, 2 for Alex and 1 for Sergio. Remove fallen targets. Increase the weight of an exposed ally he can finish. With Tina down, prioritize Darius. Reconsider Tina as soon as she returns. Lock a displayed target until impact. A valid interception must work. Never silently switch to the newly revived medic mid-swing.

Mix single-target pressure with area attacks. Use a visible two-person warning when the party relies on interception. Show every affected portrait for a group hit. Allow at least one party decision after marking a lethal attack. Leave recovery after Last Resort. Keep the danger high without consecutive unavoidable party wipes.

**His Father’s Son.** Sergio automatically gains fear and intimidation immunity, increased accuracy, stronger interception and SP recovery on a committed style change, once per normal turn. His shoulders settle. His hands lower. I Got You can save Tina, who can then save Darius. Guard and Scene Safe remain essential when the whole party is targeted.

**Balance pass (2026-12-20, implementation note).** Commitments got heavier and so did their consequences: an announced blow nobody answered lets him press with a bonus action (never after Last Resort); one that was answered overextends him (open, next turn later). Stepping in front of his blow leaves him open in every movement, and a hit on someone Tina already protected brings her turn forward. He learns who braces for his blows and marks someone else. docs/GANTRY_BALANCE.md.

**Victory.** Any party member can finish any bar. If Tina is the last person standing, Knock It Off can end the fight. Never reset Volkov to 1 HP to give Sergio a scripted hit. Resolve the encounter separately from Volkov’s ultimate fate.

### Score and staging

Use Across the River before combat. Follow [the music guide](MUSIC.md) for cue IDs and quantized transitions. The current guide describes I advancing automatically and III resolving once. For this fight, provide a repeatable musical passage for a long first or third bar. Reserve the ending cadence for victory. If the party bursts through early, transition at the next suitable musical boundary without delaying input. Let defeat and retry cancel any queued movement. Test long stalls, skips and short phases. Keep the eight portrait beats in the bible in order.

## Playtest checklist

- [ ] Clear Gantry bare-handed before mastery and after it. Equip and remove the Golden Gloves. Verify one source of defense bypass and the correct Made in Queens finish with either brother wearing the watch.
- [ ] Guard with The Walking Stick under overlapping cover. Test a miss, a multi-hit, full Influence and a cooling contact. Verify one protector, one award and no automatic call.
- [ ] Spend five Heat down to two with Paid in Full and the First Chain. Test healing, an area skill and a multi-hit. Confirm the handoff cannot multiply criticals or refund Heat.
- [ ] Test Night Shift against a group hit and a boss interrupt. Check Triage caps. Test Fold the World against a stunned foe and a staggered boss.
- [ ] Check streaks, duplicate counters, splash and advances on multi-target moves. Verify no extra actions or recursive attacks.

- [ ] Force both morale outcomes with each side drawing first. Holster, disarm, redraw and change Gantry phases. Count exactly one escalation roll.
- [ ] Fire first from either side, hit and miss. Verify one wave of free draws, unchanged queue positions, no automatic shots and a real response window even against repeated enemy turns.
- [ ] Stop a shooter with Tina. Confirm the Taser alone leaves Unarmed intact and a disarm after a handgun draw leaves Threatened intact. Test cartridge use, boss delay and stun immunity.
- [ ] Compare every handgun with identical stats and random seed. Verify matching outcomes, ammo persistence and a full-turn reload. Collect Ettore’s .45 without equipping it and check completion credit.
- [ ] Clear Gantry unarmed with an empty holster. Repeat with The Gentleman’s .45 equipped and confirm no passive benefit.

- [ ] Transfer Ettore’s Watch between brothers, save and reload. Verify one copy, one stat bonus and no free HP or SP. Check both brothers against Neutralize.
- [ ] Test exactly 25%, a drop below it, Stabilize, manual cover, a group hit and a multi-hit attack. Confirm one automatic interception per mark and no repeated cover while low.
- [ ] Preview a footwear swap in the queue. Change only its appearance and verify unchanged stats and turn order.

- [ ] Beat all three bars using only main-story rewards and ordinary gear. Repeat at the same level with all six bonds and developed contacts. Compare viable responses, item use and recovery turns. Verify identical boss parameters.
- [ ] Replay an encounter with the same random seed and committed actions. Vary cursor hovers and unseen inventory. Enemy decisions must match.
- [ ] Trigger each observed pattern, bait its response, change tactics and see the priority fade. Confirm that retries clear the history and preserve encounter tuning.
- [ ] Test surrender, flight, rage, organized retreat and a negotiated victory. Remove departing actors from the forecast. Verify Volkov refuses terms.
- [ ] Check timing by encounter type. Keep a legitimate three-turn boss win as a regression case.
- [ ] Verify warnings without color, remapped controls, adjustable text and skipped animations. Confirm the same action windows and a working pre-boss save.

- [ ] Preview and actual order agree through ties, a quick attack, a heavy strike, a speed theft, a revive and an advance. No infinite bonus turns.
- [ ] Verify Guard, damage over time, a multi-hit and an interception against every Heat tier. Confirm the scuff critical and meter reset.
- [ ] Test simultaneous fatal and minor injuries with three charges, two charges and incapacitated Tina. No free recursive healing.
- [ ] Run each individual ultimate, each duo and the four-person finish. Confirm costs once, including when animations are skipped.
- [ ] Clear I separately with Darius, Alex and Sergio. Stall an underleveled party for ten cycles without a KO. Confirm the explanation and safe exit.
- [ ] Record II untreated and with each counter. See three to four consecutive actions untreated, never five. Verify the preview changes when a penalty is removed.
- [ ] In III, intercept for Tina, let her fall, revive her, observe the next target and defend a party telegraph. Win once with each possible final hitter.
- [ ] Cross every bar with a multi-hit attack, a counter and a team ultimate. Verify one transition, correct portraits and music, and no stale queued attacks.
- [ ] Record phase duration, net damage per healing cycle, longest enemy streak, KOs by character, unused skills and player understanding after each loss.
