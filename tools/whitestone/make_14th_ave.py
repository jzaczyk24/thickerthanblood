#!/usr/bin/env python3
"""Writes the blockouts for Whitestone's 14th Avenue, either side of the
150th Street level (docs/levels/WHITESTONE.md):

    python3 tools/whitestone/make_14th_ave.py

  tools/data/14th_ave_west_blockout.json  149th St to the 150th St level
  tools/data/14th_ave_east_blockout.json  the 150th St level to Clintonville St

Same format and scale as tools/data/150th_street_blockout.json (1 tile =
2 m, north up), so tools/build_street_art.gd paints them with the same art
pack. They are authored, not traced: the order of the streets and the
distances between them come from OpenStreetMap (149th St about 220 m west
of 150th St, 150th Pl about 145 m east, Clintonville St about 235 m east,
at 14th Avenue); the houses and storefronts are laid out by hand. 14th
Avenue sits on the same rows as in the 150th St level (rows 59-67 there,
11-19 here) so walking off one map lands on the same kerb in the next.
"""
import json
import os
import sys

B_ROW = 11
NORTH_WALK, SOUTH_WALK = 10, 20
NORTH_FRONT, SOUTH_FRONT = 8, 26
PALETTE = {"residential_a": 1, "retail": 2, "residential_b": 4, "food": 6, "outbuilding": 7}
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.dont_write_bytecode = True
import world  # noqa: E402
OUT = os.path.join(HERE, "..", "data")


class Block:
    """One map's blockout. map_id is its entry in the street table, which
    gives its size; avenue_row is the row of the avenue's north kerb, or None
    for a map with no east-west street."""

    def __init__(self, map_id, about, avenue_row=B_ROW):
        self.map_id = map_id
        self.about = about
        self.w, self.h = world.load()["maps"][map_id]["size"]
        self.b_row = avenue_row if avenue_row is not None else -1
        self.road = range(avenue_row + 1, avenue_row + 8) if avenue_row is not None else range(0)
        self.t_row = avenue_row + 8 if avenue_row is not None else -1
        self.centre = avenue_row + 4 if avenue_row is not None else -1
        self.ground = [["."] * self.w for _ in range(self.h)]
        self.solid = {}
        self.buildings = []
        self.spots = {}
        self.labels = []
        self.side_streets = []

    def set(self, x, y, c):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.ground[y][x] = c

    def avenue(self, x0=0):
        """The east-west street, from column x0 to the east edge."""
        for x in range(x0, self.w):
            self.set(x, self.b_row - 1, "s")
            self.set(x, self.b_row, "B")
            for y in self.road:
                self.set(x, y, "h" if y == self.centre else "a")
            self.set(x, self.t_row, "T")
            self.set(x, self.t_row + 1, "s")

    def side_street(self, road_x0, name, north=True, south=True, west=True):
        """A north-south street: sidewalk, kerb, 7 lanes of road, kerb,
        sidewalk. north, south and west say which arms the crossing has: a
        missing one is a straight sidewalk (a T, not a crossroads)."""
        road = range(road_x0, road_x0 + 7)
        mid = road_x0 + 3
        self.side_streets.append((road_x0 - 2, road_x0 + 8))
        for y in range(self.h):
            if y in self.road:
                # Crosswalks across the avenue at each kerb line.
                if west:
                    self.set(road_x0 - 1, y, "z")
                else:
                    self.set(road_x0 - 2, y, "s")
                    self.set(road_x0 - 1, y, "R")
                self.set(road_x0 + 7, y, "z")
                for x in road:
                    self.set(x, y, "a" if y != self.centre else "h")
                continue
            if (y <= self.b_row and not north) or (y >= self.t_row > 0 and not south):
                continue
            self.set(road_x0 - 2, y, "s")
            self.set(road_x0 - 1, y, "R")
            self.set(road_x0 + 7, y, "L")
            self.set(road_x0 + 8, y, "s")
            for x in road:
                if y in (self.b_row, self.t_row):
                    self.set(x, y, "v")
                else:
                    self.set(x, y, "l" if x == mid else "a")
        self.labels.append({"x": mid, "y": 3 if north else self.h - 4, "kind": "street", "name": name})

    def house_row(self, front, columns, first=0):
        """Houses side by side with their front walls on row front.
        columns: (x0, x1) pairs."""
        for i, (x0, x1) in enumerate(columns):
            self.front_building("House %d-%d" % (front, i + 1), x0, x1,
                                "residential_a" if (i + first) % 2 else "residential_b", front)

    def building(self, name, x0, x1, palette, north=True, depth=6, frontage="."):
        """Cells x0..x1. North side: rows 3..8, front (bottom) wall on 14th
        Avenue's side. South side: rows 21..26, front wall facing south like
        every front in the art pack."""
        self.front_building(name, x0, x1, palette, NORTH_FRONT if north else SOUTH_FRONT, depth)
        if north:
            for x in range(x0, x1 + 1):
                self.set(x, NORTH_FRONT + 1, frontage)

    def front_building(self, name, x0, x1, palette, y1, depth=6):
        y0 = y1 - depth + 1
        row = PALETTE[palette]
        for x in range(x0, x1 + 1):
            for y in range(y0, y1 + 1):
                col = (2 if x % 2 else 1) if y == y1 else 0
                self.solid[(x, y)] = [col, row, len(self.buildings)]
        self.buildings.append({"name": name, "palette": palette, "bounds": [x0, y0, x1, y1]})

    def spot(self, name, x, y):
        self.spots[name] = [x, y]

    def write(self, path):
        barriers = world.seal_edges(self.map_id, self.ground, self.solid)
        data = {
            "about": self.about,
            "size": [self.w, self.h],
            "metres_per_tile": 2,
                        "ground": ["".join(r) for r in self.ground],
            "solids": [[x, y, v[0], v[1], v[2] if len(v) > 2 else -1] for (x, y), v in sorted(self.solid.items())],
            "barriers": barriers,
            "seams": world.seams_of(self.map_id),
            "props": [],
            "labels": self.labels,
            "buildings": self.buildings,
            "spots": self.spots,
        }
        with open(path, "w") as f:
            json.dump(data, f, indent=1)
            f.write("\n")


