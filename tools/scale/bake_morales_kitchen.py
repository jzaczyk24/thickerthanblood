#!/usr/bin/env python3
"""Recomposes James's painted 1990 Morales kitchen at people scale (Playtest 06).

The painting (assets/environment/prologue/kitchens.png, top half) is drawn about
1.9x too large for the cast: its door opening is 185 px where an adult is 79.
This cuts the painting up and lays the same pieces out again at a size people
fit, on a floor and wallpaper re-laid from the painting's own texture. The
painting is read, never written. A stand-in until the room is repainted at this
size (docs/production/scale.md has the anchors for that).

    python3 tools/scale/bake_morales_kitchen.py      # needs Pillow and numpy
    godot --headless --path . --import

Output is at 2x (one texel per screen pixel in the 1280 x 720 window), so the
paint keeps its detail; build_prologue.gd draws it at 0.5.
"""
import os
import random

import numpy as np
from PIL import Image, ImageDraw

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
SOURCE = os.path.join(ROOT, "assets/environment/prologue/kitchens.png")
PROPS = os.path.join(ROOT, "assets/environment/prologue/derived/props")
SURROUND = os.path.join(ROOT, "assets/environment/whitestone/interiors/surrounds/surround_apartment.png")
OUT = os.path.join(ROOT, "assets/environment/prologue/derived/morales")

Z = 2                       # output texels per room pixel
WALL_SCALE = 0.285          # room px per painting px: wall, door, counters
TABLE_SCALE = 0.21          # the painted table is nearer, so larger, than the wall
CHAIR_SCALE = 0.55          # Dad's two wooden chairs, against their old size
ROOM = (96, 30, 544, 330)   # room px: left, top, right, bottom of the floor
FLOOR_Y = ROOM[1] + 122     # where the back wall meets the floor
SLAB = (40, 1087)           # painting columns used as they are, door to stove
SLAB_X = ROOM[0] + 10       # where that slab starts
SLAB_BOTTOM = 428           # painting row of the floor line
TILE = 16                   # floor tile, room px
rng = random.Random(1990)


def load():
    return np.asarray(Image.open(SOURCE).convert("RGB"))[:665].astype(np.uint8)


