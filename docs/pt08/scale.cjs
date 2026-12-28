// Run from repository root with Node 24 and sharp 0.35.6 available outside the project.
const sharp=require('sharp'), assert=require('node:assert/strict')
const W=640,H=360, out=__dirname+'/', z=i=>Math.round(i*14/12), w=i=>Math.round(i*16/12), d=i=>Math.round(i*8/12)
const cast=['sergio_1990','alex_1990','sergio','alex','ettore_2002','clothing_clerk']
const inches=[66,68,70,72,69,66,66,74,63,73]
const heights=inches.map(z)
assert.deepEqual(heights,[77,79,82,84,81,77,77,86,74,85])
const sprites=[]
async function load(){
 for(const [i,id] of cast.entries()){
 const path=id.includes('_19')||id.includes('_20')?'environment/prologue/before_eleven/cast':('characters/'+(i===5?'townsfolk':id))
 const cell=await sharp('assets/'+path+'/'+id+'_sheet.png').extract({left:0,top:128,width:48,height:64}).png().toBuffer()
 const trimmed=await sharp(cell).trim({threshold:0}).png().toBuffer()
 const {data,info}=await sharp(trimmed).resize({height:heights[i],kernel:'nearest'}).ensureAlpha().raw().toBuffer({resolveWithObject:true})
 assert.equal(info.height,heights[i])
 sprites.push({data,...info})
 }
}
let buf,notes
const ink='211925',gold='ffd184',cream='fff1d1',blue='81d7d2'
function box(x,y,a,b,c){
 const col=parseInt(c+'ff',16)
 for(let j=y;j<y+b;j++)for(let i=x;i<x+a;i++){
 assert(i>=0&&i<W&&j>=0&&j<H)
 buf.writeUInt32BE(col,4*(j*W+i))
 }
}
function panel(x,y,a,b,c){box(x,y,a,b,ink);box(x+1,y+1,a-2,b-2,c)}
function person(i,x,y){
 const s=sprites[i]
 for(let a=-19;a<=19;a++){let k=Math.round(3*Math.sqrt(1-a*a/361));box(x+a,y-k,1,k*2,'462e31')}
 for(let j=0;j<s.height;j++)for(let a=0;a<s.width;a++){
 const p=4*(j*s.width+a)
 if(s.data[p+3]>127)buf.writeUInt32BE((s.data.readUInt32BE(p)>>>8)*256+255,4*((y-s.height+j)*W+x+a-(s.width>>1)))
 }
}
const font='ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 /.-'.split('')
const glyphs='0e11111f111111 1e11111e11111e 0f10101010100f 1e11111111111e 1f10101e10101f 1f10101e101010 0f10101711110f 1111111f111111 0e04040404040e 0702020212120c 11121418141211 1010101010101f 111b1515111111 11191513111111 0e11111111110e 1e11111e101010 0e11111115120d 1e11111e141211 0f10100e01011e 1f040404040404 1111111111110e 11111111110a04 11111111151b11 11110a040a1111 11110a04040404 1f01020408101f 0e11131519110e 040c040404040e 0e11010204081f 1e01010e01011e 02060a121f0202 1f10101e01011e 0e10101e11110e 1f010204080808 0e11110e11110e 0e11110f01010e 00000000000000 01010204081010 00000000000c0c 0000001f000000'.split(' ')
function label(x,y,str,c=cream,s=1){
 x-=Math.floor((str.length*6-1)*s/2)
 for(const ch of str){
 const f=glyphs[font.indexOf(ch)]
 for(let j=0;j<7;j++)for(let i=0;i<5;i++)if(parseInt(f.slice(j*2,j*2+2),16)&(16>>i))box(x+i*s,y+j*s,s,s,c)
 x+=6*s
 }
}
function measure(x,y,h,str,c=gold){
 if(!notes)return
 box(x,y-h,1,h,c)
 for(let j of [y-h,y])box(x-3,j,7,1,c)
 let l=str.length*6+6
 box(x-(l>>1),y-(h>>1)-5,l,11,ink);label(x,y-(h>>1)-3,str,c)
}
function init(){buf=Buffer.alloc(W*H*4);box(0,0,W,H,'191827')}
async function save(name){await sharp(buf,{raw:{width:W,height:H,channels:4}}).png().toFile(out+name+'.png')}
function room(y){
 box(0,y-114,W,114,'837357')
 for(let i=0;i<640;i+=8)box(i,y-114,1,110,'887859')
 box(0,y-114,W,5,'574638');box(0,y-11,W,11,'40272a');box(0,y-10,W,2,'ba7646')
 for(let j=0;j<64;j+=8){
 box(0,y+j,W,8,'643730');box(0,y+j+1,W,7,['925336','98593f','8b4b35'][j/8%3])
 box(0,y+j+1,W,1,'b26d45')
 for(let i=j*13%93;i<640;i+=93)box(i,y+j,1,8,'60352c')
 for(let i=0;i<630;i+=13)box(i,y+j+3+(i*7+j)%4,9,1,'a15d40')
 }
}
function wood(x,y,a,h,depth){
 box(x+3,y-4,a+4,6,'512d2c')
 panel(x,y-h,a,h,'61322a')
 for(let i=3;i<a-3;i+=6)box(x+i,y-h+3,3,h-6,'91492e')
 panel(x,y-h-depth,a,depth+2,'b57041')
 box(x+1,y-h,a-2,1,'ffd087')
}
function drawers(x,y,a,n){
 for(let i=0;i<n;i++){
 let t=y-5-i*12
 panel(x,t-11,a,12,'a8572f');box(x+2,t-10,a-4,1,'db8850')
 box(x+(a>>1)-4,t-6,8,2,ink);box(x+(a>>1)-3,t-6,6,1,gold)
 }
}
async function rooms(annotated){
 init();notes=annotated
 room(116);room(294)
 panel(27,16,56,100,'aa643c');box(31,23,w(36),z(80),'44292a')
 for(let i of [34,56])for(let j of [27,69])panel(i,j,20,38,'6d4031')
 box(72,71,4,4,gold)
 person(0,113,132);person(2,169,132)
 wood(222,130,w(42),z(42),d(21));drawers(225,130,50,4)
 wood(332,134,w(60),z(30),d(27));box(338,101,43,33,'4b2c2a');drawers(383,134,26,2)
 wood(438,144,w(18),z(18),d(18));box(442,126,16,18,'773e2d')
 panel(438,99,24,16,'a95933');box(439,100,22,2,'e99c59')
 for(let i of [438,458])box(i,112,4,12,'3b2526')
 person(1,507,140)
 let x=557,y=166,a=w(39),b=d(75),h=z(22)
 panel(x-2,65,a+4,51,'79402c');box(x,67,a,2,'d28a4d')
 wood(x,y,a,h,b)
 panel(x,y-h-b,a,b+1,'366069');panel(x+5,92,a-10,12,'ecd4a4')
 box(x+1,104,a-2,5,'75a49a');box(x+1,141,a-2,16,'1e3642')
 for(let i=x+4;i<x+a-2;i+=7){box(i,110,2,29,'477478');box(i,141,2,16,'2c4951')}
 // Front face sits on floor at 314.
 panel(28,314-z(68)-d(30),44,z(68)+d(30),'ede3bf')
 box(29,216,42,19,'b6a98f');box(29,260,42,2,ink);box(30,310,40,3,'655d56')
 for(let j of [244,265])box(32,j,3,13,'493a39')
 wood(118,310,w(90),z(36),d(24));drawers(120,310,35,3)
 for(let i of [157,196]){panel(i,272,39,35,'9c5735');box(i+3,276,3,3,gold)}
 box(119,253,118,15,'c4aa85');panel(166,255,43,11,'706155')
 person(3,269,319)
 box(319,180,6,178,ink);box(325,267,315,11,"40272a");box(325,268,315,2,"ba7646");for(let j=278;j<294;j+=8){box(325,j,315,8,"935336");box(325,j,315,1,"b26d45")}
 panel(391,182,222,23,'502033');label(502,187,'FULL COURT PRESS',cream,2)
 person(5,371,324);person(5,503,285)
 wood(426,320,w(120),z(40),d(24));box(427,258,158,15,'c68855')
 panel(547,238,30,28,'a09278');panel(550,241,24,9,'1c3333');box(553,244,13,2,blue)
 person(2,618,335)
 if(notes){
 for(let [x,y,h] of [[15,116,93],[143,132,77],[197,132,82],[301,130,49],[319,134,35],[424,144,21],[627,166,26],[15,314,79],[96,310,42],[299,319,84],[397,324,77],[415,320,47]])measure(x,y,h,String(h))
 measure(543,140,50,'50',blue)
 for(let [x,t] of [[54,'DOOR'],[109,'SERGIO 90'],[173,'SERGIO 02'],[250,'DRESSER'],[370,'DESK'],[450,'SEAT'],[506,'ALEX 90'],[585,'TWIN']])label(x,169,t)
 for(let [x,t] of [[50,'FRIDGE'],[178,'KITCHEN'],[269,'ALEX 02'],[366,'CLERK'],[504,'SAME CLERK / 47 PX LEDGE']])label(x,346,t)
 }
 await save(notes?'dimensions':'room')
}
async function lineup(){
 init();label(320,17,'WHITESTONE   /   HEIGHT STUDY',gold,2)
 label(320,43,'14 PX PER FOOT    /    SHOE LINE TO TOP OF SPRITE')
 for(let j=0;j<=7;j++){
 const y=179-14*j;box(42,y,573,1,j===0?'d3a678':'413949');label(23,y-3,j+' FT',gold)
 }
 for(let [i,x] of [103,214,325,436,547].entries()){
 person(i,x,179);label(x,194,['SERGIO 90','ALEX 90','SERGIO 02','ALEX 02','ETTORE 02'][i])
 label(x,209,Math.floor(inches[i]/12)+' FT '+inches[i]%12+' IN / '+heights[i]+' PX',blue)
 }
 box(24,233,592,1,'5a4150');label(320,248,'2002 TARGETS    /    BLUE MARKS SERGIO AND ALEX',gold)
 for(let [i,k] of [8,6,2,3,9,7].entries()){
 const x=70+100*i
 label(x,273,['GIULIA','TINA','SERGIO','ALEX','VIKTOR','DARIUS'][i],i===2||i===3?blue:cream)
 box(x-43,292,86,4,'403643');box(x-43,292,heights[k],4,i===2||i===3?blue:gold)
 label(x,309,Math.floor(inches[k]/12)+' FT '+inches[k]%12+' IN');label(x,326,heights[k]+' PX',gold)
 }
 await save('lineup')
}
load().then(async()=>{await rooms(false);await rooms(true);await lineup();await clerk()}).catch(e=>{console.error(e);process.exitCode=1})

