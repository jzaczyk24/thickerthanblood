const sharp=require('sharp'),fs=require('fs'),p=require('path')
sharp.concurrency(1);sharp.cache(false)
const root=process.argv[2],base=root+'/assets/environment/',out='native/'
fs.mkdirSync(out,{recursive:true})
const blank=(width,height)=>sharp({create:{width,height,channels:4,background:'#00000000'}})
const rect=(left,top,width,height,background)=>({left,top,input:{create:{width,height,channels:4,background}}})
const tile=(input,left,top)=>({input,left,top})
const read=async f=>sharp(require('child_process').execFileSync('git',['-C',root,'show','HEAD:assets/'+f]))
const src=async (x,y,w,h,W,H)=>{
let data=await sharp('atlas.png').extract({left:x,top:y,width:w,height:h}).ensureAlpha().raw().toBuffer()
for(let i=0;i<data.length;i+=4)if(data[i]>120&&data[i+2]>120&&data[i+1]<80)data.fill(0,i,i+4)
let b=await sharp(data,{raw:{width:w,height:h,channels:4}}).resize(W,H,{fit:'fill',kernel:'lanczos3'}).raw().toBuffer()
for(let i=0;i<b.length;i+=4){if(b[i+3]<135)b.fill(0,i,i+4);else{b[i+3]=255;for(let j=i;j<i+3;j++)b[j]=Math.min(248,Math.round(b[j]/8)*8)}}
return sharp(b,{raw:{width:W,height:H,channels:4}}).png().toBuffer()}
async function save(name,img){console.log(name);await img.png().toFile(out+name+'.png')}
async function main(){
let station=await src(685,48,511,541,78,83)
await save('stations',blank(288,83).composite([9,105,201].map(x=>tile(station,x,0))))
let car=await src(16,192,594,259,192,84)
await save('drive',blank(192,90).composite([rect(12,80,168,6,'#371f2c88'),tile(car,0,2)]))
let convoy=await src(16,192,594,259,140,61)
await save('convoy',blank(140,70).composite([rect(8,63,124,4,'#18112999'),tile(await sharp(convoy).modulate({brightness:.73,saturation:.45}).png().toBuffer(),0,5)]))
let rack=await src(648,734,585,431,60,44)
let cooler=await read('environment/pt06/bodega/prop_1.png')
await save('cooler',blank(256,94).composite([rect(2,86,252,8,'#332934'),rect(5,89,246,1,'#78646a'),tile(await cooler.png().toBuffer(),0,0)]))
await save('chips',blank(60,52).composite([rect(1,0,58,10,'#463841'),rect(2,1,56,8,'#a5948b'),rect(3,2,54,1,'#edcf9c'),tile(rack,0,8)]))
let deli=await read('environment/pt06/deli/prop_1.png'),a=[rect(6,47,148,48,'#321e2a'),rect(8,52,144,38,'#87442f'),rect(8,90,144,2,'#563337')]
for(let i=11;i<150;i+=14)a.push(rect(i,60,2,29,'#542a25'),rect(i+2,60,1,29,'#c98861'))
a.push(rect(96,68,46,16,'#402931'))
for(let j=70;j<84;j+=3)a.push(rect(98,j,42,1,'#aa8471'))
await save('case',blank(160,95).composite([...a,tile(await deli.png().toBuffer(),0,0)]))
let clothes=await read('environment/whitestone/interiors/clothing_shop/prop_0.png')
let top=await clothes.clone().extract({left:0,top:0,width:160,height:56}).png().toBuffer()
let lower=await clothes.extract({left:0,top:56,width:160,height:28}).resize(160,44,{fit:'fill',kernel:'nearest'}).png().toBuffer()
await save('counter',blank(160,100).composite([tile(top,0,0),tile(lower,0,56)]))
let jerseys=await read('environment/whitestone/interiors/clothing_shop/prop_2.png'),q=[]
for(let x of [10,74]){
q.push(rect(x,21,10,11,'#f8ede2'),rect(x,22,1,8,'#dfd1d1'))
;['..####..','.######.','##....##','##....##','##....##','##..++##','.####++.', '..####++','.......+'].forEach((row,y)=>[...row].forEach((c,i)=>{if(c!='.')q.push(rect(x+1+i,22+y,1,1,c=='+'?'#cf5423':'#1c2046'))}))}
await save('queens',jerseys.composite(q))
let cart=await read('environment/prologue/before_eleven/props/cart_turns.png'),parts=[]
let fridge=await src(143,662,341,549,48,78)
for(let j=0;j<3;j++)for(let k=0;k<4;k++){
let x=k*48,y=j*80
if(j==1&&k%2){parts.push(tile(fridge,x,y+2));if(k==3)for(let i of [6,39])parts.push(rect(x+i,y+23,3,49,'#341c25'),rect(x+i+1,y+24,1,46,'#cf4025'),rect(x+i-1,y+20,5,10,'#211924'));continue}
let cell=await cart.clone().extract({left:x,top:y,width:48,height:80}).png().toBuffer()
parts.push(tile(cell,x,y))
for(let i of k%2?[11,34]:[k==0?7:38])parts.push(rect(x+i,y+27,3,40,'#341826'),rect(x+i+1,y+28,1,38,'#e45228'),rect(x+i-3,y+26,9,4,'#181725'),rect(x+i-2,y+27,7,1,'#ac9586'))
if(j==1){let X=x+(k==0?10:8);parts.push(rect(X,y+5,30,45,'#50322b'),rect(X+1,y+6,28,43,'#f0cea0'),rect(X+2,y+7,23,41,'#ffe7bd'),rect(X+2,y+7,23,1,'#fff6df'),rect(X,y+21,30,2,'#704331'),rect(X,y+43,30,4,'#812217'),rect(X,y+44,30,1,'#e04922'))}
}
await save('cart',blank(192,240).composite(parts))}
main()
