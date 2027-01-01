extends SceneTree
var room
func _initialize()->void:run.call_deferred()
func press(key:Key)->void:
 var e:=InputEventKey.new()
 e.keycode=key
 e.pressed=true
 room._unhandled_input(e)
func snap(id:String)->void:
 if DisplayServer.get_name()=="headless":return
 room.queue_redraw()
 await RenderingServer.frame_post_draw
 var frame:=root.get_texture().get_image()
 frame.resize(640,360,Image.INTERPOLATE_NEAREST)
 assert(frame.save_png("res://"+id+".png")==OK)
func run()->void:
 room=load("res://main.tscn").instantiate()
 root.add_child(room)
 await process_frame
 assert(room.textures.size()==25 and room.chime.stream!=null)
 press(KEY_E)
 assert(room.mode==0)
 var queue:Array[Vector2]=[room.START]
 var seen:Dictionary={room.START:true}
 var i:=0
 while i<queue.size():
  var pt:=queue[i]
  i+=1
  for d:Vector2 in [Vector2.LEFT,Vector2.RIGHT,Vector2.DOWN,Vector2.UP]:
   var q:=pt+d*4
   if not seen.has(q) and room.free_at(q):
    seen[q]=true
    queue.append(q)
 for goal:Vector2 in [Vector2(256,376),Vector2(96,256),Vector2(424,168),Vector2(112,160),Vector2(256,232),Vector2(48,200),Vector2(456,224)]:
  assert(seen.has(goal))
 for obstacle:Rect2 in room.BLOCKS:assert(not seen.has(obstacle.get_center().snapped(Vector2(4,4))))
 room.pos=Vector2(256,236)
 await snap("floor")
 room.pos=Vector2(96,256)
 press(KEY_E)
 assert(room.mode==1)
 await snap("card")
 for n in 4:
  assert(room.bout==n)
  press(KEY_E)
  assert(room.mode==2)
  await snap("match"+str(n))
  press(KEY_B)
  press(KEY_RIGHT)
 assert(room.bout==0)
 press(KEY_B)
 room.pos=Vector2(256,376)
 await process_frame
 await process_frame
 assert(room.mode==-1)
 print("PASS: hall, promoter, four previews, exit, ",seen.size()," connected positions")
 room.chime.stop()
 room.queue_free()
 await process_frame
 await process_frame
 quit()
