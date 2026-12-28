const fs=require('fs'),s=require('sharp'),assert=require('node:assert/strict')
const dir=__dirname+'/../gallery/', proof=process.argv[2], rooms=require('../../../tools/data/scale/landmarks.json').rooms
const layer=(input,left,top)=>({input,left,top})
const raw={raw:{width:640,height:360,channels:4}}
async function gallery(){
 const report=JSON.parse(fs.readFileSync(proof+'/after/landmarks_measured.json'))
 assert.deepEqual(report.actor_drift,[])
 assert.equal(Object.keys(report.rooms).length,15)
 let lines=['# Native room proofs','','Before at left, candidate at right. Headless Godot sprite composites. See [review notes](../REVIEW.md) for limits.','','| Playtest 07 | Candidate |','|---|---|']
 for(let [id,room] of Object.entries(rooms)){
  assert(report.rooms[id].landmarks.every(t=>t.verdict==='PASS'))
  let shot=id+'_'+room.spots[0].name+'.png'
  for(let v of ['before','after']){
   let img=s(proof+'/'+v+'/'+shot),m=await img.metadata()
   assert.equal(m.width,640);assert.equal(m.height,360)
   await img.png().toFile(dir+v+'/'+id+'.png')
  }
  lines.push('| !['+id+'](before/'+id+'.png) | !['+id+'](after/'+id+'.png) |')
 }
 fs.writeFileSync(dir+'README.md',lines.join('\n')+'\n')
 fs.writeFileSync(dir+'measurements.json',JSON.stringify(report,null,2)+'\n')
 // Native alignment proofs, kept separate from the gameplay layers.
 for(let id of ['sergio_room','clothing_shop','juniper_valley']){
  let b=await s(dir+'after/'+id+'.png').ensureAlpha().raw().toBuffer()
  const offset={sergio_room:[0,0],clothing_shop:[64,-24],juniper_valley:[96,20]}[id]
  const box=(x,y,w,h,c)=>{for(let j=y;j<y+h;j++)for(let i=x;i<x+w;i++)b.writeUInt32BE(c,4*(640*j+i))}
  for(let m of rooms[id].landmarks){
   const x=m.x+offset[0]+(m.id==='backrest'?-39:m.id==='seat'?29:m.id==='mattress'?35:0)
   const t=m.edge+offset[1],f=m.floor+offset[1]
   box(x-1,t,3,f-t+1,0x241622ff);box(x,t,1,f-t+1,0xffcf82ff)
   for(let y of [f,t])box(x-4,y,9,1,0xffcf82ff)
   const digits=String(f-t),top=Math.floor((f+t)/2)-2
   box(x-6,top-2,13,9,0x261a28ff)
   for(let [n,l] of [...digits].entries()){
    let v=[31599,11415,29671,29647,23497,31183,31215,29257,31727,31695][+l]
    for(let j=0;j<15;j++)if(v&(1<<(14-j)))box(x-4+n*5+j%3,top+Math.floor(j/3),1,1,0xffefc2ff)
   }
  }
  await s(b,raw).png().toFile(dir+id+'-scale.png')
 }
}
gallery().catch(e=>{console.error(e);process.exitCode=1})
