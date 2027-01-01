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

func ink(a,height):
 var result=Image.create(128,height,false,Image.FORMAT_RGBA8)
 var soles=a.get_region(Rect2i(0,a.get_height()-5,a.get_width(),5)).get_used_rect()
 var anchor=soles.position.x+soles.size.x/2
 var origin=Vector2i(clampi(64-anchor,1,127-a.get_width()),height-2-a.get_height())
 for y in a.get_height():
  for x in a.get_width():
   var c=a.get_pixel(x,y)
   if c.a<0.48: continue
   var pt=origin+Vector2i(x,y)
   for d in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
    if result.get_pixelv(pt+d).a==0:result.set_pixelv(pt+d,Color("211825"))
   c.a=1.0
   result.set_pixelv(pt,c)
 # Retain the largest connected silhouette after downsampling and inking.
 var mask=BitMap.new()
 mask.create_from_image_alpha(result)
 var largest=[]
 for y in height:
  for x in 128:
   if not mask.get_bit(x,y):continue
   var points=[Vector2i(x,y)]
   mask.set_bit(x,y,false)
   var cursor=0
   while cursor<points.size():
    var pt=points[cursor]
    cursor+=1
    for d in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
     var n=pt+d
     if Rect2i(0,0,128,height).has_point(n) and mask.get_bitv(n):
      mask.set_bitv(n,false)
      points.append(n)
   if points.size()>largest.size():largest=points
 var clean=Image.create(128,height,false,Image.FORMAT_RGBA8)
 for pt in largest:clean.set_pixelv(pt,result.get_pixelv(pt))
 return clean

const IDS=["mastery_flushing_1","mastery_flushing_2","mastery_flushing_3","mastery_flushing_4","mastery_jackson_heights","mastery_jamaica","mastery_lic","mastery_whitestone","retired_boxer","sparring_partner","wrestler_1","wrestler_2","wrestler_3","wrestling_champion"]
const SIGNATURE=["side_kick","body_hook","roundhouse","knee","hammer","uppercut","shove","overhand","hook","cross","tackle","clothesline","elbow","bear_hug"]
const OUT="../../../assets/bosses/challenge/"

func _initialize():
 for id in IDS:
  if not FileAccess.file_exists("masters/"+id+".png"):continue
  var src=Image.load_from_file("masters/"+id+".png")
  src.convert(Image.FORMAT_RGBA8)
  assert(src.get_pixel(0,0).a<0.1, id+" requires transparent art")
  var cells=split(src)
  var idle=Image.load_from_file(OUT+id+".png")
  idle.convert(Image.FORMAT_RGBA8)
  var height=idle.get_height()
  var sheet=Image.create(512,height*2,false,Image.FORMAT_RGBA8)
  var replace_idle=id.begins_with("mastery_") and id!="mastery_flushing_2"
  var width=128 if replace_idle else idle.get_width()
  if not replace_idle:
   sheet.blit_rect(idle,Rect2i(Vector2i.ZERO,idle.get_size()),Vector2i(64-width/2,0))
  var h0=idle.get_used_rect().size.y
  var sizes=[]
  for i in range(0 if replace_idle else 1,8):
   if i==2 and replace_idle:
    sheet.blit_rect(idle,Rect2i(Vector2i.ZERO,idle.get_size()),Vector2i(320-idle.get_width()/2,0))
    continue
   var pic=cells[i]
   sizes.append(pic.get_size())
   var h=roundi(h0*[1,.95,.94,.96,.93,.79,.59,1][i])-2
   var w=mini(124,roundi(h*float(pic.get_width())/pic.get_height()))
   pic.resize(w,h,Image.INTERPOLATE_LANCZOS)
   sheet.blit_rect(ink(pic,height),Rect2i(0,0,128,height),Vector2i(i%4,i/4)*Vector2i(128,height))
  if replace_idle:
   var bounds=sheet.get_region(Rect2i(0,0,128,height)).get_used_rect()
   width=2*maxi(64-bounds.position.x,bounds.end.x-64)
  print(id," ",h0," ",sizes)
  assert(sheet.save_png(OUT+id+"_poses.png")==OK)
  frames(id,width,height)
 quit()

func frames(id,width,height):
 var text='[gd_resource type="SpriteFrames" load_steps=10 format=3]\n\n'
 text+='[ext_resource type="Texture2D" path="res://assets/bosses/challenge/%s_poses.png" id="1_frames"]\n\n'%id
 var clips=[]
 var poses=["idle","guard","strike","hit","windup","winded","down",SIGNATURE[IDS.find(id)]]
 for i in 8:
  text+='[sub_resource type="AtlasTexture" id="AtlasTexture_%d"]\natlas = ExtResource("1_frames")\nregion = Rect2(%d, %d, %d, %d)\n\n'%[i,64-width/2 if i==0 else i%4*128,i/4*height,width if i==0 else 128,height]
  for key in (["idle_e","idle_s","idle_w"] if i==0 else ["pose_"+poses[i]]):
   clips.append('{"frames": [{"duration": 1.0, "texture": SubResource("AtlasTexture_%d")}], "loop": true, "name": &"%s", "speed": 5.0}'%[i,key])
 text+='[resource]\nanimations = ['+',\n'.join(clips)+']\nmetadata/faces_left = true\n'
 FileAccess.open(OUT+id+".tres",FileAccess.WRITE).store_string(text)