def quilt(patches, width, height, block, overlap):
    """Image quilting: random blocks from clean `patches`, each new one chosen to
    match what it overlaps, joined along the least visible seam."""
    step = block - overlap
    cols, rows = -(-(width - overlap) // step), -(-(height - overlap) // step)
    out = np.zeros((rows * step + overlap, cols * step + overlap, 3), np.float32)
    pool = []
    for patch in patches:
        h, w = patch.shape[:2]
        for _ in range(max(12, (h - block + 1) * (w - block + 1) // 60)):
            y, x = rng.randint(0, h - block), rng.randint(0, w - block)
            pool.append(patch[y:y + block, x:x + block].astype(np.float32))
    pool = np.stack(pool)
    for r in range(rows):
        for c in range(cols):
            y, x = r * step, c * step
            here = out[y:y + block, x:x + block]
            cost = np.zeros(len(pool), np.float32)
            if c:
                cost += ((pool[:, :, :overlap] - here[None, :, :overlap]) ** 2).sum((1, 2, 3))
            if r:
                cost += ((pool[:, :overlap] - here[None, :overlap]) ** 2).sum((1, 2, 3))
            best = np.argsort(cost)[:6]
            pick = pool[best[rng.randrange(len(best))]] if (r or c) else pool[rng.randrange(len(pool))]
            mask = np.ones((block, block), np.float32)
            if c:
                mask *= seam(((pick[:, :overlap] - here[:, :overlap]) ** 2).sum(2), block)
            if r:
                mask *= seam(((pick[:overlap] - here[:overlap]) ** 2).sum(2).T, block).T
            out[y:y + block, x:x + block] = pick * mask[..., None] + here * (1 - mask[..., None])
    return out[:height, :width].astype(np.uint8)


def seam(error, block):
    """1 to the right of the cheapest top-to-bottom cut through `error`."""
    total = error.copy()
    for y in range(1, len(total)):
        left = np.concatenate([[np.inf], total[y - 1, :-1]])
        right = np.concatenate([total[y - 1, 1:], [np.inf]])
        total[y] += np.minimum(np.minimum(left, right), total[y - 1])
    mask = np.ones((block, block), np.float32)
    x = int(np.argmin(total[-1]))
    for y in range(len(total) - 1, -1, -1):
        mask[y, :x] = 0
        if y:
            low = max(0, x - 1)
            x = low + int(np.argmin(total[y - 1, low:x + 2]))
    return mask


def shrink(pixels, scale):
    """`pixels` (RGB or RGBA array) at `scale` room px per painting px, output texels."""
    image = Image.fromarray(pixels)
    size = (max(1, round(image.width * scale * Z)), max(1, round(image.height * scale * Z)))
    if image.mode == "RGBA":
        # Premultiplied, or the keyed-out floor would fringe the edges.
        a = np.asarray(image).astype(np.float32)
        a[..., :3] *= a[..., 3:] / 255
        parts = [np.asarray(Image.fromarray(a[..., i]).resize(size, Image.LANCZOS)) for i in range(4)]
        alpha = np.clip(parts[3], 0, 255)
        rgb = np.stack(parts[:3], -1) / np.maximum(alpha, 1)[..., None] * 255
        return Image.fromarray(np.dstack([np.clip(rgb, 0, 255), np.where(alpha > 110, 255, 0)]).astype(np.uint8))
    return image.resize(size, Image.LANCZOS)


def wall(src):
    """The back wall: the painted slab, its hidden corner rebuilt, then wallpaper."""
    slab = src[:SLAB_BOTTOM, SLAB[0]:SLAB[1]].copy()
    x0 = SLAB[0]
    # Below the stove's towel the painting is behind the table. Close the oven
    # and its drawer, and finish the cabinet beside it with the one by the sink.
    enamel = src[362:374, 935:990].reshape(-1, 3)
    pick = np.random.default_rng(6)
    for y in range(357, SLAB_BOTTOM):
        row = enamel[pick.integers(0, len(enamel), 1019 - 883)]
        shade = 1.0
        if y in (386, 387, 388) or y >= 420:
            shade = 0.28
        elif y in (389, 390):
            shade = 1.08
        elif y > 412:
            shade = 0.86
        slab[y, 883 - x0:1019 - x0] = np.clip(row * shade, 0, 255)
    slab[357:SLAB_BOTTOM, 879 - x0:883 - x0] = (38, 24, 26)
    slab[357:SLAB_BOTTOM, 1019 - x0:1023 - x0] = (38, 24, 26)
    # What the two chair backs hid: the oven's right edge from its left one, and
    # the last stile of the long cabinet from its first.
    for x in range(996, 1019):
        slab[330:357, x - x0] = src[330:357, 1902 - x]
    for x in range(860, 879):
        slab[350:SLAB_BOTTOM, x - x0] = src[350:SLAB_BOTTOM, 1641 - x]
    door = Image.fromarray(src[309:SLAB_BOTTOM, 762:820]).resize((1086 - 1023, SLAB_BOTTOM - 309), Image.LANCZOS)
    slab[309:SLAB_BOTTOM, 1023 - x0:1086 - x0] = np.asarray(door)
    # Left of the door frame and right of the last cabinet: wallpaper.
    papers = [src[3:54, 60:296].astype(np.float32), src[212:300, 1092:1180].astype(np.float32)]
    # The side wall is painted in shade: bring it up to the back wall's light.
    papers[1] *= np.median(papers[0], (0, 1)) / np.median(papers[1], (0, 1))
    papers = [np.clip(p, 0, 255).astype(np.uint8) for p in papers]
    room_w = round((ROOM[2] - ROOM[0]) / WALL_SCALE)
    paper = quilt(papers, room_w, SLAB_BOTTOM, 36, 12)
    board = src[398:SLAB_BOTTOM - 4, 281:311]
    for x in range(0, room_w, board.shape[1]):
        w = min(board.shape[1], room_w - x)
        paper[SLAB_BOTTOM - board.shape[0]:, x:x + w] = board[:, :w]
    left = round((SLAB_X - ROOM[0]) / WALL_SCALE)
    paper[:, left:left + slab.shape[1]] = slab
    # The brass plaque goes with the table.
    plaque = src[78:204, 1104:1174]
    px = round((482 - ROOM[0]) / WALL_SCALE) - 35
    oval = Image.new("L", (70, 126), 0)
    ImageDraw.Draw(oval).ellipse((7, 20, 63, 119), fill=255)
    ImageDraw.Draw(oval).rectangle((26, 5, 44, 24), fill=255)
    keep = np.asarray(oval) > 0
    paper[92:92 + 126, px:px + 70][keep] = plaque[keep]
    return paper


def floor(src):
    """The painted vinyl, re-laid square: its speckle without the old perspective
    grout, then grout lines on a regular grid."""
    clean = []
    for y, x, h, w in ((452, 150, 190, 180), (532, 330, 120, 420), (440, 500, 60, 180)):
        patch = src[y:y + h, x:x + w].astype(np.float32)
        light = patch.sum(2)
        dark = light < np.percentile(light, 14)
        for _ in range(3):      # grout and its neighbours take the speckle beside them
            patch[dark] = np.roll(patch, (7, 9), (0, 1))[dark]
            dark = patch.sum(2) < np.percentile(light, 14)
        clean.append(patch.astype(np.uint8))
    w, h = (ROOM[2] - ROOM[0]) * Z, (ROOM[3] - FLOOR_Y) * Z
    k = 1.0 / (WALL_SCALE * Z)
    big = quilt(clean, round(w * k), round(h * k), 40, 14)
    out = np.asarray(Image.fromarray(big).resize((w, h), Image.LANCZOS)).astype(np.float32)
    t = TILE * Z
    ys, xs = np.mgrid[0:h, 0:w]
    noise = np.random.default_rng(12).uniform(0.955, 1.045, (h // t + 1, w // t + 1))
    # Quieter than the close-up speckle, so people read against it.
    mean = out.mean((0, 1))
    out = (mean + (out - mean) * 0.55) * 0.86
    out *= noise[ys // t, xs // t][..., None]
    grout = (ys % t == 0) | (xs % t == 0)
    out[grout] *= 0.72
    out[(ys % t == 1) | (xs % t == 1)] *= 1.05
    out *= np.clip(0.80 + ys / (24.0 * Z), 0, 1)[..., None]      # shade under the counters
    image = Image.fromarray(np.clip(out, 0, 255).astype(np.uint8))
    # The sun through the window over the sink.
    sun = Image.new("L", (w, h), 0)
    pen = ImageDraw.Draw(sun)
    for col in range(2):
        for row in range(2):
            x, y = 150 + col * 25 + row * 6, 24 + row * 13
            pen.polygon([(v * Z, u * Z) for v, u in ((x, y), (x + 22, y), (x + 27, y + 11), (x + 5, y + 11))], fill=95)
    lit = np.asarray(image).astype(np.float32)
    amount = np.asarray(sun).astype(np.float32)[..., None] / 255
    lit = lit + (255 - lit) * amount * np.array([0.95, 0.85, 0.5])
    return Image.fromarray(np.clip(lit, 0, 255).astype(np.uint8))


def cut(src, points, key_below=None):
    """An RGBA cut-out of the painting inside `points`; below row `key_below` the
    floor showing between legs is taken out."""
    xs, ys = [p[0] for p in points], [p[1] for p in points]
    box = (min(xs), min(ys), max(xs) + 1, max(ys) + 1)
    mask = Image.new("L", (box[2] - box[0], box[3] - box[1]), 0)
    ImageDraw.Draw(mask).polygon([(x - box[0], y - box[1]) for x, y in points], fill=255)
    alpha = np.asarray(mask).copy()
    part = src[box[1]:box[3], box[0]:box[2]]
    if key_below is not None:
        r, g, b = (part[..., i].astype(np.int32) for i in range(3))
        ground = (r - b > 50) & (g - b > 20) & (r - g > 8) & (r - g < 95) & (r > 66)
        ground[:max(0, key_below - box[1])] = False
        alpha[ground] = 0
        # Single stray grout pixels left between keyed ones.
        solid = alpha > 0
        count = sum(np.roll(solid, s, (0, 1)) for s in ((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (-1, -1), (1, -1), (-1, 1)))
        below = np.arange(len(alpha))[:, None] >= key_below - box[1]
        alpha[solid & (count < 5) & below] = 0
        alpha = pieces(alpha, 90)
    return np.dstack([part, alpha]), box


LEFT_CHAIR = [(863, 372), (872, 361), (913, 356), (924, 362), (926, 388), (907, 398), (907, 412), (922, 440), (926, 470),
              (946, 470), (972, 500), (972, 522), (938, 526), (918, 622), (900, 622), (908, 526), (886, 520), (876, 584),
              (860, 584), (862, 560), (884, 505), (874, 470)]
NEAR_CHAIR = [(1082, 482), (1092, 473), (1168, 473), (1177, 482), (1176, 520), (1165, 606), (1178, 664), (1028, 664),
              (1036, 612), (1035, 572), (1048, 557), (1081, 551)]
SHOES = [(972, 448), (983, 430), (1010, 424), (1040, 392), (1052, 386), (1057, 396), (1068, 390), (1080, 396),
         (1080, 418), (1119, 430), (1120, 452), (1062, 475), (1046, 475)]
BOUQUET = [(1072, 330), (1084, 312), (1112, 303), (1148, 308), (1162, 330), (1160, 356), (1142, 368), (1136, 376),
           (1136, 390), (1158, 398), (1160, 410), (1140, 420), (1100, 420), (1078, 410), (1078, 396), (1096, 390), (1096, 372), (1078, 360)]
TABLE_W, TABLE_D, TABLE_H = 372, 118, 164   # painting px: top width, top depth, near edge to floor


def table(src):
    """The dinette, squared up to the room: the painted top, rim, legs, chairs,
    shoes and flowers, with the parts the frame cut off mirrored back in."""
    canvas = Image.new("RGBA", (640, 420), (0, 0, 0, 0))
    left, top = 134, 130
    near = top + TABLE_D
    foot = near + TABLE_H
    chair, _ = cut(src, LEFT_CHAIR, 440)
    side = Image.fromarray(chair)
    # The back chair, its hidden half mirrored.
    half = src[334:388, 1000:1045]
    back = Image.fromarray(np.concatenate([half, half[:, ::-1]], 1)).convert("RGBA")
    corner = np.asarray(back).copy()
    corner[:7][(np.asarray(back)[:7, :, 0].astype(int) - np.asarray(back)[:7, :, 2]) > 24] = 0
    back = Image.fromarray(corner).resize((106, 64), Image.LANCZOS)
    canvas.alpha_composite(back, (left + TABLE_W // 2 - 53, top - 56))
    for x, image in ((left - 62, side), (left + TABLE_W + 62 - side.width, side.transpose(Image.FLIP_LEFT_RIGHT))):
        canvas.alpha_composite(image, (x, foot - 26 - side.height))
    # Legs: the painted front leg, run down to the floor it was cut off from.
    leg = src[528:660, 996:1026]
    leg = np.concatenate([leg, leg[-(TABLE_H - 22 - leg.shape[0]) or None:]], 0) if TABLE_H - 22 > leg.shape[0] else leg[:TABLE_H - 22]
    r, g, b = (leg[..., i].astype(int) for i in range(3))
    keyed = np.dstack([leg, np.where((r - b > 52) & (r - g > 8), 0, 255)]).astype(np.uint8)
    keyed[..., 3] = pieces(keyed[..., 3], 300)
    keyed[-7:, :, :3] = (40, 32, 34)
    leg_image = Image.fromarray(keyed)
    canvas.alpha_composite(leg_image, (left + 26, near + 22))
    canvas.alpha_composite(leg_image.transpose(Image.FLIP_LEFT_RIGHT), (left + TABLE_W - 26 - leg_image.width, near + 22))
    # The top: its own speckle, then the painted chrome rim along the near edge.
    speckle = quilt([src[402:432, 925:972], src[476:500, 1000:1076], src[455:500, 1010:1046]], TABLE_W, TABLE_D + 22, 22, 8)
    shape = Image.new("L", (TABLE_W, TABLE_D + 22), 0)
    ImageDraw.Draw(shape).rounded_rectangle((0, 0, TABLE_W - 1, TABLE_D + 21), 26, fill=255)
    rim = src[501:523, 1030:1074]
    slab = speckle.copy()
    for x in range(0, TABLE_W, rim.shape[1]):
        piece = rim if (x // rim.shape[1]) % 2 == 0 else rim[:, ::-1]
        w = min(rim.shape[1], TABLE_W - x)
        slab[TABLE_D:, x:x + w] = piece[:, :w]
    face = Image.fromarray(np.dstack([slab, np.asarray(shape)]))
    outline = Image.new("L", shape.size, 0)
    ImageDraw.Draw(outline).rounded_rectangle((0, 0, TABLE_W - 1, TABLE_D + 21), 26, outline=255, width=4)
    face.paste((44, 28, 30, 255), (0, 0), Image.fromarray(np.minimum(np.asarray(outline), np.asarray(shape))))
    canvas.alpha_composite(face, (left, top))
    for points, at in ((SHOES, (left + 62, top + 18)), (BOUQUET, (left + 226, top - 40))):
        piece, _ = cut(src, points)
        if points is BOUQUET:
            r, g, b = (piece[..., i].astype(int) for i in range(3))
            paper = (r > 178) & (g > 128) & (b > 96) & (r - b < 118)
            paper[62:] = False
            piece = piece.copy()
            piece[..., 3][paper] = 0
        canvas.alpha_composite(Image.fromarray(piece), at)
    return canvas


def near_chair(src):
    piece, _ = cut(src, NEAR_CHAIR, 590)
    legs = np.repeat(piece[-1:], 14, 0)
    legs[-5:, :, :3] = (40, 32, 34)
    return Image.fromarray(np.concatenate([piece, legs], 0))


def pieces(alpha, least):
    """Only connected pieces of at least `least` pixels: stray grout goes."""
    seen, out = np.zeros(alpha.shape, bool), np.zeros_like(alpha)
    for y, x in zip(*np.nonzero(alpha)):
        if seen[y, x]:
            continue
        seen[y, x], piece, edge = True, [], [(y, x)]
        while edge:
            v, u = edge.pop()
            piece.append((v, u))
            for n, m in ((v + 1, u), (v - 1, u), (v, u + 1), (v, u - 1)):
                if 0 <= n < alpha.shape[0] and 0 <= m < alpha.shape[1] and alpha[n, m] and not seen[n, m]:
                    seen[n, m] = True
                    edge.append((n, m))
        if len(piece) >= least:
            for v, u in piece:
                out[v, u] = 255
    return out


def main():
    os.makedirs(OUT, exist_ok=True)
    src = load()
    back = Image.open(SURROUND).convert("RGB").crop((0, 12, 640, 372)).resize((640 * Z, 360 * Z), Image.NEAREST)
    bricks = back.crop((0, 0, 40 * Z, 360 * Z))
    for x in (40, 600 - 40):
        back.paste(bricks, (x * Z, 0))
    pen = ImageDraw.Draw(back)
    l, t, r, b = (v * Z for v in ROOM)
    # Cut-away walls: the 2002 apartment's trim, round the same family's kitchen.
    pen.rectangle((l - 16 * Z, t - 8 * Z, r + 16 * Z - 1, b + 22 * Z - 1), fill=(42, 24, 22))
    pen.rectangle((l - 14 * Z, t - 6 * Z, r + 14 * Z - 1, b + 20 * Z - 1), fill=(58, 34, 28))
    pen.rectangle((l - 5 * Z, t - 5 * Z, r + 5 * Z - 1, b), fill=(116, 62, 34))
    pen.rectangle((l - 3 * Z, t - 3 * Z, r + 3 * Z - 1, b), fill=(150, 86, 46))
    pen.rectangle((l - 1 * Z, t - 1 * Z, r + 1 * Z - 1, b), fill=(46, 25, 20))
    back.paste(shrink(wall(src), WALL_SCALE).resize((r - l, (FLOOR_Y - ROOM[1]) * Z), Image.LANCZOS), (l, t))
    back.paste(floor(src), (l, FLOOR_Y * Z))
    # The near wall, cut low, with the way out through it.
    mid = 320 * Z
    pen.rectangle((l - 14 * Z, b, r + 14 * Z - 1, b + 3 * Z), fill=(150, 86, 46))
    pen.rectangle((mid - 50 * Z, b, mid + 50 * Z - 1, b + 20 * Z - 1), fill=(66, 42, 26))
    back.save(os.path.join(OUT, "room.png"))
    for name, art, scale in (("table", table(src), TABLE_SCALE), ("near_chair", near_chair(src), TABLE_SCALE),
            ("wood_chair", Image.open(os.path.join(PROPS, "chair.png")).convert("RGBA"), CHAIR_SCALE)):
        small = shrink(np.asarray(art), scale)
        small = small.crop(small.getbbox())
        small.save(os.path.join(OUT, name + ".png"))
        print(name, small.size, "texels =", (small.width / Z, small.height / Z), "room px")


if __name__ == "__main__":
    main()
