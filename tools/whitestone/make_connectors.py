#!/usr/bin/env python3
"""Writes the blockouts for the streets that join Whitestone's main maps
(docs/levels/WHITESTONE.md, ADR 0027):

    python3 tools/whitestone/make_connectors.py

  tools/data/149th_street_blockout.json         12th Rd to 14th Ave, west side
  tools/data/clintonville_street_blockout.json  12th Rd to 14th Ave, east side
  tools/data/12th_road_east_blockout.json       150th St to Clintonville St
  tools/data/14th_road_blockout.json            14th Ave south to 14th Rd, and
                                                14th Rd from 150th St east

Same format and block helpers as make_14th_ave.py. Each map's place and size
come from tools/data/whitestone_streets.json, so its streets line up with its
neighbours' to the tile. Which streets meet comes from OpenStreetMap; the
houses are laid out by hand, not traced. Two simplifications: 14th Rd runs
straight east (really it climbs north-east from 150th St), and 150th Pl
carries on north of 14th Rd to 14th Ave as the 14th Avenue map has it.
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.dont_write_bytecode = True
import make_14th_ave as base  # noqa: E402

ABOUT = " Authored by tools/whitestone/make_connectors.py; which streets meet from OpenStreetMap."


def ninth():
    b = base.Block("149th", "149th Street, Whitestone: 12th Road to 14th Avenue." + ABOUT, None)
    b.side_street(15, "149th St")
    b.house_row(8, [(2, 10), (25, 31), (34, 40)])
    b.house_row(19, [(2, 10), (25, 31), (34, 40)], 1)
    b.spot("parked_car", 21, 13)
    b.spot("mailbox", 23, 15)
    b.spot("mums", 26, 20)
    return b


def clintonville():
    b = base.Block("clintonville", "Clintonville Street, Whitestone: 12th Road to 14th Avenue." + ABOUT, None)
    b.side_street(35, "Clintonville St")
    b.house_row(8, [(7, 13), (16, 22), (25, 31)])
    b.house_row(19, [(7, 13), (16, 22), (25, 31)], 1)
    b.spot("parked_car", 35, 9)
    b.spot("mailbox", 33, 12)
    b.spot("mums", 30, 20)
    return b


def twelfth_east():
    b = base.Block("12th_east", "12th Road, Whitestone: the 150th Street level to Clintonville Street." + ABOUT)
    b.avenue()
    b.side_street(83, "Clintonville St")
    b.labels.append({"x": 40, "y": 15, "kind": "street", "name": "12th Rd"})
    b.house_row(base.NORTH_FRONT, [(2, 8), (11, 17), (20, 26), (29, 35), (38, 44), (47, 53), (56, 62), (65, 71), (74, 79)])
    b.house_row(base.SOUTH_FRONT, [(2, 9), (12, 18), (21, 27), (30, 36), (39, 45), (48, 54), (57, 63), (66, 72), (75, 79)], 1)
    b.spot("parked_car", 33, 18)
    b.spot("parked_car_2", 61, 18)
    b.spot("mailbox", 45, base.NORTH_WALK)
    b.spot("mums", 24, base.NORTH_FRONT + 1)
    b.spot("flag", 51, base.NORTH_FRONT + 1)
    # The driveway of the car with the open trunk, between two houses.
    for y in range(3, base.NORTH_FRONT + 2):
        for x in range(36, 38):
            b.set(x, y, "c")
    for x in range(35, 39):
        b.set(x, base.NORTH_FRONT + 1, "c")
    return b


def fourteenth_road():
    # 14th Rd's north kerb is row 54: rows 132-140 of the 150th Street map.
    b = base.Block("14th_road", "14th Road, 150th Place and Clintonville Street, Whitestone, south of 14th Avenue."
                   + ABOUT, 54)
    b.avenue()
    b.side_street(37, "150th Pl")
    b.side_street(83, "Clintonville St")
    b.labels.append({"x": 62, "y": 58, "kind": "street", "name": "14th Rd"})
    west = [(2, 8), (11, 17), (20, 26), (28, 33)]
    middle = [(48, 54), (57, 63), (66, 72), (75, 79)]
    for i, front in enumerate((8, 19, 30, 41, 51)):
        # Not every lot is built on: yards and trees between.
        b.house_row(front, [c for j, c in enumerate(west) if (i + j) % 4 != 1], i)
        b.house_row(front, [c for j, c in enumerate(middle) if (i + j) % 4 != 3], i + 1)
    b.house_row(69, west, 1)
    b.house_row(69, middle)
    b.spot("parked_car", 21, 61)
    b.spot("parked_car_2", 66, 61)
    b.spot("mailbox", 47, 53)
    b.spot("mums", 30, 52)
    b.spot("flag", 60, 52)
    return b


if __name__ == "__main__":
    for block, name in ((ninth(), "149th_street"), (clintonville(), "clintonville_street"),
                        (twelfth_east(), "12th_road_east"), (fourteenth_road(), "14th_road")):
        block.write(os.path.join(base.OUT, name + "_blockout.json"))
        print("wrote %s_blockout.json" % name)
