const fs=require('fs'),{Resvg}=require('@resvg/resvg-js'),run=require('child_process').execFileSync
let src=fs.readFileSync('D.svg','utf8'),dir='Blood.iconset'
fs.mkdirSync(dir,{recursive:true})
for(let n of [16,32,128,256,512])for(let r of [1,2]){
let w=n*r,s=n<=32?src.replace(/<g id="gantry"[\s\S]*?<\/g>/,'').replace('V774','V758').replace('222 250','222 266').replaceAll('268','287').replaceAll('756','737'):src
let b=new Resvg(s,{fitTo:{mode:'width',value:w}}).render().asPng()
fs.writeFileSync(dir+'/icon_'+n+'x'+n+(r==2?'@2x':'')+'.png',b)
if(w===1024)fs.writeFileSync('Blood.png',b)}
function chunk(key,b){const h=Buffer.alloc(8);h.write(key);h.writeUInt32BE(b.length+8,4);return Buffer.concat([h,b])}
let tags=['icp4','ic11','icp5','ic12','ic07','ic13','ic08','ic14','ic09','ic10'],parts=[]
for(let n of [16,32,128,256,512])for(let r of [1,2])parts.push(chunk(tags.shift(),fs.readFileSync(dir+'/icon_'+n+'x'+n+(r==2?'@2x':'')+'.png')))
fs.writeFileSync('Blood.icns',chunk('icns',Buffer.concat(parts)))
