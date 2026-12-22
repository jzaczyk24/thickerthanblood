"""Whitestone's shared street table for the blockout scripts (ADR 0027).

Reads tools/data/whitestone_streets.json: every map's place in one tile
frame, and every street once. From those it works out where maps join and
closes every other edge with something you can see. Also holds the footprint
clean-up the building art relies on. Standard library only.
"""
import json
import os

HERE = os.path.dirname(os.path.abspath(__file__))
DATA = os.path.join(HERE, "..", "data")
TABLE = os.path.join(DATA, "whitestone_streets.json")
SIDEWALK = 2                  # kerb + sidewalk, each side of a road
PAVED = set("sRLBTalhvz")
HEDGE, BARRIER = [2, 8], [6, 5]
MIN_FRONT = 3                 # narrowest wall that still reads as a wall
MIN_TOP = 2


def load():
    with open(TABLE) as f:
        return json.load(f)


def seams(world):
    """Every place a street runs from one map into the next: a list of
    dicts {map, edge ("left"/"right"/"top"/"bottom"), to, street, span}, one
    per side. span is the open cells along the edge, in shared tiles."""
    out = []
    maps = world["maps"]
    for a, ma in maps.items():
        ax, ay = ma["origin"]
        aw, ah = ma["size"]
        for b, mb in maps.items():
            bx, by = mb["origin"]
            bw, bh = mb["size"]
            for street in world["streets"]:
                half = street["width"] / 2.0
                for (x0, y0), (x1, y1) in zip(street["points"], street["points"][1:]):
                    if y0 == y1 and ax + aw == bx and min(x0, x1) < bx < max(x0, x1) \
                            and ay <= y0 < ay + ah and by <= y0 < by + bh:
                        span = [int(y0 - half) - SIDEWALK, int(y0 + half) - 1 + SIDEWALK]
                        out.append(dict(map=a, edge="right", to=b, street=street["id"], span=span))
                        out.append(dict(map=b, edge="left", to=a, street=street["id"], span=span))
                    if x0 == x1 and ay + ah == by and min(y0, y1) < by < max(y0, y1) \
                            and ax <= x0 < ax + aw and bx <= x0 < bx + bw:
                        span = [int(x0 - half) - SIDEWALK, int(x0 + half) - 1 + SIDEWALK]
                        out.append(dict(map=a, edge="bottom", to=b, street=street["id"], span=span))
                        out.append(dict(map=b, edge="top", to=a, street=street["id"], span=span))
    return out


def seams_of(map_id):
    """This map's own seams, for its blockout file."""
    return [{k: v for k, v in s.items() if k != "map"} for s in seams(load()) if s["map"] == map_id]


def seal_edges(map_id, ground, solid):
    """Closes the map's edge everywhere no street carries on: a hedge where
    it's lawn or a lot, a street barricade where it's pavement. Adds the
    solid cells and returns the barricade cells."""
    world = load()
    w, h = world["maps"][map_id]["size"]
    ox, oy = world["maps"][map_id]["origin"]
    assert (w, h) == (len(ground[0]), len(ground)), "%s: size differs from the street table" % map_id
    opened = set()
    for seam in seams(world):
        if seam["map"] != map_id:
            continue
        for along in range(seam["span"][0], seam["span"][1] + 1):
            opened.add({"left": (0, along - oy), "right": (w - 1, along - oy),
                        "top": (along - ox, 0), "bottom": (along - ox, h - 1)}[seam["edge"]])
    barriers = []
    edge = [(x, y) for y in range(h) for x in range(w) if x in (0, w - 1) or y in (0, h - 1)]
    for c in edge:
        if c in opened or c in solid:
            continue
        if ground[c[1]][c[0]] in PAVED:
            solid[c] = list(BARRIER)
            barriers.append(list(c))
        else:
            solid[c] = list(HEDGE)
    return barriers


def tidy_footprint(cells, can_fill, outbuilding=False):
    """Squares up a footprint traced from a slightly rotated outline, so every
    front wall is wide enough to carry a wall and every part is deep enough to
    stand up. Real setbacks of MIN_FRONT cells or more stay. can_fill(cell)
    says whether open ground may become building."""
    traced, cells = set(cells), set(cells)
    if len({x for x, _ in cells}) < MIN_FRONT:
        return cells
    depth = 2 if outbuilding else 3
    cut = set()                # never built back, or it would go round forever

    def level(step, shortest):
        """One pass over runs of front (step 1) or back (step -1) cells."""
        changed = False
        faces = sorted(c for c in cells if (c[0], c[1] + step) not in cells)
        rows = {}
        for x, y in faces:
            rows.setdefault(y, []).append(x)
        for y, xs in sorted(rows.items(), reverse=step < 0):
            run = []
            for x in xs + [None]:
                if run and (x is None or x != run[-1] + 1):
                    if len(run) < shortest:
                        ends = [(run[0] - 1, y + step), (run[-1] + 1, y + step)]
                        new = [(rx, y + step) for rx in run]
                        if any(e in cells for e in ends) and all(c not in cut and can_fill(c) for c in new):
                            cells.update(new)
                        else:
                            cut.update((rx, y) for rx in run)
                            cells.difference_update(cut)
                        changed = True
                    run = []
                if x is not None:
                    run.append(x)
        return changed

    def drop_thin():
        """Column pieces too shallow for a wall and a roof line."""
        thin = set()
        for x, y in cells:
            if (x, y - 1) in cells:
                continue
            piece = [(x, y)]
            while (x, piece[-1][1] + 1) in cells:
                piece.append((x, piece[-1][1] + 1))
            if len(piece) < depth:
                thin.update(piece)
        cut.update(thin)
        cells.difference_update(thin)
        return bool(thin)

    while True:
        moved = level(1, MIN_FRONT)
        moved = level(-1, MIN_TOP) or moved
        moved = drop_thin() or moved
        if not moved:
            break
    if not cells and not outbuilding:
        # Too shallow for two storeys everywhere: keep it as a low building.
        return tidy_footprint(traced, can_fill, True)
    return biggest_piece(cells) if cells else square_ends(traced)


def square_ends(cells):
    """For a footprint too narrow to level (any step would eat the whole of
    it): drop the ragged rows at its front, so the wall facing the street is
    the building's whole width, never a one-tile step."""
    cells = set(cells)
    width = len({x for x, _ in cells})
    if width > MIN_FRONT:
        return cells
    while cells:
        front = max(y for _, y in cells)
        row = {c for c in cells if c[1] == front}
        if len(row) >= width:
            break
        cells -= row
    return cells


def biggest_piece(cells):
    left, best = set(cells), set()
    while left:
        piece, queue = set(), [left.pop()]
        while queue:
            x, y = queue.pop()
            piece.add((x, y))
            for n in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if n in left:
                    left.discard(n)
                    queue.append(n)
        if len(piece) > len(best):
            best = piece
    return best
