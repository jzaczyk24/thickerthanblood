// Run from repository root using Node and sharp 0.35.6
const sharp=require('sharp'),fs=require('fs'),src=__dirname+'/',base='assets/environment/flushing/',out=base+'fl02/',meta={},review=process.argv[2]+'/'
const canvas=(w,h,c=0)=>({w,h,b:Buffer.alloc(w*h*4).fill(Buffer.from([c>>16&255,c>>8&255,c&255,c?255:0]))})
async function read(f){let {data,info}=await sharp(f).ensureAlpha().raw().toBuffer({resolveWithObject:true});return {w:info.width,h:info.height,b:data}}
function save(a,f){return sharp(a.b,{raw:{width:a.w,height:a.h,channels:4}}).png().toFile(f+'.png')}
function cut(a,x,y,w,h,W=w,H=h,flip=false){
 let g=canvas(W,H)
 for(let i=0;i<W;i++)for(let j=0;j<H;j++){
 let u=x+Math.floor((flip?W-i-.5:i+.5)*w/W),v=y+Math.floor((j+.5)*h/H)
 if(u>=0&&u<a.w&&v>=0&&v<a.h)g.b.writeUInt32BE(a.b.readUInt32BE(4*(v*a.w+u)),4*(j*W+i))}
 return g}
function bounds(a,k=1){let l=a.w,r=-1,t=a.h,d=-1;for(let i=0;i<a.w*a.h;i++)if(a.b[i*4+3]>=k){let x=i%a.w,y=i/a.w|0;l=Math.min(l,x);t=Math.min(t,y);r=Math.max(x,r);d=Math.max(y,d)}return [l,t,r-l+1,d-t+1]}
function fit(a,w,h){let g=cut(a,...bounds(a,150),w,h);for(let i=0;i<g.b.length;i+=4)if(g.b[i+3]<128)g.b.writeUInt32BE(0,i);else g.b[i+3]=255;return g}
function put(a,g,x,y){for(let i=0;i<g.w;i++)for(let j=0;j<g.h;j++)if(x+i>=0&&x+i<a.w&&y+j>=0&&y+j<a.h){
 let p=4*(j*g.w+i),q=4*((j+y)*a.w+x+i),alpha=g.b[p+3]/255
 if(alpha===1||!a.b[q+3])a.b.writeUInt32BE(g.b.readUInt32BE(p),q)
 else if(alpha)for(let k=0;k<3;k++)a.b[q+k]=Math.round(g.b[p+k]*alpha+a.b[q+k]*(1-alpha))}return a}
