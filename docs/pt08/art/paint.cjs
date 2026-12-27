// Run from repository root. Node 24 + sharp 0.35.6. All layout is in world pixels.
const s=require('sharp'),fs=require('node:fs'),assert=require('node:assert/strict')
const root='assets/environment/pt06/',out='assets/pt08/'
const atlas=__dirname+'/props.png',wall=__dirname+'/walls.png'
const clamp=v=>Math.max(0,Math.min(255,Math.round(v)))
const raw=(width,height)=>({raw:{width,height,channels:4}})
async function crop(src,left,top,width,height,w,h,alpha=false){
 let buf=await s(src).extract({left,top,width,height}).resize(w,h,{fit:'fill',kernel:'lanczos2'}).ensureAlpha().raw().toBuffer()
 for(let i=0;i<buf.length;i+=4){
  if(alpha&&buf[i+3]<132){buf.writeUInt32BE(0,i);continue}
  buf[i+3]=255
  for(let j=0;j<3;j++)buf[i+j]=clamp(Math.round((buf[i+j]-104)*1.1/8)*8+104)
 }
 return s(buf,raw(w,h)).png({palette:true,colours:alpha?56:164,dither:0}).toBuffer()
}
const props={
 arcade:[106,14,286,481,47,84],cold:[550,14,228,485,41,91],barber:[930,40,275,446,32,62],
 night:[1362,27,317,463,34,50],convoy:[24,574,851,273,140,57],drive:[124,34,814,1430,100,134],hifi:[1270,527,489,336,78,50]
}
let sprites={}
const layer=(input,left,top)=>({input,left,top})
async function objects(){
 for(let [k,a] of Object.entries(props)){
  sprites[k]=await crop(k==="drive"?__dirname+"/sedan.png":atlas,...a,true)
  if(k==='drive')fs.writeFileSync(out+k+'.png',sprites[k])
 }
 await s({create:{width:48,height:64,channels:4,background:'#00000000'}}).composite([layer(sprites.barber,8,1)]).png().toFile(out+'barber.png')
 await s({create:{width:140,height:70,channels:4,background:'#00000000'}}).composite([layer(sprites.convoy,0,10)]).png().toFile(out+'convoy.png')
}
// Hand-cut bitmap type shared with the calibrated ruler
const font='ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 /.-'.split('')
const glyphs='0e11111f111111 1e11111e11111e 0f10101010100f 1e11111111111e 1f10101e10101f 1f10101e101010 0f10101711110f 1111111f111111 0e04040404040e 0702020212120c 11121418141211 1010101010101f 111b1515111111 11191513111111 0e11111111110e 1e11111e101010 0e11111115120d 1e11111e141211 0f10100e01011e 1f040404040404 1111111111110e 11111111110a04 11111111151b11 11110a040a1111 11110a04040404 1f01020408101f 0e11131519110e 040c040404040e 0e11010204081f 1e01010e01011e 02060a121f0202 1f10101e01011e 0e10101e11110e 1f010204080808 0e11110e11110e 0e11110f01010e 00000000000000 01010204081010 00000000000c0c 0000001f000000'.split(' ')
const backs={juniper_valley:[0,347],clothing_shop:[352,314],pizzeria:[671,255],barber_shop:[929,324]}
const schemes={
 sergio_room:[192,328,146,1],alex_room:[195,76,122,1],morales_house:[174,344,206,1],
 malba_house:[179,333,207,1],bakery:[185,152,195,1],lou_landing:[184,489,168,1],apartment:[96,367,130,1],
 pizzeria:[96,233,170,1],barber_shop:[96,191,136,1],bodega:[96,330,204,-1],
 clothing_shop:[96,131,154,1],electronics_shop:[96,262,120,-1],deli:[96,89,168,1],juniper_valley:[96,249,162,1]
}
async function paint(k){
 const src=k==='clothing_shop'?'assets/environment/whitestone/interiors/clothing_shop/back.png':root+k+'/back.png'
 const {data:b,info:{width:W,height:H}}=await s(src).ensureAlpha().raw().toBuffer({resolveWithObject:true})
 const [floor,light,radius,warm]=schemes[k],shop=floor===96&&k!=='apartment'
 const pos=(x,y)=>(y*W+x)*4
 function box(x,y,w,h,c){
  assert(x>=0&&y>=0&&x+w<=W&&y+h<=H,k)
  for(let j=y;j<y+h;j++)for(let i=x;i<x+w;i++)b.writeUInt32BE(parseInt(c+'ff',16),pos(i,j))
 }
 function label(x,y,str,c,scale=1){
  x-=Math.floor((str.length*6-1)*scale/2)
  for(const a of str){
   const f=glyphs[font.indexOf(a)]
   for(let j=0;j<7;j++)for(let i=0;i<5;i++)if(parseInt(f.slice(j*2,j*2+2),16)&(16>>i))box(x+i*scale,y+j*scale,scale,scale,c)
   x+=6*scale
  }
 }
 function plaque(x,y,str,scale=1,col='51212a'){
  let w=str.length*6*scale+14,h=7*scale+10
  box(x-w/2+2,y+3,w,h,'251921');box(x-w/2,y,w,h,'f5c388');box(x-w/2+1,y+1,w-2,h-2,col)
  label(x,y+5,str,'fff0cf',scale)
 }
 async function paste(img,x,y){
  let {data:a,info:{width:w,height:h}}=await s(img).ensureAlpha().raw().toBuffer({resolveWithObject:true})
  for(let j=0;j<h;j++)for(let i=0;i<w;i++){let p=4*(i+j*w);if(a[p+3]>127)b.writeUInt32BE(a.readUInt32BE(p),pos(i+x,j+y))}
 }
 function shade(x,y,v){
  let p=pos(x,y)
  for(let j=0;j<3;j++)b[p+j]=clamp(b[p+j]*(1-v)+[24,15,37][j]*v)
 }
 function cast(x,y,w,h,len,dx=1){
  for(let j=0;j<len;j++)for(let i=0;i<w;i++){
   const X=x+i+Math.floor(j*dx),Y=y+j
   if(X>=0&&X<W&&Y<H)shade(X,Y,j<3?.55:h*(1-j/(len*2)))
  }
 }
 if(backs[k]){
  const [y,h]=backs[k]
  if(k==='barber_shop'){let stations=await crop(wall,1,y,1252,h,320,104);await paste(stations,32,0);await s(stations).extract({left:16,top:21,width:288,height:83}).png().toFile(out+'stations.png')}
  else if(k==='pizzeria')await paste(await crop(wall,1,y,1252,h,476,96),32,0)
  else await paste(await crop(wall,1,y,1252,h,W-64,96),32,0)
 }
 if(k==='clothing_shop'){
  plaque(130,31,'FULL COURT PRESS',1,'172442')
  for(let j=96;j<336;j+=12){
   let x=49+((j/12*47)%112)
   for(;x<476;x+=128)box(x,j,1,12,'784d38')
  }
  cast(32,212,160,.37,19);cast(386,120,60,.32,12)
  for(let y of [192,272])cast(304,y,128,.32,17)
 }
 if(k==='pizzeria'){
  plaque(278,12,'JIMMY S PIZZA',2)
  // The apostrophe: centred in the gap so it can't read as part of the S.
  box(264,17,4,6,'fff0cf');box(262,23,4,2,'fff0cf')
  box(367,6,137,73,'4a1c25');box(418,7,85,71,'dfb67a');box(419,8,83,69,'1d1729')
  label(460,19,'SLICE  1.50','ffeab7');label(460,38,'PIE   12.00','ffeab7');label(460,57,'SODA   1.00','ffeab7')
  await paste(sprites.arcade,555,12);await paste(sprites.cold,509,5)
  cast(510,96,90,.37,16);cast(128,148,384,.31,14);cast(46,168,34,.3,9)
  for(let x of [128,512]){cast(x-40,272,80,.37,14);for(let a of [x-51,x+56])cast(a-9,274,20,.36,9)}
 }
 if(k==='juniper_valley'||k==='deli'){
  if(k==='juniper_valley')plaque(121,5,'JUNIPER VALLEY',1,'163c30')
  else{
   // The west deli sells by the pound. Leave the handwritten wall to Juniper.
   box(32,8,384,78,'443126')
   for(let x=33;x<416;x+=6)box(x,9,2,76,'573a2b')
   await paste(await crop(root+'bakery/back.png',424,61,160,69,162,68),252,15)
   await paste(await crop(wall,0,174,651,170,180,43),34,45)
   plaque(128,13,'DELI',2,'3b2534')
   for(let j=0;j<3;j++){box(213+j*10,51,9,26,'dac497');box(214+j*10,54,7,18,'f2dfb6');box(215+j*10,57,5,7,'803434')}
  }
  cast(32,180,192,.34,14);cast(256,k==='deli'?166:120,160,.39,16,-1)
 }
 if(k==='barber_shop'){
  for(let x of [96,192,288]){
   for(let j=-10;j<=10;j++)for(let i=-32;i<=32;i++)if((i/32)**2+(j/10)**2<1)shade(x+i,157+j,.72)
   cast(x-17,160,34,.32,10)
  }
  for(let i=0;i<26;i++)box(76+(i*17)%48,166+(i*23)%11,1+i%3,1,'604239')
 }
 if(k==='electronics_shop'){
  for(let x of [40,118,196,274])await paste(sprites.hifi,x,44)
  plaque(268,14,'REPAIRS',1,'492330')
  for(let x of [65,144,216]){box(x,81,14,8,'fff2bc');box(x+3,85,9,1,'4a191e');box(x+4,83,7,1,'7a3a2b')}
  cast(32,180,192,.35,15);cast(240,120,106,.35,12,-1)
 }
 if(k==='bodega'){
  cast(32,212,160,.3,14);cast(224,120,256,.28,9,-1)
  for(let x of [264,352,440])cast(x-30,222,60,.34,13,-.5)
  for(let x of [39,175,311]){box(x,101,112,2,'f5edd7');box(x,104,109,1,'d3cab7')}
 }
 if(k==='sergio_room'){
  // Preserve window, tape, drawer and closet patch. Rebuild the east alcove.
  let source=Buffer.from(b)
  for(let y=128;y<306;y++)for(let x=504;x<W;x++){
   let a=450+(x-504)%51
   if(y<191)a=465+(x-504)%37
   b.writeUInt32BE(source.readUInt32BE(pos(a,y)),pos(x,y))
  }
  // The painting darkens towards the east corner. Carry each column's own
  // tone, read from the clean wall above, down into the rebuilt wall.
  const tone=(x,j)=>{
   let t=0,n=0
   for(let i=Math.max(0,x-4);i<=Math.min(W-1,x+4);i++)for(let y=64;y<96;y++,n++)t+=source[pos(i,y)+j]
   return t/n
  }
  for(let x=504;x<W;x++){
   const from=465+(x-504)%37
   for(let j=0;j<3;j++){
    const delta=Math.round(tone(x,j)-tone(from,j))
    for(let y=128;y<188;y++){const p=pos(x,y)+j;b[p]=clamp(b[p]+delta)}
   }
  }
  cast(541,251,56,.48,17,1.8);cast(488,205,34,.44,14,1)
  await paste(sprites.night,488,155)
  // 39 by 75 inches. Fixed 52 by 50 footprint, 25 px mattress edge.
  // Posts and rails project forward without widening toward the viewer.
  const edge='261e26'
  box(538,159,56,45,edge);box(540,161,52,36,'683321');box(541,162,50,3,'b46937')
  for(let x of [538,590]){box(x,156,4,48,edge);box(x+1,157,2,45,'a25932');box(x+1,157,2,2,'efae65')}
  box(539,175,54,68,edge);box(540,176,52,50,'c49a76')
  for(let y=0;y<12;y++) {
   let inset=y===0||y===11?3:0
   box(546+inset,177+y,40-inset*2,1,['967364','efcd99','ffe1b4','efd3b3','ebc9a6','efd3b3','e4bc97','e5bc99','dcae8a','c59375','ac7357','866056'][y])
  }
  for(let j=0;j<46;j++)for(let i=0;i<52;i++){
   let r=(i+Math.round(Math.sin(j*.23)*1.5)+60)%12
   let c=['203d42','304951','355659','3f6261','4b706b','577879','7a9490']
   let v=(j<37?3:1)+(r<3?-1:r>9?1:0)
   if(j<4)v=5
   if(j===4||j===37)v=0
   if(j<37&&((i+j)%12===0||(52-i+j)%12===0))v++
   box(540+i,189+j,1,1,c[v])
  }
  box(541,236,50,5,'62341e');box(541,237,50,1,'9a542b')
  for(let x of [539,588]){box(x,235,5,16,edge);box(x+1,238,2,12,'784328')}
  // Desk side leaves are removed. Keep the story tape on the working surface.
  for(let y=155;y<206;y++)for(let x=279;x<=450;x++){
   let from=x<315||x>416?462+x%25:x<365?x-35:x+30
   if(x>=325&&x<369)from=x
   if(y<168&&x>=315&&x<=416)from=x
   if(x>=315&&x<325)from=x-32
   b.writeUInt32BE(source.readUInt32BE(pos(from,y)),pos(x,y))
  }
  // Keep the desk lamp base below its existing arm.
  for(let y=155;y<=167;y++)for(let x=412;x<446;x++)b.writeUInt32BE(source.readUInt32BE(pos(x,y)),pos(x,y))
  box(439,168,4,37,'351d1b');box(440,169,1,34,'a55a30')
  for(let y=155;y<192;y++)for(let x=262;x<281;x++)b.writeUInt32BE(source.readUInt32BE(pos(461+x%24,y)),pos(x,y))
  cast(165,204,72,.28,11,-.7);cast(315,205,128,.23,8,-.5)
  // A few worn paperbacks between dresser and desk.
  for(let i=0;i<4;i++){let x=244+i*3;box(x,176-i%2*2,3,15+i%2*2,['88422d','2f3745','c8ac71','3a4238'][i]);box(x,179,2,1,'e3c298')}
  box(239,191,23,3,'402a23');box(239,190,23,1,'cc894e')
 }
 // Households leave different things out between visits.
 function paper(x,y,stamp){
  box(x+2,y+2,16,8,'483233');box(x,y,16,8,'eed19a')
  box(x+11,y+1,4,3,stamp);box(x+2,y+4,7,1,'99694d');box(x+2,y+6,5,1,'99694d')
 }
 function frame(x,y,team){
  box(x,y,30,23,'281b22');box(x+1,y+1,28,21,'a7663a');box(x+2,y+2,26,19,'e2bc82')
  box(x+4,y+4,22,15,'656271');box(x+4,y+13,22,6,'494c37')
  for(let i=0;i<4;i++){let h=i%2*2;box(x+5+i*5,y+7+h,4,4,'39212a');box(x+6+i*5,y+8+h,3,3,'d8a175');box(x+5+i*5,y+11+h,4,5,team)}
 }
 if(k==='sergio_room'){
  // School snapshot and a few folded tickets tucked under the frame.
  frame(473,97,'3a5369');paper(470,115,'974335')
  // Scuffed runner on the open floor beside the bed.
  for(let j=0;j<54;j++)for(let i=0;i<69;i++){
   const rim=Math.min(i,68-i,j,53-j)
   let c=['432930','936443','c99863','65382e','b38256','482a2a'][rim]
   if(!c)c=((i+j)%14===0||(i-j)%14===0)?'925138':'763c2c'
   box(459+i,220+j,1,1,c)
  }
  for(let i=0;i<69;i+=3){box(459+i,218,1,2,'c5a179');box(459+i,274,1,2,'c5a179')}
 }
 if(k==='alex_room'){frame(153,63,'912f32');paper(110,134,'613832');cast(24,202,152,.37,18);cast(411,202,70,.35,16);cast(518,296,100,.4,14);cast(29,222,32,.41,11)}
 if(k==='morales_house'){paper(186,111,'354966');cast(162,177,55,.28,12,-.6);cast(507,289,84,.29,12);for(let x of [157,277,491,605])cast(x-11,x<300?316:287,22,.31,11,-.7)}
 if(k==='malba_house'){paper(237,122,'476442');cast(155,180,320,.23,11);cast(0,349,92,.3,9)}
 if(k==='bakery'){cast(314,262,326,.31,16);cast(0,292,44,.38,10);cast(325,186,315,.24,9)}
 if(k==='lou_landing'){paper(338,189,'98503b');cast(469,187,63,.32,14,-1);cast(554,204,40,.4,17);cast(424,318,54,.33,13,-1)}
 if(k==='apartment'){frame(166,42,'3a5369');paper(161,64,'974335');cast(306,224,92,.31,14,-1);cast(287,120,193,.3,8);cast(200,224,16,.32,11,-1)}
 // Quantized ambient falloff and directional light. Kept off surrounds and thresholds.
 for(let y=0;y<H;y++)for(let x=0;x<W;x++){
  if(shop&&(x<32||x>=W-32||y>H-34))continue
  let p=pos(x,y),dy=y-floor,dx=x-light+(y-floor)*.24
  let key=Math.exp(-((dx/radius)**2)-((dy-49)/172)**2)
  let v=.23*(2*x/W-1)**4+.15*(y/H)**4+.12*Math.exp(-Math.abs(dy)/17)
  if(shop){
   let grit=((x*269+y*139+x*y*37)%41-20)*.35
   if(dy>0)for(let j=0;j<3;j++)b[p+j]=clamp(b[p+j]+grit)
   v+=.14
   if(dy>0&&['pizzeria','clothing_shop','barber_shop','deli'].includes(k)){
    let u=x-.63*y
    if(u>0&&u<238&&(u+800)%61>6&&y>123&&y<H-48)key+=.68
   }
  }
  shade(x,y,Math.round(v*28)/28)
  let tint=warm<0?[-18,7,26]:[32,17,3]
  for(let j=0;j<3;j++)b[p+j]=clamp(b[p+j]+Math.floor(key*10)/10*tint[j])
 }
 await s(b,raw(W,H)).png().toFile(out+k+'.png')
}
async function run(){await objects();for(let room of Object.keys(schemes))await paint(room)}
run().catch(e=>{console.error(e);process.exitCode=1})
