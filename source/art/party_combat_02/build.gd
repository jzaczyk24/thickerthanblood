extends SceneTree

const IDS=["sergio","alex","darius","tina"]
const OUT="../../../assets/combat/party/"
const EXTRA={
 "sergio":["watch","intercept"],
 "alex":["call","command"],
 "darius":["knee","hold_this"],
 "tina":["first_aid","intervene"]
}

# Pick the valley between adjacent rows or figures, favoring the expected grid.
func cuts(hist):
 var out=[0]
 for n in range(1,4):
  var center=roundi(hist.size()*n/4.0)
  var radius=roundi(hist.size()*0.09)
  var best=INF
  var at=center
  for j in range(center-radius,center+radius):
   var score=hist[j]+abs(j-center)*0.05
   if score<best:
    best=score
    at=j
  out.append(at)
 out.append(hist.size())
 return out

func split(a):
 var rows=PackedInt32Array()
 rows.resize(a.get_height())
 for y in a.get_height():
  for x in a.get_width():
   if a.get_pixel(x,y).a<0.37: a.set_pixel(x,y,Color.TRANSPARENT)
   else: rows[y]+=1
 var ys=cuts(rows)
 var cells=[]
 for j in 4:
  var cols=PackedInt32Array()
  cols.resize(a.get_width())
  for y in range(ys[j],ys[j+1]):
   for x in a.get_width():
    if a.get_pixel(x,y).a>0:cols[x]+=1
  var xs=cuts(cols)
  for k in 4:
   var tile=a.get_region(Rect2i(xs[k],ys[j],xs[k+1]-xs[k],ys[j+1]-ys[j]))
   var mask=BitMap.new()
   mask.create_from_image_alpha(tile,0.42)
   var box=Rect2i()
   for poly in mask.opaque_to_polygons(Rect2i(Vector2i.ZERO,tile.get_size()),1.0):
    var bounds=Rect2i(Rect2(poly[0],Vector2.ZERO))
    for pt in poly:bounds=bounds.expand(Vector2i(pt))
    if bounds.get_area()>box.get_area():box=bounds
   assert(box.get_area()>500)
   cells.append(tile.get_region(box))
 return cells

func ink(a):
 var result=Image.create(64,64,false,Image.FORMAT_RGBA8)
 var origin=Vector2i((64-a.get_width())/2,63-a.get_height())
 for y in a.get_height():
  for x in a.get_width():
   var c=a.get_pixel(x,y)
   if c.a<0.48: continue
   var pt=origin+Vector2i(x,y)
   for d in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
    if result.get_pixelv(pt+d).a==0:result.set_pixelv(pt+d,Color("211825"))
   c.a=1.0
   result.set_pixelv(pt,c)
 return result

func _initialize():
 for id in IDS:
  if not FileAccess.file_exists("masters/"+id+".png"):continue
  var src=Image.load_from_file("masters/"+id+".png")
  src.convert(Image.FORMAT_RGBA8)
  var cells=split(src)
  var atlas=Image.create(256,256,false,Image.FORMAT_RGBA8)
  var reverse=atlas.duplicate()
  var sizes=[]
  for i in 16:
   var pic=cells[i]
   if id=="tina" and i in [0,1,2,3,10,11]:pic.flip_x()
   if id=="alex" and i in [0,1,2,3,10,11]:pic.flip_x()
   if id=="sergio" and i in [0,1,2,3,4,6,8,9,10,11]:pic.flip_x()
   sizes.append(pic.get_size())
   var h=heights(id)[i]
   var w=roundi(h*float(pic.get_width())/pic.get_height())
   if w>62:
    h=roundi(h*62.0/w)
    w=62
   pic.resize(w,h,Image.INTERPOLATE_LANCZOS)
   var tile=ink(pic)
   var at=Vector2i(i%4,i/4)*64
   if id=="darius":
    var alt=tile.duplicate()
    reverse_number(alt,i)
    paint_24(alt,i)
    if i<4:
     tile.flip_x()
     alt.flip_x()
     var tmp=tile
     tile=alt
     alt=tmp
    reverse.blit_rect(alt,Rect2i(0,0,64,64),at)
   atlas.blit_rect(tile,Rect2i(0,0,64,64),at)
  print(id,sizes)
  assert(atlas.save_png(OUT+id+"_battle.png")==OK)
  write_frames(id)
  if id=="darius":
   assert(reverse.save_png(OUT+"darius_mirrored_battle.png")==OK)
   write_frames(id,"darius_mirrored")
 quit()

