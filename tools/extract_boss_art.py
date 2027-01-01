#!/usr/bin/env python3
"""Cuts the approved boss renders (source/art/boss_review, never modified) into
individual transparent sprites and builds the battle sheets in assets/bosses/.

    python3 tools/extract_boss_art.py
    godot --headless --path . --import

Needs Pillow. Deterministic: the same sources give the same bytes. Everything
under assets/bosses/ is derived; rerun this rather than editing it.

Scale: one factor for every figure, so their heights stay relative to each
other and to the 48x64 battle cells the party uses. All supplied renders face
left and are never mirrored. Viktor's sheets keep the earlier battle frames for
the actions the new renders don't cover; those faced right, so they alone are
mirrored to face the same way.
"""

from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SOURCES = ROOT / "source/art/boss_review"
OLD_VIKTOR = ROOT / "assets/combat/enemies/volkov"
OUT = ROOT / "assets/bosses"

SCALE = 12  # source pixels per battle pixel
CELL = (48, 64)
ALPHA_CUT = 110  # battle sheets are hard-edged, like the party's
CHAPTER = ["foreman", "boxer", "burgundy", "umbrella"]  # left to right
CHAPTER_FEET = 63  # row under the soles, as the party sheets have it
VIKTOR_FEET = 61  # the earlier Volkov frames stand here; no jump on a swap

# Movement -> (cell names of the earlier sheet, cells the new render replaces).
# The first replaced name is the render's own cell; the others share it.
VIKTOR = [
    ("volkov_i", ["idle", "guard", "strike", "hit", "tie", "beckon", "sleeves", "blood"], ["idle"]),
    ("volkov_ii", ["idle", "guard", "strike", "hit", "crouch", "lunge", "winded", "point"], ["idle", "guard"]),
    ("volkov_iii", ["idle", "guard", "strike", "hit", "shout", "lunge", "winded", "down"], ["idle", "winded"]),
]


def figures(path: Path, expected: int) -> list[Image.Image]:
    """The sheet's figures left to right: runs of columns with solid pixels."""
    sheet = Image.open(path).convert("RGBA")
    solid = sheet.getchannel("A").point(lambda a: 255 if a >= 128 else 0)
    used = [x for x in range(sheet.width) if solid.crop((x, 0, x + 1, sheet.height)).getbbox()]
    runs: list[list[int]] = []
    for x in used:
        if runs and x == runs[-1][1] + 1:
            runs[-1][1] = x
        else:
            runs.append([x, x])
    runs = [run for run in runs if run[1] - run[0] > 20]
    if len(runs) != expected:
        raise SystemExit(f"{path.name}: expected {expected} figures, found {len(runs)}")
    out = []
    for left, right in runs:
        box = solid.crop((left, 0, right + 1, sheet.height)).getbbox()
        out.append(sheet.crop((left, box[1], right + 1, box[3])))
    return out


def battle_cell(figure: Image.Image, feet_row: int) -> Image.Image:
    """[figure] at battle scale in one cell, feet centred, soles on feet_row."""
    size = (round(figure.width / SCALE), round(figure.height / SCALE))
    # Averaged premultiplied, so the transparent surround doesn't bleed in.
    small = figure.convert("RGBa").resize(size, Image.Resampling.BOX).convert("RGBA")
    pixels = [(r, g, b, 255) if a >= ALPHA_CUT else (0, 0, 0, 0) for r, g, b, a in small.get_flattened_data()]
    small.putdata(pixels)
    soles = small.crop((0, small.height - 6, small.width, small.height)).getbbox()
    x = CELL[0] // 2 - (soles[0] + soles[2]) // 2
    x = max(0, min(x, CELL[0] - small.width))
    cell = Image.new("RGBA", CELL, (0, 0, 0, 0))
    cell.paste(small, (x, feet_row - small.height))
    return cell


def write_frames(png: Path, animations: list[tuple[str, tuple[int, int]]]) -> None:
    """A SpriteFrames as text beside [png]: name -> cell (column, row)."""
    cells = sorted({cell for _, cell in animations}, key=lambda c: (c[1], c[0]))
    lines = [f'[gd_resource type="SpriteFrames" load_steps={len(cells) + 2} format=3]', "",
             f'[ext_resource type="Texture2D" path="res://{png.relative_to(ROOT).as_posix()}" id="1_frames"]', ""]
    for i, (column, row) in enumerate(cells):
        lines += [f'[sub_resource type="AtlasTexture" id="AtlasTexture_{i}"]', 'atlas = ExtResource("1_frames")',
                  f"region = Rect2({column * CELL[0]}, {row * CELL[1]}, {CELL[0]}, {CELL[1]})", ""]
    rows = []
    for name, cell in animations:
        rows.append('{"frames": [{"duration": 1.0, "texture": SubResource("AtlasTexture_%d")}], '
                    '"loop": true, "name": &"%s", "speed": 5.0}' % (cells.index(cell), name))
    lines += ["[resource]", "animations = [" + ",\n".join(rows) + "]", "metadata/faces_left = true", ""]
    png.with_suffix(".tres").write_text("\n".join(lines))


def names_of(pose: str) -> list[str]:
    return ["idle_e", "idle_s", "idle_w"] if pose == "idle" else ["pose_" + pose]


def main() -> None:
    full = OUT / "full"
    for folder in [full, OUT / "chapter", OUT / "viktor"]:
        folder.mkdir(parents=True, exist_ok=True)
    # Full-size crops are for reference and new art; the game doesn't load them.
    (full / ".gdignore").write_text("")

    for name, figure in zip(CHAPTER, figures(SOURCES / "Chapter-Bosses.png", 4)):
        figure.save(full / f"{name}.png")
        png = OUT / "chapter" / f"{name}.png"
        battle_cell(figure, CHAPTER_FEET).save(png)
        write_frames(png, [(anim, (0, 0)) for anim in names_of("idle")])

    renders = figures(SOURCES / "Viktor-Phases.png", 3)
    for render, (movement, poses, replaced) in zip(renders, VIKTOR):
        render.save(full / f"{movement}.png")
        sheet = Image.open(OLD_VIKTOR / f"{movement}_battle.png").convert("RGBA")
        new_cell = battle_cell(render, VIKTOR_FEET)
        animations = []
        for i, pose in enumerate(poses):
            at = (i % 4, i // 4)
            box = (at[0] * CELL[0], at[1] * CELL[1], (at[0] + 1) * CELL[0], (at[1] + 1) * CELL[1])
            if pose in replaced:
                at = (0, 0)
                if pose != replaced[0]:
                    sheet.paste(Image.new("RGBA", CELL, (0, 0, 0, 0)), box)
            else:
                sheet.paste(sheet.crop(box).transpose(Image.Transpose.FLIP_LEFT_RIGHT), box)
            animations += [(anim, at) for anim in names_of(pose)]
        sheet.paste(new_cell, (0, 0))
        png = OUT / "viktor" / f"{movement}.png"
        sheet.save(png)
        write_frames(png, animations)


if __name__ == "__main__":
    main()
