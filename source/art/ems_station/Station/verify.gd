extends SceneTree
func _initialize():
 call_deferred("run")
func run():
 var room=load("res://main.tscn").instantiate()
 root.add_child(room)
 room.accept()
 room.compose().save_png("res://review_bay.png")
 var todo=[room.START]
 var seen={room.START:true}
 var spots={}
 while todo:
  var p=todo.pop_back()
  room.feet=p
  spots[room.nearby()]=p
  for d in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
   var n=p+d*4
   if not seen.has(n) and room.clear_at(n):
    seen[n]=true
    todo.append(n)
 for k in ["coffee","dispatch","partner","exit"]:
  room.feet=spots[k]
  room.accept()
  assert(room.mode==("handoff" if k=="exit" else k))
  assert(room.compose().get_size()==Vector2i(640,360))
  room.accept()
 assert(room.stage==2 and room.mode=="exterior")
 room.accept()
 room.feet=spots.partner
 room.accept()
 room.accept()
 room.feet=spots.exit
 room.accept()
 assert(room.mode=="exterior" and room.stage==2)
 print("PASS ",seen.size()," reachable positions, all stops and single handoff")
 quit()
