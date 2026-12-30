const fs=require('fs'),{PNG}=require('pngjs')
const dirs='e se s sw w nw n ne'.split(' ')
for(const name of ['tina','darius']){
const T=name==='tina', sheet=new PNG({width:240,height:512}),path='assets/characters/'+name+'/'+name
const k=0x100d19,white=0xffefda,gold=0xffcd66,
[s,a,b,c]=T?[0x763b34,0xb66241,0xe7985d,0xffc781]:[0x512330,0x863f2d,0xbb602f,0xe68b49],
[j,l,m,h]=T?[0x22242a,0x373c34,0x535941,0x85845c]:[0x391629,0x652135,0x9e3241,0xde5b50],
p=0x1d1b2c,q=T?0x333243:0x363247,u=T?0x4b485c:0x555069
for(let d=0;d<8;d++)for(let f=0;f<5;f++){
const side=d%4===0,back=d>4,diag=d%2,xdir=side?1:diag?.69:0,z=side?0:(back?-1:1)*(diag?.73:1),flip=d>=3&&d<=5,
stride=[0,1,0,-1,0][f],pass=[0,0,1,0,-1][f],bob=pass?-1:0,Y=bob+(T?2:0)
function dot(x,y,C){x=Math.round(x);y=Math.round(y);let i=4*((64*d+y)*240+48*f+23+(flip?-x:x));if(x< -23||x>22||y<0||y>63)throw Error([d,f,x,y]);sheet.data.writeUInt32BE(C*256+255,i)}
function box(x,y,w,v,C){for(let i=0;i<w;i++)for(let n=0;n<v;n++)dot(x+i,y+n,C)}
function oval(x,y,w,v,C){for(let i=-w;i<=w;i++)for(let n=-v;n<=v;n++)if((i/(w+.35))**2+(n/(v+.35))**2<=1)dot(x+i,y+n,C)}
function line(x,y,X,B,C,r=0){let N=Math.ceil(Math.max(Math.abs(X-x),Math.abs(B-y)))||1;for(let i=0;i<=N;i++)oval(x+(X-x)*i/N,y+(B-y)*i/N,r,r,C)}
function leg(i){
let swing=stride*i, lift=Math.max(0,pass*i),hip=i*(side?1:back&&diag?-4:4),foot=hip+Math.round(xdir*(swing*(T?9:11)-lift*3)),floor=63-(diag&&!f&&i===1?2:0)-(swing*z<0?3:0)-lift*5,
knee=hip+Math.round(xdir*(swing*5+lift*3)),r=T?3:4
for(let [R,C] of [[r+1,k],[r,p],[r-1,q]]){
line(hip,39+bob,knee,48+bob,C,R);line(knee,48+bob,foot,floor-5,C,R)}
line(hip-2,42+bob,knee-2,47+bob,u);line(knee-2,50+bob,foot-2,floor-6,u)
line(knee-1,49+bob,knee+2,48+bob,p);line(knee-2,48+bob,knee+1,47+bob,u);line(foot-2,floor-7,foot+2,floor-8,p);box(foot-2,floor-6,3,1,u);dot(knee-2,46+bob,0x73677b)
let x=foot-4+(side?1:0),w=side?11:diag?10:9
box(x+1,floor-5,w-3,6,k);box(x,floor-3,w,4,k);box(x+1,floor-4,w-4,4,T?p:0x913341)
box(x+1,floor-2,w-2,2,T?0x383442:0xdfd5ce);box(x+2,floor-3,w-4,1,T?0x696274:white);box(x+1,floor-2,2,1,T?0x575367:white);box(x+3,floor-4,3,1,T?0x494153:0xb37270)
if(!T)box(x+2,floor-1,2,1,h); if(i===1&&side){box(x+1,floor-2,w-2,2,T?p:0x907479);line(hip,41+bob,knee,48+bob,p,3);line(knee,48+bob,foot,floor-5,p,3)}
}
leg(1);leg(-1)
function number(X,y){["1110101","0010101","1110111","1000001","1110001"].forEach((row,r)=>[...row].forEach((v,i)=>{if(v==="1")dot(X-3+i,y+r,white)}))}
function arm(i){
let swing=-stride*i,shoulder=side?(i===1?2:-2):i*(diag?(back?-7:7):9),elbow=shoulder+Math.round(xdir*swing*4)+(side?0:back&&diag?-i:i),hand=shoulder+Math.round(xdir*(swing*9+2)),end=42+Y-Math.abs(stride)*2-Math.round(z*swing*2)
for(let [r,C] of [[4,k],[3,T?j:s],[2,T?m:b]]){
line(shoulder,26+Y,elbow,34+Y,C,r);line(elbow,34+Y,hand,end-2,C,r)}
if(!T){line(shoulder,26+Y,elbow,31+Y,0xb99da0,3);line(shoulder-1,26+Y,elbow-1,30+Y,white,2)}
else {line(shoulder-1,25+Y,elbow-2,32+Y,h);line(elbow-2,34+Y,elbow+1,33+Y,l)}
oval(hand,end,3,3,k);oval(hand,end,2,2,a);box(hand-1,end-1,3,2,c);dot(hand+1,end+1,b)
if(i===-1){box(hand-2,end-4,5,2,T?p:gold);dot(hand,end-4,white)}
}
arm(1)
let w=side?6:diag?8:9
for(let y=21;y<=40;y++){
let r=w-(y===21?3:y===22?1:T&&y>30&&y<38?1:0)
box(-r,y+Y,2*r+1,1,k);box(1-r,y+Y,2*r-1,1,l);box(3-r,y+Y,2*r-5,1,m)
}
line(2-w,26+Y,2-w,35+Y,h);line(-w+3,37+Y,w-2,36+Y,l);line(2-w,38+Y,5-w,37+Y,j);box(w-4,38+Y,3,1,h);if(T){line(2-w,34+Y,5-w,36+Y,j);line(w-2,34+Y,w-5,36+Y,j)}
let center=diag?3:0
if(!back&&!side){
for(let i of [-1,1]){
line(center+i*5,23+Y,center,28+Y,T?j:white,1)
line(center+i*5,23+Y,center,29+Y,gold)
if(T)line(center+i*6,24+Y,center+i*3,30+Y,h)
}
if(T){line(center,29+Y,center,39+Y,j);line(center-1,30+Y,center+1,30+Y,gold);line(center,29+Y,center,32+Y,gold)}
else {dot(center,29+Y,white);number(center,31+Y)}
}else if(!T&&back){number(-center,28+Y)}
if(!T&&!side)box(-w+1,39+Y,2*w-1,1,white)
if(!side&&!diag)arm(1)
arm(-1)
const hair=0x251522,mid=T?0x48232a:0x3a1c24,shine=T?0x81412c:0x623126
function curl(x,y,r){oval(x,y,r,r,k);oval(x,y,r-1,r-1,hair);oval(x-1,y-1,r-2,r-2,mid);box(x-2,y-r+1,2,1,shine)}
function pony(){
let X=side?-10:diag?-8:0
for(let t=0;t<7;t++){let x=X+(side||diag?-1:1)*(t%2*2+Math.round(t/3))+Math.round(t*pass/4);curl(x,8+Y+t*3,t<5?5:4);if(!side)curl(x+4,9+Y+t*3,t<5?4:3)}
}
if(T&&!back&&(side||diag))pony()
oval(0,12+Y,10,10,k);oval(0,11+Y,9,9,hair)
if(back&&diag){oval(7,15+Y,2,3,s);oval(7,15+Y,1,2,b);dot(7,18+Y,white)}
if(!back){
let X=side?4:diag?2:0,R=side?6:8
oval(X,15+Y,R,8,k);oval(X,15+Y,R-1,7,a);oval(X+1,15+Y,R-2,6,b)
box(X-2,19+Y,5,2,b)
if(side||diag){oval(X-R+1,16+Y,2,3,s);oval(X-R+1,16+Y,1,2,b);dot(X-R+1,18+Y,white)}
for(let e of side?[7]:diag?[2,8]:[-4,4]){
box(e-2,12+Y,4,1,k);box(e-2,14+Y,4,4,white);box(e+(side||diag?0:-1),13+Y,2,5,k);dot(e-1,14+Y,white);dot(e,16+Y,0x503028);if(T)box(e-2,13+Y,4,1,k);dot(e,17+Y,k)
}
let nose=side?9:diag?6:0
dot(nose,17+Y,c);dot(nose-1,18+Y,a);dot(nose+1,17+Y,a);box(nose-2,19+Y,3,1,T?0x873737:s)
if(!T){box(nose-2,21+Y,3,2,hair);line(nose-4,20+Y,nose-2,21+Y,s)}
}
if(T){
for(let i=-3;i<=3;i++)curl(i*3,6+Y+Math.round(i*i*.5),i===0?3:4)
if(!back){for(let i of side||diag?[-1]:[-1,1]){curl(i*9,15+Y,3);curl(i*10,20+Y,3);dot(i*8,19+Y,gold)}}
else {curl(0,14+Y,5);curl(3,10+Y,4);pony()}
}else{
if(side||diag){for(let t=0;t<4;t++){let y=Y+4+t*3;line(-8,y+3,0,y,k,1);line(-7,y+2,0,y,shine);line(0,y,6-t*2,y+1,mid)}}
else for(let x=-6;x<=6;x+=3){line(x,5+Y+Math.abs(x)/3,x*1.25,(back?18:9)+Y,k,1);line(x,5+Y+Math.abs(x)/3,x*1.25,(back?17:8)+Y,shine)}
if(back||side||diag)for(let t=0;t<3;t++){let x=side?-9:diag?-8:0;line(x+t*3-3,16+Y,x+t*3-4+pass,22+Y+t%2,k,1);line(x+t*3-3,16+Y,x+t*3-4+pass,21+Y+t%2,mid)}
}
}
fs.writeFileSync(path+'_sheet.png',PNG.sync.write(sheet))
}
for(let n of ['darius','tina']){
let path='assets/characters/'+n+'/'+n
let txt='[gd_resource type="SpriteFrames" format=3]\n\n[ext_resource type="Texture2D" path="res://'+path+'_sheet.png" id="1_sheet"]\n\n',an=[]
for(let [r,d] of dirs.entries())for(let act of ['idle','walk']){
let walk=act==='walk',frames=[]
for(let f of walk?[1,2,3,4]:[0]){
let id='AtlasTexture_'+d+'_'+f
txt+='[sub_resource type="AtlasTexture" id="'+id+'"]\natlas = ExtResource("1_sheet")\nregion = Rect2('+f*48+', '+r*64+', 48, 64)\n\n'
frames.push('{"duration": 1.0, "texture": SubResource("'+id+'")}')
}
an.push('{\n"frames": ['+frames.join(', ')+'],\n"loop": true,\n"name": &"'+act+'_'+d+'",\n"speed": '+(walk?8:5)+'.0\n}')
}
fs.writeFileSync(path+'_frames.tres',txt+'[resource]\nanimations = ['+an.join(', ')+']\n')
}
