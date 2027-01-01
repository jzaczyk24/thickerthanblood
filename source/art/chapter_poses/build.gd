extends SceneTree
# Pick the valley between adjacent rows or figures, favoring the expected grid.
func cuts(hist,count):
 var out=[0]
 for n in range(1,count):
  var center=roundi(hist.size()*n/float(count))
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
 var ys=cuts(rows,2)
 var cells=[]
 for j in 2:
  var cols=PackedInt32Array()
  cols.resize(a.get_width())
  for y in range(ys[j],ys[j+1]):
   for x in a.get_width():
    if a.get_pixel(x,y).a>0:cols[x]+=1
  var xs=cuts(cols,4)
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
 var result=Image.create(128,64,false,Image.FORMAT_RGBA8)
 var soles=a.get_region(Rect2i(0,a.get_height()-5,a.get_width(),5)).get_used_rect()
 var anchor=soles.position.x+soles.size.x/2
 var origin=Vector2i(clampi(64-anchor,1,127-a.get_width()),62-a.get_height())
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

const IDS=["foreman","boxer","burgundy","umbrella"]
const SIGNATURE=["hard_hat","uppercut","cuff","lean"]
const OUT="../../../assets/bosses/chapter/"

func _initialize():
 for id in IDS:
  if not FileAccess.file_exists("masters/"+id+".png"):continue
  var src=Image.load_from_file("masters/"+id+".png")
  src.convert(Image.FORMAT_RGBA8)
  var cells=split(src)
  var sheet=Image.create(512,128,false,Image.FORMAT_RGBA8)
  var idle=Image.load_from_file(id+".png")
  idle.convert(Image.FORMAT_RGBA8)
  sheet.blit_rect(idle,Rect2i(0,0,48,64),Vector2i(40,0))
  var h0=idle.get_used_rect().size.y
  var sizes=[]
  for i in range(1,8):
   var pic=cells[i]
   sizes.append(pic.get_size())
   var h=roundi(h0*[1,.95,.94,.96,.93,.79,.59,1][i])-2
   var w=mini(124,roundi(h*float(pic.get_width())/pic.get_height()))
   pic.resize(w,h,Image.INTERPOLATE_LANCZOS)
   sheet.blit_rect(ink(pic),Rect2i(0,0,128,64),Vector2i(i%4,i/4)*Vector2i(128,64))
  print(id," ",h0," ",sizes)
  assert(sheet.save_png(OUT+id+".png")==OK)
  frames(id)
 quit()

func frames(id):
 var text='[gd_resource type="SpriteFrames" load_steps=10 format=3]\n\n'
 text+='[ext_resource type="Texture2D" path="res://assets/bosses/chapter/%s.png" id="1_frames"]\n\n'%id
 var clips=[]
 var poses=["idle","guard","strike","hit","windup","winded","down",SIGNATURE[IDS.find(id)]]
 for i in 8:
  text+='[sub_resource type="AtlasTexture" id="AtlasTexture_%d"]\natlas = ExtResource("1_frames")\nregion = Rect2(%d, %d, %d, 64)\n\n'%[i,40 if i==0 else i%4*128,i/4*64,48 if i==0 else 128]
  for key in (["idle_e","idle_s","idle_w"] if i==0 else ["pose_"+poses[i]]):
   clips.append('{"frames": [{"duration": 1.0, "texture": SubResource("AtlasTexture_%d")}], "loop": true, "name": &"%s", "speed": 5.0}'%[i,key])
 text+='[resource]\nanimations = ['+',\n'.join(clips)+']\nmetadata/faces_left = true\n'
 FileAccess.open(OUT+id+".tres",FileAccess.WRITE).store_string(text)
