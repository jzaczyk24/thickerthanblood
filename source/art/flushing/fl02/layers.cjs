// Native RGBA Aseprite source export. Each staff cel has its own duration.
const sharp=require('sharp'),fs=require('fs'),z=require('zlib'),meta=require('./assets.json')
const dir='assets/environment/flushing/fl02/',C=Buffer.concat,Z=Buffer.alloc
function word(n){let b=Z(2);b.writeUInt16LE(n);return b}
function long(n){let b=Z(4);b.writeUInt32LE(n);return b}
function chunk(k,...args){let b=C(args);return C([long(b.length+6),word(k),b])}
async function source(name,keys,w,h,ms=[100]){
 let header=Z(128),frames=[]
 C([long(0),word(0xa5e0),word(ms.length),word(w),word(h),word(32),long(1),word(ms[0])]).copy(header)
 header[34]=header[35]=1
 for(let i=0;i<ms.length;i++){
 let chunks=[]
 if(!i)for(let key of keys){let label=Buffer.from(key.split('/')[1]);chunks.push(chunk(0x2004,word(3),Z(10),Buffer.from([255,0,0,0]),word(label.length),label))}
 for(let [j,key] of keys.entries()){
 let a=sharp(dir+key+'.png').ensureAlpha(),b=await a.metadata()
 let width=ms.length>1?w:b.width,height=b.height
 let pixels=await a.extract({left:i*w,top:0,width,height}).raw().toBuffer()
 let data=z.deflateSync(pixels);if(!z.inflateSync(data).equals(pixels))throw Error(key)
 chunks.push(chunk(0x2005,word(j),word(0),word(h-height),Buffer.from([255]),word(2),Z(7),word(width),word(height),data))
 }
 let data=C(chunks);frames.push(C([long(data.length+16),word(0xf1fa),word(chunks.length),word(ms[i]),Z(2),long(chunks.length),data]))
 }
 let file=C([header,...frames]);file.writeUInt32LE(file.length);fs.writeFileSync(__dirname+'/'+name+'.aseprite',file)
}
async function run(){
 for(let id of ['bags','music','phones','watches']){
 let k='arcade/'+id;await source(id,[k,k+'_props',k+'_front'],160,84);await source(id+'_staff',[k+'_staff'],48,64,meta[k+'_staff'].ms)
 }
 for(let [key,v] of Object.entries(meta))if(!key.startsWith('arcade/')||key.endsWith('wear'))await source(key.split('/')[1],[key],...v.size)
}
run()