def west():
    b = Block("14th_west", "14th Avenue, Whitestone: 149th Street to the 150th Street level. Authored "
              "by tools/whitestone/make_14th_ave.py; street order and spacing from OpenStreetMap.")
    b.avenue()
    b.side_street(15, "149th St")
    b.labels.append({"x": 60, "y": 15, "kind": "street", "name": "14th Ave"})
    # West of 149th Street: the edge of the neighborhood.
    b.building("House W1", 2, 10, "residential_b")
    b.building("House W1 south", 2, 10, "residential_a", north=False)
    # North side: three Italian storefronts, then houses to 150th Street.
    b.building("Corner house", 25, 31, "residential_a")
    b.building("Deli", 33, 42, "food", frontage="s")
    b.building("Barber", 44, 50, "retail", frontage="s")
    b.building("Electronics", 52, 60, "retail", frontage="s")
    for i, x in enumerate((63, 72, 81, 89)):
        b.building("House N%d" % (i + 1), x, x + 6 if x < 89 else 94, "residential_b" if i % 2 else "residential_a")
    for x in range(32, 62):
        b.set(x, NORTH_FRONT + 1, "s")
    for i, x in enumerate((25, 34, 43, 52, 61, 70, 79, 88)):
        b.building("House S%d" % (i + 1), x, x + 6, "residential_a" if i % 2 else "residential_b", north=False)
    b.spot("deli_door", 37, NORTH_FRONT)
    b.spot("barber_door", 47, NORTH_FRONT)
    b.spot("electronics_door", 56, NORTH_FRONT)
    b.spot("car", 66, 12)
    b.spot("payphone", 43, NORTH_WALK)
    b.spot("news_box", 51, NORTH_WALK)
    return b


def east():
    b = Block("14th_east", "14th Avenue, Whitestone: the 150th Street level to Clintonville Street. "
              "Authored by tools/whitestone/make_14th_ave.py; street order and spacing from OpenStreetMap.")
    b.avenue()
    # OpenStreetMap has no 150th Pl north of 14th Avenue: a T.
    b.side_street(37, "150th Pl", north=False)
    b.side_street(83, "Clintonville St")
    b.labels.append({"x": 60, "y": 15, "kind": "street", "name": "14th Ave"})
    b.building("House E1", 2, 9, "residential_b")
    b.building("Morales apartment", 11, 18, "residential_a")
    b.building("House E1b", 20, 24, "residential_b")
    # James's bakery front (assets/environment/whitestone/shops/bakery.png)
    # is 8 x 7 tiles: the building is the 8 tiles under it.
    b.building("Bakery", 26, 33, "food", frontage="s")
    b.building("House E1c", 36, 43, "residential_a")
    b.building("Lawn chair house", 47, 53, "residential_b")
    b.building("Garage", 54, 57, "outbuilding", depth=3)
    for x in range(54, 58):
        b.set(x, NORTH_FRONT + 1, "c")
    b.building("Neighbor's house", 60, 66, "residential_a")
    b.building("Communion kid's house", 68, 73, "residential_b")
    b.building("Auto repair", 75, 80, "retail")
    for x in range(75, 81):
        b.set(x, NORTH_FRONT + 1, "c")
    b.building("House E2", 93, 95, "residential_a")
    for i, x in enumerate((2, 11, 20, 29, 47, 56, 65, 74)):
        b.building("House SE%d" % (i + 1), x, x + 6 if x != 29 else 34, "residential_a" if i % 2 else "residential_b",
                   north=False)
    b.building("House SE9", 93, 95, "residential_b", north=False)
    b.spot("apartment_door", 15, NORTH_FRONT)
    # The 2002 street hockey shot: the bakery door sits where the 1990 one
    # did, at anchor + (232, -76) (data/prologue/street_hockey_framing.tres).
    b.spot("bakery_front", 26, NORTH_FRONT)
    b.spot("summit_chairs", 55, NORTH_FRONT + 1)
    b.spot("neighbor_porch", 63, NORTH_FRONT + 1)
    b.spot("kid", 70, NORTH_FRONT + 1)
    b.spot("mother", 72, NORTH_FRONT + 1)
    b.spot("mechanic", 77, NORTH_FRONT + 1)
    b.spot("coat_hook", 80, NORTH_FRONT + 1)
    b.spot("car", 50, 12)
    b.spot("lost_driver", 79, SOUTH_WALK)
    b.spot("bulk_pickup", 59, SOUTH_WALK)
    b.spot("neighbors_chat", 23, SOUTH_WALK)
    b.spot("alarm_car", 31, 18)
    return b


if __name__ == "__main__":
    west().write(os.path.join(OUT, "14th_ave_west_blockout.json"))
    east().write(os.path.join(OUT, "14th_ave_east_blockout.json"))
    print("wrote 14th_ave_west_blockout.json and 14th_ave_east_blockout.json")
