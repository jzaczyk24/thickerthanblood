# Writing dialogue

Dialogue lives in plain-text files in `data/dialogue/`, one file per conversation,
ending in `.txt`. Write them in any text editor. The game reads them as they are.

## A whole example

```
# The guy behind the pizzeria counter.

== start
[if not sub_pizzeria_met] -> first_time
COUNTER GUY: Back again?
-> menu

== first_time
COUNTER GUY: Never seen you before.
~ set sub_pizzeria_met
-> menu

== menu
COUNTER GUY: What'll it be?
* A slice. -> buy
* Nothing. -> goodbye

== buy
~ do open_shop
-> END

== goodbye
COUNTER GUY: Take it easy.
-> END
```

(The lines in the real `pizzeria_counter.txt` are placeholders for you to replace.)

## The rules

| You write | It means |
|---|---|
| `== name` | Starts a section. One word. Every file needs `== start`, where the conversation begins. |
| `SPEAKER: text` | A line of dialogue. Everything before the first colon is the name shown. |
| `SPEAKER (mood): text` | Same line, with a portrait mood, e.g. `Alex (worried): Hold it.` The box shows `SPEAKER` and that character's portrait for the mood (falls back to neutral). Only the prologue scenes map speakers to portraits so far (`PORTRAITS_1990` / `PORTRAITS_2002` in `src/levels/prologue/prologue_scene.gd`). |
| `Just text` | A line with no speaker (narration). |
| `* Choice text -> section` | A choice. Lines of choices in a row form one menu. |
| `-> section` | Jump to another section. |
| `-> END` | The conversation ends. Reaching the end of a section also ends it. |
| `~ set flag` | Sets a story flag (to true). `~ set flag = 3` stores a number. |
| `~ clear flag` | Unsets a flag. |
| `~ do event` | Tells the game to do something: `open_shop` opens the shop. New events are added in code as needed. |
| `[if flag]` | Put at the start of any line, jump, command or choice: it only happens when the flag is set. |
| `[if not flag]` | Only when the flag is not set. |
| `[if flag = 3]` | Only when the flag equals that value. |
| `[if leading darius]` | Only when that person is in front (`player`, `alex`, `tina`, `darius`). |
| `[if present darius]` | Only when they are walking here, leading or not. `[if not present darius]` works too. |
| `# anything` | A note to yourself; the game ignores it. |

For a conditional choice, the condition goes after the star:
`* [if sub_pizzeria_met] The usual. -> usual`.

Blank lines and indentation don't matter.

## Flag names

Flags are remembered for the whole game and saved with it. Name them
`<scope>_<subject>_<state>`, for example `sub_pizzeria_met` or `main_ch1_fight_won`.
Any flag you check with `[if ...]` must be set somewhere with `~ set`, or the tests
flag it as a likely typo.

## Mistakes

If something's wrong, the tests (and the game, when the conversation starts) report
the file, the line number and what's wrong, for example:

    pizzeria_counter.txt:14: jumps to section 'bye', which doesn't exist