func heights(_id):
 if _id=="tina":return [59,60,59,58,57,57,59,51,46,46,59,59,56,52,42,37]
 if _id=="alex":return [61,62,61,60,59,59,61,51,60,60,60,60,56,49,43,36]
 if _id=="darius":return [60,61,60,59,58,58,60,52,55,56,60,60,55,48,42,37]
 return [60,61,60,58,57,57,59,51,56,55,58,56,53,48,41,34]

func write_frames(id,output=""):
 # Each entry is [atlas index, milliseconds]. Held poses end on their last frame.
 var clips={
  "idle_w":[[0,420],[1,340],[0,240],[2,180]],
  "idle_s":[[0,420],[1,340],[0,240],[2,180]],
  "pose_guard":[[2,85],[3,165]],
  "pose_windup":[[2,65],[4,150]],
  "pose_strike":[[4,95],[5,160],[4,75],[2,95],[0,125]],
  "pose_hit":[[6,135],[7,140],[12,80],[0,85]],
  "pose_winded":[[12,400],[13,420]],
  "pose_down":[[7,105],[14,185],[15,180]],
  "pose_"+EXTRA[id][0]:[[8,130],[9,305],[8,95],[0,60]],
  "pose_"+EXTRA[id][1]:[[10,100],[11,300],[10,80],[0,95]]
 }
 if id=="sergio":clips.pose_intercept=[[10,70],[11,290],[3,80]]
 if id=="darius":clips.pose_knee=[[8,115],[9,175],[8,95],[2,90],[0,105]]
 if output=="":output=id
 var text='[gd_resource type="SpriteFrames" format=3]\n\n'
 text+='[ext_resource type="Texture2D" path="res://assets/combat/party/%s_battle.png" id="1_frames"]\n\n'%output
 for i in 16:
  text+='[sub_resource type="AtlasTexture" id="AtlasTexture_%d"]\natlas = ExtResource("1_frames")\nregion = Rect2(%d, %d, 64, 64)\n\n'%[i,i%4*64,i/4*64]
 var animations=[]
 for key in clips:
  var parts=[]
  for f in clips[key]:
   parts.append('{"duration": %.3f, "texture": SubResource("AtlasTexture_%d")}'%[f[1]/100.0,f[0]])
  var loop=key in ["idle_s","idle_w","pose_winded"]
  animations.append('{"frames": [%s], "loop": %d, "name": &"%s", "speed": 10.0}'%[", ".join(parts),int(loop),key])
 text+='[resource]\nanimations = ['+',\n'.join(animations)+']\n'
 var file=FileAccess.open(OUT+output+"_battle.tres",FileAccess.WRITE)
 file.store_string(text)

# Correct the small chest panel separately from the silhouette on mirrored fields.
func reverse_number(tile,i):
 var panels=[[30,20,9,8],[30,19,8,9],[29,23,8,7],[27,24,7,6],
  [33,22,8,8],[35,22,8,8],[32,17,7,7],[],
  [31,25,7,6],[32,25,6,6],[29,22,8,9],[36,22,8,8],
  [29,26,7,6],[],[],[]]
 var p=panels[i]
 if p.is_empty(): return
 var piece=tile.get_region(Rect2i(p[0],p[1],p[2],p[3]))
 piece.flip_x()
 tile.blit_rect(piece,Rect2i(Vector2i.ZERO,piece.get_size()),Vector2i(p[0],p[1]))

# Pixel masks are drawn in screen order before the combat renderer flips the sheet.
func paint_24(tile: Image, i: int):
 var panels = {
  6: [24,16,9,8],
  10: [26,21,9,9],
  11: [19,19,9,9],
  12: [26,25,9,7]
 }
 if not panels.has(i): return
 var p = panels[i]
 var digits = ["1110101","0010101","0010111","1110001","1000001","1110001"]
 for y in p[3]:
  for x in p[2]:
   var pos = Vector2i(63-p[0]-x,p[1]+y)
   var uv = Vector2i(x if p[2]==7 else x-1, y if p[3]==6 else y-1)
   var c = Color("702e34").lerp(Color("451e29"),float(y)/p[3])
   if Rect2i(0,0,7,6).has_point(uv) and digits[uv.y][uv.x]=="1":
    c = Color("ffdea5").lerp(Color("c68560"),float(y)/p[3])
   tile.set_pixelv(pos,c)
