extends SceneTree
func img(id:String)->Image:
 var a:=Image.load_from_file("res://"+id+".png")
 a.convert(Image.FORMAT_RGBA8)
 return a
func add(bg:Image,t:Image,p:Vector2i)->void:
 bg.blend_rect(t,Rect2i(Vector2i.ZERO,t.get_size()),p)
func _initialize()->void:
 var room=load("res://main.tscn").instantiate()
 var bg:=img("art/staffed")
 for a:Array in room.layers:
  var s:=img("art/"+str(a[0]))
  var y:int=s.get_height()
  if a[0] in ["promoter","tank"]:
   s.resize(60,80,Image.INTERPOLATE_NEAREST)
   y=76
  add(bg,s,Vector2i(a[1]+64-s.get_width()/2,a[2]+80-y))
 var hero:=img("review/sergio").get_region(Rect2i(0,384,48,64))
 hero.resize(60,80,Image.INTERPOLATE_NEAREST)
 add(bg,hero,Vector2i(290,320))
 bg.save_png("res://house.png")
 var ring:=img("art/title")
 var sergio:=img("review/battle").get_region(Rect2i(48,0,48,64))
 sergio.flip_x()
 add(ring,sergio,Vector2i(143,135))
 add(ring,img("review/wrestling_champion"),Vector2i(435,128))
 ring.save_png("res://championship.png")
 room.chime.free()
 room.free()
 quit()
