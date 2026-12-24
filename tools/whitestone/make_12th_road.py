#!/usr/bin/env python3
"""Writes the blockout for 12th Road between 149th and 150th Streets, west of
the 150th Street level (docs/levels/WHITESTONE.md):

    python3 tools/whitestone/make_12th_road.py

  tools/data/12th_road_blockout.json

Same format, scale and block helpers as make_14th_ave.py (1 tile = 2 m,
north up), so tools/build_street_art.gd paints it with the same art pack.
Authored, not traced: 149th Street is about 220 m west of 150th Street, the
same as on 14th Avenue. The road is drawn on the same rows as the 14th
Avenue maps (11-19). Houses only: Substory #01 is one block north, on 12th
Avenue (make_12th_ave.py).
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
    b.building("House W1", 2, 10, "residential_a")
    b.building("House W1 south", 2, 10, "residential_b", north=False)
    b.house_row(base.NORTH_FRONT, [(25, 31), (35, 42), (45, 51), (55, 61), (64, 71), (75, 81), (85, 94)])
    b.house_row(base.SOUTH_FRONT, [(25, 32), (35, 41), (44, 51), (55, 62), (66, 72), (76, 83), (87, 94)], 1)
    b.spot("parked_car", 39, 18)
    b.spot("parked_car_2", 70, 18)
    b.spot("mailbox", 53, base.NORTH_WALK)
    b.spot("mums", 48, base.NORTH_FRONT + 1)
    b.spot("flag", 79, base.NORTH_FRONT + 1)
    return b


if __name__ == "__main__":
    twelfth().write(os.path.join(base.OUT, "12th_road_blockout.json"))
    print("wrote 12th_road_blockout.json")
