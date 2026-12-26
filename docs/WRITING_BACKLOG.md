# Writing backlog

Lines and names that shipped as plain stand-ins in the friends-and-family playtest build.
None of them shows a developer tag, and none is meant to be canon. James writes the real ones.

## New from Playtest 06

- `prologue_1_garage.txt`, `mom_again`: Mom when Sergio talks to her again after the shoes. She says "..." now.
- `bodega_counter.txt`, `tuna_waived`: the clerk when Sergio can't cover the dollar for the tuna and he lets it go. "..." now.
- `whitestone_juniper_counter.txt`: Juniper Valley's counter man, greeting and goodbye. "..." now.
- Juniper's own menu and prices, including the Heart Attack Hero (no price or effect yet). It sells the western deli's stock.
- `prologue_hints.txt`, five new hints: `wire`, `turn_up`, `sit`, `top_drawer`, `pack`.
- Lettering, prices and notices on the new storefronts and shop walls, where the art leaves them blank.
- The 2002 news: film of the whole sequence at normal speed for your review, no wording changed.

## Highest priority: heard on the main path

- Jimmy's Pizza counter (`data/dialogue/pizzeria_counter.txt`): greeting, menu and goodbye.
- The first street fight's enemy is named "Street Guy" (`data/enemies/placeholder_enemy.tres`).
- The driveway tough guy's announced punch is named "Big Swing" (`data/abilities/street/big_swing.tres`).
  The battle says "Tough Guy B winds up: Big Swing at Sergio."
- Bodega and clothing counters (`bodega_counter.txt`, `clothing_shop_counter.txt`).
- Ettore upstairs during packing: "Take your time." (`prologue_6_the_ride.txt`).

## Stand-in dialogue, by file

### `data/dialogue/bodega_counter.txt`

```
CLERK: What's up.
CLERK: What do you need?
* Buy something. -> buy
* Never mind. -> goodbye
CLERK: All right. Take it easy.
```

### `data/dialogue/clothing_shop_counter.txt`

```
CLERK: Hey. Take a look around.
CLERK: What can I get you?
* Buy something. -> buy
* Never mind. -> goodbye
CLERK: All right. Come back anytime.
```

### `data/dialogue/pinche_gato_driveway.txt`

```
Man 1: ...
```

### `data/dialogue/pinche_gato_old_man.txt`

```
Old Man: Nice day for it.
```

### `data/dialogue/pinche_gato_pippo.txt`

```
Pippo: Meow.
Sergio: He's not coming out for me.
```

### `data/dialogue/pinche_gato_pizza_man.txt`

```
Man: Nice day.
```

### `data/dialogue/pinche_gato_russo.txt`

```
Mrs. Russo: Please, find Pippo.
Mrs. Russo: Hello, Sergio.
```

### `data/dialogue/pizzeria_counter.txt`

```
COUNTER GUY: Good to see you again.
COUNTER GUY: Hey. Welcome to Jimmy's.
COUNTER GUY: What can I get you?
* Buy a slice. -> buy
* Never mind. -> goodbye
COUNTER GUY: All right. Take it easy.
```

### `data/dialogue/prologue_6_the_ride.txt`

```
Ettore (neutral): Take your time.
```

### `data/dialogue/whitestone_apartment_tv.txt`

```
The local news is on, low.
```

### `data/dialogue/whitestone_barber.txt`

```
BARBER: Pull up a chair. This one takes a while, so I'll start at the beginning.
BARBER: So, where was I. Right. The middle part.
BARBER: All right. Here's how it ends.
BARBER: And take this. You'll get more use out of it than I will.
BARBER: Come back another day for the rest.
BARBER: You wouldn't believe what I heard in this chair today.
[if not quest_lawn_chair_summit] BARBER: Somebody on 14th Avenue past 150th Place is missing a delivery.
[if not quest_communion_money] BARBER: There's a kid on 14th Avenue after a game console.
```

### `data/dialogue/whitestone_bulk_pickup.txt`

```
CREW: Watch it. This couch isn't getting any lighter.
```

### `data/dialogue/whitestone_communion_kid.txt`

```
KID: I need a console, and my communion money's gone.
ALEX: Don't look at me. I'm not getting involved.
SERGIO: What do used ones go for? Let me find out.
KID: Did you find out anything?
SERGIO: So here's what a used console costs.
KID: Okay. At least now I know.
KID: Thanks for looking into it.
```

### `data/dialogue/whitestone_communion_mother.txt`

