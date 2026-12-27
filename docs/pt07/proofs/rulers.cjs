const sharp=require('sharp'),fs=require('fs')
async function run(id,x,y,h,label,ax,ay,adult=79){
let rules=[[x,y,h,label],[ax,ay,adult,adult+' px']]
let svg='<svg xmlns="http://www.w3.org/2000/svg" width="640" height="360">'+rules.map(([a,b,c,t])=>{
let mid=b-Math.floor(c/2)
return '<g stroke="#151424" stroke-width="4"><path id="p'+a+'" d="M'+a+' '+b+'v-'+c+'m-5 0h10m-10 '+c+'h10"/><use href="#p'+a+'" stroke="#ffdb79" stroke-width="2"/></g><rect x="'+(a+6)+'" y="'+(mid-11)+'" width="'+(t.length*8+12)+'" height="21" rx="3" fill="#141328"/><text x="'+(a+12)+'" y="'+(mid+4)+'" font-size="12" font-family="Menlo" fill="#ffdf8b">'+t+'</text>'}).join('')+'</svg>'
let img=__dirname+'/'+(id=='before'?'before/clothing_shop':'preview/'+id)+'.png'
await sharp(img).composite([{input:Buffer.from(svg)}]).png().toFile(__dirname+'/scale/'+id+'.png')}
run('before',240,188,30,'30 px',388,308)
run('clothing_shop',240,188,46,'46 px',388,308)
run('bodega',360,198,52,'52 px',388,308)
run('deli',510,186,95,'95 px',388,308)
run('barber_shop',462,124,83,'83 px',388,308)
run('lou_landing',486,318,98,'98 px',375,340,77)
run('drive',551,205,84,'84 px',288,187)