async function clerk(){
 init()
 label(320,19,'FULL COURT PRESS',gold,2)
 label(320,48,'SAME 77 PX CLERK    /    SAME 47 PX LEDGE')
 notes=true
 for(let i=0;i<2;i++){
 const x=160+i*320,y=226-i*19
 box(x-145,78,290,130,'837357');box(x-145,198,290,10,'482b29')
 for(let j=0;j<13;j++)box(x-145,208+6*j,290,6,j%2?'8c4f36':'945536')
 label(x,95,i?'WORKING AISLE':'FLUSH TO COUNTER',cream)
 person(5,x,y)
 wood(x-80,242,w(120),47,16)
 box(x-79,180,158,15,'c68855')
 panel(x+41,160,30,28,'a09278');panel(x+44,163,24,9,'1c3333')
 for(let j=y-44;j<y;j+=4)box(x,j,1,2,blue)
 box(x-9,y,19,1,blue)
 measure(x-99,y,77,'77');measure(x+99,242,47,'47')
 label(x,264,i?'FEET 19 PX BEHIND REAR EDGE':'FEET AT REAR EDGE',cream)
 label(x,307,i?'49 PX VISIBLE':'30 PX VISIBLE',gold,2)
 }
 label(320,340,'CYAN MARKS THE HIDDEN FOOT POSITION',blue)
 await save('clerk')
}
