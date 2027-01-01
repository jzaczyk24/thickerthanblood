#!/usr/bin/env python3
"""Cuts the approved boss renders (source/art/boss_review and
source/art/challenge_01 and _02, never modified) into individual transparent sprites
and builds the battle sheets in assets/bosses/.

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

# Challenge 01 and 02: opponent id -> (battle height in pixels, head centre and size
# for the turn-order face, as fractions of the figure's height). Each sheet was
# rendered to fill its frame, so heights are set per figure, not by one factor.
CHALLENGE = {
    "retired_boxer": (58, (0.30, 0.11, 0.22)),
    "sparring_partner": (60, (0.31, 0.11, 0.21)),
    "wrestler_1": (66, (0.39, 0.165, 0.24)),
    "wrestler_2": (70, (0.35, 0.18, 0.23)),
    "wrestler_3": (68, (0.35, 0.16, 0.24)),
    "wrestling_champion": (70, (0.37, 0.12, 0.23)),
    "mastery_whitestone": (59, (0.375, 0.115, 0.22)),
    "mastery_flushing_1": (60, (0.39, 0.12, 0.23)),
    "mastery_flushing_2": (64, (0.34, 0.12, 0.22)),
    "mastery_flushing_3": (62, (0.36, 0.17, 0.22)),
    "mastery_flushing_4": (62, (0.41, 0.13, 0.22)),
    "mastery_jackson_heights": (62, (0.45, 0.13, 0.22)),
    "mastery_jamaica": (60, (0.42, 0.16, 0.23)),
    "mastery_lic": (64, (0.49, 0.13, 0.22)),
}
FACE = 32
PREVIEW = 160  # portrait as the development gallery shows it
# Dialogue speakers who are an opponent: id -> actor name in assets/portraits/npc
# (DialogueBox picks the file up by name). Nobody else gets a portrait there.
SPEAKERS = {"retired_boxer": "boxer"}
PORTRAIT = 128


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


def shrink(image: Image.Image, size: tuple[int, int]) -> Image.Image:
    """Averaged premultiplied, then hard-edged."""
    small = image.convert("RGBa").resize(size, Image.Resampling.BOX).convert("RGBA")
    small.putdata([(r, g, b, 255) if a >= ALPHA_CUT else (0, 0, 0, 0) for r, g, b, a in small.get_flattened_data()])
    return small


def squared(image: Image.Image) -> Image.Image:
    """On a transparent square: centred, standing on the bottom edge."""
    side = max(image.size)
    out = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    out.paste(image, ((side - image.width) // 2, side - image.height))
    return out


def challenge() -> None:
    folder = OUT / "challenge"
    full = OUT / "full" / "challenge"
    for path in [folder, full]:
        path.mkdir(parents=True, exist_ok=True)
    for name, (height, (head_x, head_y, head)) in CHALLENGE.items():
        # Left: the battle pose. Right: the dialogue portrait.
        pose, portrait = figures(next(SOURCES.parent.glob(f"challenge_0*/{name}.png")), 2)
        pose.save(full / f"{name}.png")
        portrait.save(full / f"{name}_portrait.png")
        small = shrink(pose, (round(pose.width * height / pose.height), height))
        # The node stands on the middle of the feet.
        soles = small.crop((0, small.height - 6, small.width, small.height)).getbbox()
        feet = (soles[0] + soles[2]) // 2
        half = max(feet, small.width - feet)
        cell = Image.new("RGBA", (half * 2, height + 1), (0, 0, 0, 0))
        cell.paste(small, (half - feet, 0))
        png = folder / f"{name}.png"
        cell.save(png)
        write_frames(png, [(anim, (0, 0)) for anim in names_of("idle")], cell.size)
        side = head * pose.height
        left, top = head_x * pose.height - side / 2, max(0.0, head_y * pose.height - side / 2)
        face = pose.crop((round(left), round(top), round(left + side), round(top + side)))
        shrink(face, (FACE, FACE)).save(folder / f"{name}_face.png")
        framed = squared(portrait)
        shrink(framed, (PREVIEW, PREVIEW)).save(folder / f"{name}_portrait.png")
        if name in SPEAKERS:
            npc = ROOT / "assets/portraits/npc" / f"{SPEAKERS[name]}_neutral.png"
            shrink(framed, (PORTRAIT, PORTRAIT)).save(npc)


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


def write_frames(png: Path, animations: list[tuple[str, tuple[int, int]]],
                 size: tuple[int, int] = CELL) -> None:
    """A SpriteFrames as text beside [png]: name -> cell (column, row)."""
    cells = sorted({cell for _, cell in animations}, key=lambda c: (c[1], c[0]))
    lines = [f'[gd_resource type="SpriteFrames" load_steps={len(cells) + 2} format=3]', "",
             f'[ext_resource type="Texture2D" path="res://{png.relative_to(ROOT).as_posix()}" id="1_frames"]', ""]
    for i, (column, row) in enumerate(cells):
        lines += [f'[sub_resource type="AtlasTexture" id="AtlasTexture_{i}"]', 'atlas = ExtResource("1_frames")',
                  f"region = Rect2({column * size[0]}, {row * size[1]}, {size[0]}, {size[1]})", ""]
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

    challenge()


if __name__ == "__main__":
    main()
