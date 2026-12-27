const s=require('sharp'),fs=require('fs'),dir=__dirname+'/',base=__dirname+'/../../../assets/',pt=base+'environment/pt06/',native=__dirname+'/../art/native/'
fs.mkdirSync(dir+'preview',{recursive:true})
async function run(id){
let a=dir+'before/'+id+'.png',out=dir+'preview/'+id+'.png',layers=[],bg=pt+id+'/back.png'
const put=(input,left,top)=>layers.push({input,left,top})
const art=(n,x,y)=>put(native+n+'.png',x,y)
const crop=async(f,x,y,width,height,w=width,h=height)=>s(f).extract({left:x,top:y,width,height}).resize(w,h,{fit:'fill',kernel:'nearest'}).png().toBuffer()
const patch=async(f,x,y,w,h,X=x,Y=y)=>put(await crop(f,x,y,w,h),X,Y)
const actor=async(f,x,y,r=0)=>put(await crop(base+'characters/townsfolk/'+f+'_sheet.png',0,r,48,64,60,80),x-30,y-80)
if(id=='clothing_shop'){art('counter',96,88);art('queens',368,110)}
if(id=='deli'){await patch(bg,224,58,160,64,352,78);art('case',352,91)}
if(id=='bodega'){await patch(bg,224,26,256,230,288,2);art('cooler',288,2);for(let x of [298,386,474])art('chips',x,146)}
if(id=='barber_shop'){await patch(bg,48,20,288,154,176,40);art('stations',176,41);for(let j=1;j<=3;j++)put(pt+'barber_shop/prop_'+j+'.png',107+j*96,129);await actor('barber',272,200,128)}
if(id=='morales_apartment_2002'){await patch(pt+'apartment/back.png',74,192,48,66,138,168);await actor('neighbor_a',160,232)}
if(id=='sergio_room')await patch(bg,346,121,16,15)
if(id=='lou_landing'){
await patch(bg,425,224,50,95);put(await crop(native+'cart.png',48,80,48,80,60,100),420,218)
let m=await s(a).ensureAlpha().raw().toBuffer(),b=await s(bg).ensureAlpha().raw().toBuffer()
for(let i=0;i<m.length;i+=4){let x=(i/4)%640,y=Math.floor(i/2560);if(x<429||x>471||y<263||y>=319||m.readUInt32BE(i)==b.readUInt32BE(i)||m[i]>192&&m[i+1]>164||y>305&&(x<434||x>465)||y<287&&x>465||y>285&&y<305&&(x<433||x>466))m[i+3]=0}
put(await s(m,{raw:{width:640,height:360,channels:4}}).png().toBuffer(),0,0)
}
if(id=='crossing'){let f=base+'environment/whitestone/street.png';for(let x=31;x<35;x++)await patch(f,((x*5+121)%7%2)*32,32,32,32,x*32-560,100);await patch(f,160,32,32,32,560,132)}
if(id=='drive'){
await patch(a,144,24,32,32,112,24)
for(let y of [86,118,150,182])for(let x=352;x<=544;x+=32)await patch(base+'environment/whitestone/street.png',32*((x/32+y)%3),0,x==544?16:32,32,x,y)
await patch(base+'environment/whitestone/street.png',28,0,4,32,348,118);await patch(base+'environment/whitestone/street.png',28,0,4,32,348,150)
art('drive',351,119); await patch(a,401,209,30,13)
}
if(id=='convoy'){
let b=await s(base+'combat/backgrounds/whitestone_150th.png').ensureAlpha().raw().toBuffer()
for(let i=0;i<b.length;i+=4){for(let c=0;c<3;c++)b[i+c]=Math.round(b[i+c]*.78+[0,0,4][c])}
let f=await s(b,{raw:{width:640,height:260,channels:4}}).png().toBuffer()
let im=await s(f).composite([{input:native+'convoy.png',left:0,top:150},{input:await s(native+'convoy.png').flop().png().toBuffer(),left:500,top:150}]).raw().toBuffer()
let m=await s(a).ensureAlpha().raw().toBuffer()
for(let i=0;i<m.length;i+=4){if(m.readUInt32BE(i)==0x141419ff&&i>=150*2560&&i<220*2560)im.copy(m,i,i,i+4)}
a=await s(m,{raw:{width:640,height:360,channels:4}}).png().toBuffer()
}
await s(a).composite(layers).png().toFile(out)}
;(async()=>{for(let f of fs.readdirSync(dir+'before'))await run(f.slice(0,-4))})()