function rect(a,x,y,w,h,c){return put(a,canvas(w,h,c),x,y)}
async function asset(key,g,pivot=[0,0],extra={}){meta[key]={size:[g.w,g.h],pivot,bounds:bounds(g),...extra};await save(g,out+key);return g}
const plate=(g,x,y)=>{
 rect(g,x,y,31,13,0x191627)
 ;['111101101111011','010110010010111','101101111001001'].forEach((s,j)=>{for(let i=0;i<15;i++)if(s[i]=='1')rect(g,x+3+j*9+i%3*2,y+2+Math.floor(i/3)*2,2,2,0xffcb66)})
}
async function main(){
let cars=await read(src+'traffic.png'),props=await read(src+'props.png'),roof=await read(src+'roof.png'),staff=await read(src+'staff.png')
let bros=await Promise.all(['sergio/idle_se','alex/idle_sw'].map(async key=>fit(await read('assets/characters/'+key+'_48x64.png'),39,79)))
let parked=await read(await sharp('assets/environment/whitestone/props/sedan.png').rotate(270).png().toBuffer())
let cal=canvas(640,180,0x68616a);put(cal,cut(parked,0,0,parked.w,parked.h,202,115),14,32);bros.forEach((g,i)=>put(cal,g,254+i*52,62))
let fleet=canvas(896,960,0x716971),vehicles={}
for(let [i,id] of ['sedan','taxi','minivan','delivery','q14'].entries()){
 let y=[0,187,361,547,733][i],h=[181,171,182,183,154][i]
 for(let dir of (i==4?'ew':'ewns')){
 let side='ew'.includes(dir),w=(side?[200,200,208,240,340]:[100,100,104,108])[i],H=(side?[96,96,113,126,116]:[184,184,192,224])[i]
 let a=canvas(w,H),left=i==4?(dir=='e'?145:982):side?240:dir=='n'?805:1150
 let sprite=fit(cut(cars,left,y,i==4?650:side?480:220,h),w-6,H-9)
 if(dir=='w'&&i!=4)sprite=cut(sprite,0,0,w-6,H-9,w-6,H-9,true)
 if(i===4)plate(sprite,dir=='e'?225:29,27)
 let pivot=[w/2,side?H-(i===4?7:19):H/2+4]
 for(let j=0;j<w;j++)for(let k=0;k<H;k++)if(((j-w/2)/(w/2-1))**2+((k-(side?H-15:H/2))/(side?14:H/2-1))**2<1)a.b.writeUInt32BE(0x21182766,4*(k*w+j))
 put(a,sprite,3,2)
 let axles=side?[[.24,.79],[.24,.79],[.22,.81],[.23,.84],[.21,.76]][i].map(q=>Math.round(w*(dir=='w'?1-q:q))).sort((a,b)=>a-b):[Math.round(H*.22),Math.round(H*.78)]
 let key=id+'_'+dir;vehicles[key]=a
 await asset('traffic/'+key,a,pivot,{axles,axis:side?'x':'y',body:bounds(a,200)})
 if(i===0&&dir=='e'){put(cal,a,397,49);await save(cal,review+'Calibration')}
 if(i===0){let b=cut(a,0,0,w,H);for(let n=0;n<b.b.length;n+=4){let [r,g,v]=b.b.subarray(n,n+3);if(r>77&&Math.abs(r-g)<26&&Math.abs(r-v)<38&&b.b[n+3]==255){b.b[n]=r*.78;b.b[n+1]=g*.42;b.b[n+2]=v*.49}}await asset('traffic/sedan_burgundy_'+dir,b,pivot,{axles,axis:side?'x':'y',body:bounds(b,200)})}
 put(fleet,a,i==4?(dir=='e'?65:465):[12,270,540,706]['ewns'.indexOf(dir)],i==4?814:[0,191,382,581][i]+(side?44:0))
 }}
await save(fleet,review+'Fleet')
let prop=(i,w,h)=>fit(cut(props,(i%3)*413,Math.floor(i/3)*413,413,413),w,h)
let stations=canvas(640,360,0x958875)
for(let [i,id] of ['music','bags','watches','phones'].entries()){
 let old=await read(base+(i==2?'jewelry':id)+'.png'),rear=cut(old,0,old.h-84,160,84),front=canvas(160,84),p=canvas(160,84),sheet=canvas(384,64)
 for(let x=0;x<160;x++)for(let y=0;y<84;y++)if(y>=[34,37,35,34][i]){let q=4*(160*y+x);front.b.writeUInt32BE(rear.b.readUInt32BE(q),q);rear.b.writeUInt32BE(0,q)}
 let ref=cut(old,0,old.h-84,160,84); let both=put(cut(rear,0,0,160,84),front,0,0);for(let q=0;q<ref.b.length;q+=4)if((ref.b[q+3]||both.b[q+3])&&ref.b.readUInt32BE(q)!=both.b.readUInt32BE(q))throw Error(id)
 put(p,prop(i+3,[25,22,34,28][i],[24,23,32,22][i]),[109,11,109,19][i],i===2?0:8)
 let row=[0,314,626,937][i],poses=[0,1,2,3].map(c=>fit(cut(staff,[42,325,625,920][c],row,282,[305,306,305,310][i]),[32,35,35,33][i],62))
 for(let [j,n] of [0,0,1,0,1,2,3,0].entries()){let g=poses[n],dy=[2,1,2,2,2,1,2,2][j];put(sheet,g,j*48+24-(g.w>>1),dy)}
 let ms=[[980,340,150,1210,220,740,370,410],[1340,390,190,820,340,830,440,330],[680,500,120,1630,470,1120,380,560],[1280,300,150,960,260,540,600,280]][i]
 for(let [k,g] of [['',rear],['_front',front],['_props',p],['_staff',sheet]])await asset('arcade/'+id+k,g,k=='_staff'?[24,64]:[80,84],k=='_staff'?{cell:[48,64],ms,idle:[0,3],work:[4,7]}:{})
 for(let j=0;j<2;j++){let x=i*160,y=61+j*164;put(stations,rear,x,y);put(stations,p,x,y);put(stations,cut(sheet,240,0,48,64,60,80),x+50,y-40);if(j)put(stations,front,x,y)}
}
await save(stations,review+'D-Front-Off-On')
let street={},piece=async(k,g)=>street[k]=await asset('street/'+k,g)
let tile=(i,w,h)=>cut(roof,2+i%2*627,2+Math.floor(i/2)*627,623,623,w,h)
let r=tile(0,256,204),s=tile(1,256,204)
await piece('roof_masonry',cut(r,0,0,256,160));await piece('roof_commercial',cut(s,0,0,256,160))
await piece('vent_cluster',cut(r,42,53,145,81));await piece('awning_back',cut(s,0,0,256,23));await piece('parapet_corner',cut(s,0,22,48,27))
await piece('wall_return',tile(2,288,304));await piece('arcade_return',tile(3,128,128))
let box=canvas(74,52);put(box,prop(0,31,50),0,0);put(box,prop(1,40,26),29,25);await piece('q14_curb',box)
let load=canvas(90,67);put(load,prop(7,36,67),50,0);put(load,prop(2,43,38),8,29);await piece('delivery_stack',load)
let wear=canvas(896,576)
for(let j=0;j<80;j++){
let x=190+(j*323%548),y=275+(j*747%62)
for(let k=0;k<3+j%7;k++)wear.b.writeUInt32BE(j%2?0x62463737:0xffe6b82b,4*(896*(y+(k>>2))+x+k))
}
for(let x of [160,544])for(let y of [224,416])for(let i=0;i<112;i++)for(let j=0;j<5;j++)wear.b.writeUInt32BE((x===160?0xffda9600:0xacefff00)+(5-j)*10,4*((y+j)*896+x+i+22-j))
put(wear,prop(8,94,23),385,510)
await asset('arcade/floor_wear',wear)
let mat=prop(8,95,26);await piece('arcade_threshold',mat);await asset('arcade/entry_mat',mat)
let stop=canvas(640,160);put(stop,r,0,0);put(stop,tile(1,384,238),256,0);await piece('stop_roof',stop)
await piece('roof_south',cut(s,0,0,256,160))
let n=canvas(288,544),s2=canvas(288,480)
put(n,tile(0,288,204),0,0);put(n,tile(2,288,296),0,154);put(n,tile(3,288,178),0,366)
put(s2,tile(1,288,207),0,0);put(s2,tile(2,288,300),0,180)
await piece('main_wall_north',n);await piece('main_wall_south',s2)
let apron=canvas(288,128,0x867975)
for(let x=0;x<288;x+=32)for(let y=0;y<128;y+=32){rect(apron,x,y,31,31,[0xbaa999,0xc2b3a1,0xb9a99a][(x/32+y/16)%3]);rect(apron,x,y,31,1,0xdeceba)}
put(apron,cut(street.arcade_return,0,0,128,128,96,128),0,0);put(apron,mat,97,4);await piece('main_exit_apron',apron)
await piece('roof_south_west',cut(r,0,0,256,160))
fs.writeFileSync(out+'traffic/traffic.json',JSON.stringify(Object.fromEntries(Object.entries(meta).filter(([k])=>k.startsWith('traffic/')).map(([k,v])=>[k.slice(8),v])),null,2)+'\n')
fs.writeFileSync(src+'assets.json',JSON.stringify(meta,null,2)+'\n')
let hud=cut(await read('docs/flushing/screenshots/03_q14_arrival.png'),16,668,224,36,112,18)
let panel=cut(await read('docs/flushing/screenshots/03_q14_arrival.png'),712,324,48,26,24,13)
let party=await Promise.all(['sergio','alex'].map(async id=>cut(await read('assets/characters/'+id+'/'+id+'_sheet.png'),0,128,48,64,60,80)))
let shop=await read(base+'overtime.png'),door=await read(base+'main_door.png'),sub=await read(base+'subway.png'),shelter=await read(base+'shelter.png'),pole=await read('assets/placeholder/props/bus_stop.png')
function stage(k,on=true,t=0){
let a=canvas(640,360,0x39383e),x=320,y=180
function walk(X,Y,w,h){rect(a,X,Y,w,h,0x9e9b94);for(let i=X;i<X+w;i+=32)for(let j=Y;j<Y+h;j+=32){rect(a,i,j,31,1,0xb6aca1);rect(a,i,j,1,31,0x827e7b)}}
function car(id,x,y){let [px,py]=meta['traffic/'+id].pivot;put(a,vehicles[id],x-px,y-py)}
if(k=='A'||k=='B'){
 let d=k=='B'?Math.round(t*640):0
 walk(0,164,640,64);rect(a,0,228,640,132,0x5e5a5e)
 for(let j=-1;j<=3;j++)rect(a,j*192+d%192,50,68,3,0xd6d0ae)
 for(let j=-4;j<=3;j++)if(j<0||j>=3)put(a,on?street.roof_south:canvas(254,160,0x55575f),80+j*256+d,228)
 put(a,on?stop:canvas(640,160,0x605b60),80+d,228)
 put(a,shelter,440+d,134);put(a,pole,404+d,136);put(a,panel,404+d,162)
 if(on){put(a,box,62+d,174);if(k=='B')put(a,load,d-285,159);if(t<1)car('q14_e',548+d+Math.round(t*610),108);if(t>.32&&k=='B')car('taxi_e',Math.round(t*510)-190,108)}
}else if(k=='C'){
 walk(0,132,640,64);put(a,shop,128,-78);put(a,sub,144,68)
 for(let i=0;i<10;i++)rect(a,100,202+i*16,24,8,0xded9be)
 if(on)car('taxi_w',327,252)
}else{
 let dy=Math.round(t*350)
 rect(a,0,0,336,360,0x59585e);walk(336,0,64,360);walk(624,0,32,360)
 if(on){put(a,n,48,-396+dy);put(a,apron,48,148+dy);put(a,s2,48,276+dy);car('minivan_s',456,165)}
 put(a,door,48,-62+dy);x=310;y=205
}
put(a,party[0],x-30,y-80);put(a,party[1],x+22,y-80);put(a,hud,8,334);return a
}
for(let k of ['A','C','E']){
 let before=stage(k,false),after=stage(k,true)
 await save(before,review+k+'-Before');await save(after,review+k+'-After')
 await save(put(put(canvas(640,720),before,0,0),after,0,360),review+k+'-Pair')
}
await save(stage('A',true,1),review+'A-Clear')
await save(stage('E',true,1),review+'E-North')
await save(stage('E',true,-1),review+'E-South')
let cast=await Promise.all(['sergio','alex'].map(id=>read('assets/characters/'+id+'/'+id+'_sheet.png')))
let stores=await Promise.all(['produce','laundry','pharmacy'].map(id=>read(base+id+'.png')))
function walkFrame(j,north){
 let d=Math.floor(j*3.2),a=canvas(640,360,0x39383e)
 if(north){
 rect(a,0,0,640,142,0x66565d)
 let x=d-580
 for(let g of [...stores,...stores]){put(a,g,x,142-g.h);x+=g.w}
 rect(a,0,142,640,64,0x9e9b94)
 put(a,vehicles.minivan_w,540-j*3,216)
 }else{
 rect(a,0,164,640,64,0x9e9b94)
 for(let k=-3;k<0;k++)put(a,k===-1?r:s,80+256*k+d,228)
 put(a,stop,80+d,228);put(a,shelter,440+d,134);put(a,pole,404+d,136);put(a,panel,404+d,162);put(a,box,d+62,174);put(a,load,d-285,159)
 put(a,vehicles.q14_e,374+5*j,-1);put(a,vehicles.taxi_e,j*5-460,31)
 }
 for(let i=0;i<2;i++)put(a,cut(cast[i],48*(1+((j+i*4)>>2)%4),256,48,64,60,80),290+i*52,100)
 put(a,hud,8,334);return a
}
if(process.env.MOTION)for(let north of [false,true])for(let j=0;j<180;j++)fs.writeFileSync(1,walkFrame(j,north).b)
}
main().catch(e=>{console.error(e);process.exitCode=1})