```
MOTHER: Hi there.
MOTHER: Every last communion envelope went into a savings account.
```

### `data/dialogue/whitestone_deli_counter.txt`

```
COUNTER: The brothers! Good to see you again.
COUNTER: Hey, the brothers. Come on in.
* Buy something. -> buy
* [if quest_lawn_chair_summit = 2] Three coffees for the guys outside the garage. -> buy
* Never mind. -> goodbye
COUNTER: Take care now.
```

### `data/dialogue/whitestone_electronics_clerk.txt`

```
COUNTER: Help you with something?
* Buy or sell. -> shop
* [if quest_communion_money = 2] What's a used console go for? -> price
* Never mind. -> END
COUNTER: A used one? About what you'd expect. I've written it down for you.
```

### `data/dialogue/whitestone_mechanic.txt`

```
MECHANIC: You want a lesson? Improvised weapons.
* Take the lesson. -> lesson
* Not now. -> END
MECHANIC: Watch my hands. Now you try it.
MECHANIC: That's enough for today. Come back.
MECHANIC: One last lesson, and it's a fight. Improvised weapons only.
MECHANIC: Grab something off the bench.
* Step in. -> mastery_go
* Not yet. -> END
MECHANIC: Nothing left for me to teach you.
```

### `data/dialogue/whitestone_neighbor.txt`

```
NEIGHBOR: My delivery never showed up.
NEIGHBOR: Any luck?
[if not has_missing_delivery] NEIGHBOR: Where's the package?
NEIGHBOR: That's the one. Thank you.
NEIGHBOR: It's on the porch where it belongs.
```

### `data/dialogue/whitestone_q14_woman.txt`

```
WOMAN: How long you been waiting?
[if amb_q14_line = 1] WOMAN: This bus to Flushing. Never on time.
[if amb_q14_line = 2] WOMAN: You could walk to Flushing quicker than this.
[if amb_q14_line = 3] WOMAN: I'm telling you, every single day with this bus.
WOMAN: I've got the car. You want a lift?
* Get in. -> take
* Wait for the bus. -> wait
WOMAN: Good. I'm going to Flushing anyway.
WOMAN: Suit yourself.
```

### `data/dialogue/whitestone_sergio_story.txt`

```
There's something here Sergio has been putting off.
* See it through. -> story
* Not now. -> END
Sergio sees it through.
That's taken care of.
```

### `data/dialogue/whitestone_summit.txt`

```
GUY: We're talking about who came home late, who's hiring, who quit going to Mass.
GUY: We'd think better with coffee.
[if not summit_has_coffee] GUY: No coffee, no summit. One each, three coffees.
GUY: Let us ask our wives.
GUY: One of them already has your package.
GUY: Go on, take it back.
GUY: The summit's back in session.
```

### `data/dialogue/whitestone_summit_2.txt`

```
GUY: Don't mind me. I'm just the second chair.
```

### `data/dialogue/whitestone_summit_3.txt`

```
GUY: Third chair. I've been here since lunch.
```

### `data/dialogue/whitestone_wrong_whitestone.txt`

```
GUY: Excuse me, is this the way to Whitestone Lanes?
GUY: I'm still looking at my map.
```

## Overheard street chatter

- SummitGuy1: Guess what time he got in last night.
- SummitGuy2: I hear they're looking for guys.
- SummitGuy3: Haven't seen him at Mass in a while.
- NeighborA: You make a left where the old video store was.
- NeighborB: No, no. You make a left where the video store was.
- DeliRegular1: So you're telling me the hat doesn't matter?
- DeliRegular2: I'm telling you it's the only thing that matters.

## Names waiting on you

- Shops still carry generic names: Clothing & Gear, Salumeria, Electronics Shop, Jewelry Store, Pawnshop, Sneaker Store, Sporting Goods, Darius's Storefront.
- Side story titles: "The barber's story", "Sergio's personal story", "Tina's personal story".
- Enemy and move names: Street Guy, Cheap Shot, Haymaker Swing.
- Meals, favors, lessons and side stories in the relationship menu are labelled by who they involve ("Sergio & Alex").
- Items and abilities whose description was only a tag now have no description. Search `description = ""` in `data/`.

## Closed in playtest builds

The drive to the rest of Queens is closed outside development builds, so `queens_*.txt` still carries its `PLACEHOLDER` tags. Write or stand in those lines before opening it.

## Instruction text, yours to reword

- `data/dialogue/prologue_hints.txt` (on-screen hints for 1990).
- The corner tag on arrival: "M  Map" and "Tab  Menu".
