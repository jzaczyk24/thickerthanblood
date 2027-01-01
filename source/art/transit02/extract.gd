extends SceneTree

const GROUPS = {
 "rail":["seven","n","e","bus"],
 "platform":["main","jackson7","lic","astoria"],
 "station":["jamaica","jackson_e","fare","transfer"],
 "flushing":["club","food_court","pool","restaurant"],
 "grounds":["malba","warehouse","court","arcade"],
 "connections":["agency","service","whitestone","q44"],
 "mezzanines":["jackson_hall","astoria_hall","jamaica_hall","lic_hall"]
}

func _initialize():
 var sheet=Image.create(1280,1260,false,Image.FORMAT_RGB8)
 var row=0
 for group in GROUPS:
  var src=Image.load_from_file("res://masters/"+group+".png")
  var w=src.get_width()/2
  var h=src.get_height()/2
  print(group," ",w,"x",h)
  for i in 4:
   var pic=src.get_region(Rect2i(i%2*w+6,i/2*h+6,w-12,h-12))
   pic.convert(Image.FORMAT_RGB8)
   pic.resize(640,360,Image.INTERPOLATE_LANCZOS)
   assert(pic.save_png("res://Review/art/"+GROUPS[group][i]+".png")==OK)
   pic.resize(320,180,Image.INTERPOLATE_LANCZOS)
   sheet.blit_rect(pic,Rect2i(0,0,320,180),Vector2i(i*320,row*180))
  row+=1
 sheet.save_png("res://index.png")
 quit()
