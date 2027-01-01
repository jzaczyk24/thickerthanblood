extends SceneTree

func _initialize() -> void:
 run.call_deferred()

func run() -> void:
 var house := preload("res://estate.gd").new()
 root.add_child(house)
 assert(house.art.size()==17)
 var seen := [0]
 for r: int in seen:
  house.room = r
  var areas: Array = house.FLOOR[r]
  var connected := [areas[0]]
  for a: Rect2 in connected:
   for b: Rect2 in areas:
    if a.intersects(b) and not connected.has(b):
     connected.append(b)
  assert(connected.size()==areas.size())
  for d: Array in house.doors():
   if not seen.has(d[1]):
    seen.append(d[1])
   assert(house.inside(d[0]))
   for t: int in range(3):
    house.era = t
    house.feet = d[0]
    house.enter()
    assert(house.room==d[1] and house.inside(house.feet))
    house.queue_redraw()
    await process_frame
    house.enter()
    assert(house.room==r and house.feet==d[0])
 assert(seen.size()==13)
 print("PASS 13 connected maps, 84 round trips")
 quit()
