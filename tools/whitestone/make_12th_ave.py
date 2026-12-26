#!/usr/bin/env python3
"""Writes the blockouts for Whitestone north of 12th Road, up to 12th Avenue
(James, 2026-12-24; docs/levels/WHITESTONE.md):

    python3 tools/whitestone/make_12th_ave.py

  tools/data/12th_ave_west_blockout.json       12th Ave, 149th St to 150th St
  tools/data/150th_north_blockout.json         150th St, 12th Rd to 12th Ave
  tools/data/12th_ave_east_blockout.json       12th Ave, 150th St to Clintonville St
  tools/data/149th_north_blockout.json         149th St, 12th Ave to 12th Rd
  tools/data/clintonville_north_blockout.json  Clintonville St, 12th Ave to 12th Rd

Same format and block helpers as make_14th_ave.py. 12th Avenue is about
110 m north of 12th Road (OpenStreetMap), the same distance as 12th Road to
14th Avenue, so these maps mirror the ones between those two. Authored, not
traced; nobody lives on them yet.
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.dont_write_bytecode = True
import make_14th_ave as base  # noqa: E402

ABOUT = (" Authored by tools/whitestone/make_12th_ave.py; which streets meet and the"
         " distance to 12th Road from OpenStreetMap.")


def west():
    b = base.Block("12th_ave_west", "12th Avenue, Whitestone: 149th Street to 150th Street." + ABOUT)
    # West of 149th Street the neighborhood stops: a T, as on 12th Road.
    # Substory #01, Pinche Gato: the script sets it on 12th Avenue (James, 2026-12-24).
    b.avenue(15)
    b.side_street(15, "149th St", west=False)
    b.labels.append({"x": 60, "y": 15, "kind": "street", "name": "12th Ave"})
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
        for y in range(base.SOUTH_WALK, base.SOUTH_FRONT + 4):
            b.set(x, y, "c")
    for i, x in enumerate((58, 67, 76, 85)):
        b.building("House S%d" % (i + 4), x, x + 6 if x < 85 else 94, "residential_b" if i % 2 else "residential_a",
                   north=False)
    # The old man's backyard, behind the far end of the driveway: grass, a
    # hedge across it with a two-cell gate (cells 53-54), and a hedge at each
    # end. The gate is the way in, from the driveway.
    for x in range(50, 57):
        for y in range(28, base.SOUTH_FRONT + 4):
            b.set(x, y, ".")
    for x in (49, 50, 51, 52, 55, 56, 57, 58):
        b.solid[(x, 27)] = list(base.world.HEDGE) + [-1]
    for x in (50, 59):
        b.solid[(x, 28)] = list(base.world.HEDGE) + [-1]
    b.spot("russo_house", 64, base.NORTH_FRONT + 1)
    b.spot("driveway_car", 53, 24)
    b.spot("driveway_men", 53, 22)
    b.spot("driveway_old_man", 53, 28)
    return b


def east():
    b = base.Block("12th_ave_east", "12th Avenue, Whitestone: 150th Street to Clintonville Street." + ABOUT)
    b.avenue()
    b.side_street(83, "Clintonville St")
    b.labels.append({"x": 40, "y": 15, "kind": "street", "name": "12th Ave"})
    b.house_row(base.NORTH_FRONT, [(2, 9), (13, 19), (22, 28), (32, 39), (43, 49), (52, 59), (63, 69), (73, 79)], 1)
    b.house_row(base.SOUTH_FRONT, [(2, 8), (11, 18), (22, 29), (32, 38), (42, 49), (53, 59), (62, 68), (72, 79)])
    b.spot("parked_car", 21, 18)
    b.spot("parked_car_2", 57, 18)
    b.spot("mailbox", 30, base.NORTH_WALK)
    b.spot("mums", 66, base.NORTH_FRONT + 1)
    b.spot("flag", 15, base.NORTH_FRONT + 1)
    return b


def one_fiftieth():
    b = base.Block("150th_north", "150th Street, Whitestone: 12th Road to 12th Avenue." + ABOUT)
    b.avenue()
    b.side_street(28, "150th St")
    b.labels.append({"x": 12, "y": 15, "kind": "street", "name": "12th Ave"})
    west = [(2, 8), (11, 17), (19, 24)]
    east = [(39, 45), (48, 54), (56, 61)]
    for i, front in enumerate((base.NORTH_FRONT, base.SOUTH_FRONT, 37, 48, 58)):
        # Not every lot is built on: yards and trees between.
        b.house_row(front, [c for j, c in enumerate(west) if (i + j) % 4 != 3], i)
        b.house_row(front, [c for j, c in enumerate(east) if (i + j) % 5 != 2], i + 1)
    b.spot("parked_car", 9, 18)
    b.spot("parked_car_2", 52, 18)
    b.spot("mailbox", 38, base.NORTH_WALK)
    b.spot("mums", 14, 27)
    return b


def one_forty_ninth():
    b = base.Block("149th_north", "149th Street, Whitestone: 12th Avenue to 12th Road." + ABOUT, None)
    b.side_street(15, "149th St")
    b.house_row(8, [(3, 10), (26, 32), (36, 43)], 1)
    b.house_row(19, [(2, 9), (25, 32), (35, 41)])
    b.spot("parked_car", 21, 16)
    b.spot("mailbox", 23, 8)
    b.spot("mums", 39, 20)
    return b


def clintonville():
    b = base.Block("clintonville_north", "Clintonville Street, Whitestone: 12th Avenue to 12th Road." + ABOUT, None)
    b.side_street(35, "Clintonville St")
    b.house_row(8, [(6, 12), (15, 22), (25, 32)], 1)
    b.house_row(19, [(5, 12), (16, 23), (26, 32)])
    b.spot("parked_car", 35, 17)
    b.spot("mailbox", 33, 8)
    b.spot("mums", 8, 20)
    return b


if __name__ == "__main__":
    for block, name in ((west(), "12th_ave_west"), (one_fiftieth(), "150th_north"),
                        (east(), "12th_ave_east"), (one_forty_ninth(), "149th_north"),
                        (clintonville(), "clintonville_north")):
        block.write(os.path.join(base.OUT, name + "_blockout.json"))
        print("wrote %s_blockout.json" % name)
