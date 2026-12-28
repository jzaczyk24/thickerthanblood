// Static placement study. Reuse the PT06 frames and poses, replacing the old matte and art.
const s=require('sharp'),dir=__dirname+'/../../pt07/proofs/',out=__dirname+'/../gallery/'
const layer=(input,left,top)=>({input,left,top})
const rect=(width,height,background)=>({create:{width,height,channels:4,background}})
const raw=(height)=>({raw:{width:640,height,channels:4}})
async function run(){
 let car='assets/pt08/convoy.png'
 let b=await s('assets/combat/backgrounds/whitestone_150th.png').ensureAlpha().raw().toBuffer()
 for(let i=0;i<b.length;i+=4)for(let j=0;j<3;j++)b[i+j]=Math.round(b[i+j]*.78+(j===2?4:0))
 let im=await s(b,raw(260)).composite([layer(car,0,150),layer(await s(car).flop().png().toBuffer(),500,150)]).raw().toBuffer()
 let m=await s(dir+'before/convoy.png').ensureAlpha().raw().toBuffer()
 for(let i=150*2560;i<220*2560;i+=4)if(m.readUInt32BE(i)===0x141419ff)im.copy(m,i,i,i+4)
 // Approximation of the result line at the sampled hit values.
 for(let j=50;j<84;j++)for(let i=0;i<640;i++){let p=4*(j*640+i);im.copy(m,p,p,p+4)}
 const text=Buffer.from('<svg width="640" height="90" xmlns="http://www.w3.org/2000/svg"><rect x="6" y="51" width="628" height="16" fill="#0d1029"/><rect x="6" y="51" width="3" height="16" fill="#ffca6b"/><g font-family="Helvetica" font-size="10"><text fill="#ffdb85" x="12" y="27">TURN ORDER</text><text fill="white" x="13" y="63">Alex  /  Everybody Eats    |    46 total damage    |    +127 party HP    |    4 boosted</text></g></svg>')
 await s(m,raw(360)).composite([layer(text,0,0)]).png().toFile(out+'convoy.png')
 const before=dir+'preview/drive.png',ground=await s(before).extract({left:351,top:86,width:192,height:32}).png().toBuffer()
 let layers=[]
 for(let j=0;j<3;j++)layers.push(layer(ground,351,118+j*32))
 layers.push(layer(await s(before).extract({left:400,top:207,width:39,height:18}).png().toBuffer(),400,207))
 layers.push(layer(rect(88,8,'#402d3299'),404,197),layer('assets/pt08/drive.png',397,71))
 await s(before).composite(layers).png().toFile(out+'drive.png')
}
run().catch(e=>{console.error(e);process.exitCode=1})
