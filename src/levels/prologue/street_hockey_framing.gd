class_name StreetHockeyFraming
extends Resource
## The spatial and camera reference for "Car!" (docs/QUEENS_DEEP_CUTS.md,
## "Whitestone"; STORY_BIBLE.md, "Street hockey"). In 1990 the boys drag the
## goal to the curb for a passing car; in 2002 the same curb is framed from
## the same spot while the brothers are in the car and "GAME ON!" follows
## them down the block.
##
## Everything is measured from one point on the curb line ([member
## curb_anchor] in the 1990 street, data/prologue/street_hockey_framing.tres),
## so the 2002 scene can put the anchor on its own curb and get the same shot:
## camera, goal, kids, the car's lane and where the bakery sits in frame.
## North is up in both; the street runs east-west below the curb.

## The anchor in the 1990 street (street_1990.tscn), on the curb line.
@export var curb_anchor: Vector2 = Vector2(600, 300)
## Camera centre, from the anchor. The camera is held here for the game.
@export var camera_offset: Vector2 = Vector2(0, 0)
## Visible area at native resolution (no zoom), for checks.
@export var view_size: Vector2 = Vector2(640, 360)
## The goal where they play, and where it waits at the curb for the car.
@export var goal_play_offset: Vector2 = Vector2(0, 118)
@export var goal_curb_offset: Vector2 = Vector2(0, 20)
## Half the goal's width: each post is this far either side of its centre.
@export var post_half_width: float = 22.0
## Where the puck is dropped, from the goal's play spot.
@export var faceoff_offset: Vector2 = Vector2(0, -64)
## The kid holding the spare sticks (on the curb) and the goalie.
@export var stick_kid_offset: Vector2 = Vector2(-150, -4)
@export var goalie_offset: Vector2 = Vector2(0, 126)
## The car's lane: its base line, and where it waits and leaves (x).
@export var car_lane_offset_y: float = 104.0
@export var car_wait_offset_x: float = -420.0
@export var car_leave_offset_x: float = 760.0
## A landmark that must stay in frame: the bakery door in 1990.
@export var landmark_name: String = "bakery door"
@export var landmark_offset: Vector2 = Vector2(232, -76)
## Where play is allowed (the puck's box), from the anchor.
@export var rink: Rect2 = Rect2(-300, 12, 600, 166)


func camera_center(anchor: Vector2 = curb_anchor) -> Vector2:
	return anchor + camera_offset


func view_rect(anchor: Vector2 = curb_anchor) -> Rect2:
	return Rect2(camera_center(anchor) - view_size / 2.0, view_size)


func goal_play(anchor: Vector2 = curb_anchor) -> Vector2:
	return anchor + goal_play_offset


func goal_curb(anchor: Vector2 = curb_anchor) -> Vector2:
	return anchor + goal_curb_offset


func landmark(anchor: Vector2 = curb_anchor) -> Vector2:
	return anchor + landmark_offset


func rink_rect(anchor: Vector2 = curb_anchor) -> Rect2:
	return Rect2(anchor + rink.position, rink.size)
