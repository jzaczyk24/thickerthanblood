#!/usr/bin/env python3
"""Writes the blockout for 12th Road between 149th and 150th Streets, west of
the 150th Street level (Substory #01, Pinche Gato; docs/levels/WHITESTONE.md):

    python3 tools/whitestone/make_12th_road.py

  tools/data/12th_road_blockout.json

Same format, scale and block helpers as make_14th_ave.py (1 tile = 2 m,
north up), so tools/build_street_art.gd paints it with the same art pack.
Authored, not traced: 149th Street is about 220 m west of 150th Street, the
same as on 14th Avenue. The avenue is drawn on the same rows as the 14th
Avenue maps (11-19).

Two places matter to the story: Mrs. Russo's house on the north side (spot
"russo_house") and a driveway cut into the south side (spots "driveway_car",
"driveway_men", "driveway_old_man") where the parked car sits.
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import make_14th_ave as base  # noqa: E402

NORTH_FRONT, SOUTH_FRONT = base.NORTH_FRONT, base.SOUTH_FRONT


def twelfth():
    b = base.Block("12th_west", "12th Road, Whitestone: 149th Street to the 150th Street level. "
                   "Authored by tools/whitestone/make_12th_road.py; street order and spacing from OpenStreetMap.")
    # 12th Road starts at 149th Street (OpenStreetMap): a T, no road west of it.
    b.avenue(15)
    b.side_street(15, "149th St", west=False)
    b.labels.append({"x": 60, "y": 15, "kind": "street", "name": "12th Rd"})
    # West of 149th Street: the edge of the neighborhood.
    b.building("House W1", 2, 10, "residential_b")
    b.building("House W1 south", 2, 10, "residential_a", north=False)
    # North side, 149th St to 150th St: houses, Mrs. Russo's among them.
    for i, x in enumerate((25, 34, 43, 52)):
        b.building("House N%d" % (i + 1), x, x + 6, "residential_a" if i % 2 else "residential_b")
    b.building("Mrs. Russo's house", 61, 67, "residential_a")
    for i, x in enumerate((70, 79, 88)):
        b.building("House N%d" % (i + 6), x, x + 6 if x < 88 else 94, "residential_b" if i % 2 else "residential_a")
    # South side: houses with one driveway cut through (cells 50-56, wide
    # enough to walk round a parked car).
    for i, x in enumerate((25, 34, 43)):
        b.building("House S%d" % (i + 1), x, x + 6 if x < 43 else 48, "residential_a" if i % 2 else "residential_b",
                   north=False)
    for x in range(50, 57):
        for y in range(base.SOUTH_WALK, SOUTH_FRONT + 4):
            b.set(x, y, "c")
    for i, x in enumerate((58, 67, 76, 85)):
        b.building("House S%d" % (i + 4), x, x + 6 if x < 85 else 94, "residential_b" if i % 2 else "residential_a",
                   north=False)
    b.spot("russo_house", 64, base.NORTH_FRONT + 1)
    b.spot("driveway_car", 53, 24)
    b.spot("driveway_men", 53, 22)
    b.spot("driveway_old_man", 56, base.SOUTH_WALK + 1)
    return b


if __name__ == "__main__":
    twelfth().write(os.path.join(base.OUT, "12th_road_blockout.json"))
    print("wrote 12th_road_blockout.json")
