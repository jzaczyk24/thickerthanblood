extends SceneTree
func _initialize():
 call_deferred("test")
func test():
 var scene=load("res://main.tscn").instantiate()
 root.add_child(scene)
 var seen={}
 for r in scene.TRIPS.size():
  for i in scene.path_ids().size():
   var id=scene.path_ids()[scene.step]
   await process_frame
   await process_frame
   assert(scene.pictures.has(id))
   seen[id]=true
   scene.change(0,1)
  assert(scene.step==0)
  scene.change(0,-1)
  assert(scene.step==scene.path_ids().size()-1)
  scene.change(1,0)
 assert(scene.route==0 and seen.size()==28)
 var routes=JSON.parse_string(FileAccess.get_file_as_string("res://routes.json"))
 var paths=0
 for service in routes:
  for pair in routes[service]:
   for id in routes[service][pair]: assert(seen.has(id))
   paths+=1
 assert(paths==10)
 print("PASS ten route sequences resolve")
 print("PASS all 28 images, seven sequences and wraparound")
 quit()
