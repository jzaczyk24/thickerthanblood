# Party 01: missing art (request for James / the art owner)

Sergio and Alex have eight-direction walking sheets. **Tina and Darius have no
field art**, so development shows each one's own combat idle frame, mirrored
for east, with a one-pixel bob (`src/party/field_looks.gd`). It has no back
view and no real walk. It is a stand-in, not final art.

## Wanted: two sheets, Tina 2002 and Darius 2002

Same layout as `assets/characters/alex/alex_sheet.png`:

- 48x64 px frames, feet at the bottom centre (offset 0, -32), transparent.
- Eight directions: e, se, s, sw, w, nw, n, ne.
- One idle frame and a four-frame walk per direction (240x512 px sheet, one
  row per direction, idle first).
- Same scale, outline and light as Sergio and Alex; drawn at 1.25x on the map.
- Her civilian clothes or EMS uniform on the street is James's call.

## Also stand-ins

- Overtime Sports inside: drawn blocks for the three aisles, the arcade's
  stock art for the counter, and the clothing shop's clerk. No interior art or
  clerk exists for it.
