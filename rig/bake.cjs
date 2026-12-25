// Build rig atlases for the in-game renderer. Frame coordinates are relative to the feet.
// Use the same registration and timing as the approved animation. No rendered video.
const fs=require('fs'), sharp=require('sharp'), {createCanvas}=require('@napi-rs/canvas')
const {getFrames}=require('./parts.cjs'),sweepRig=require('./sweep.js')
process.chdir(__dirname)
const path='../patch/',out='../project/data/'
fs.mkdirSync(path+'combat',{recursive:true});fs.mkdirSync(path+'equipment',{recursive:true})
const store=(key,cv)=>fs.writeFileSync(path+key+'.png',cv.toBuffer('image/png'))
const json=(name,obj)=>fs.writeFileSync(out+name+'.json',JSON.stringify(obj,(_,v)=>typeof v==='number'?Math.round(v*10000)/10000:v))
let rig
function equipment(){
 const c=createCanvas(256,256),g=c.getContext('2d')
 g.scale(.5,.5)
 g.translate(256,256);g.beginPath();g.arc(0,0,250,0,2*Math.PI);g.clip()
 let bg=g.createRadialGradient(-60,-80,0,0,0,338)
 ;['#7e446b','#472b5e','#201531','#110f24'].forEach((v,i)=>bg.addColorStop(i/3,v))
 g.fillStyle=bg;g.fillRect(-256,-256,512,512)
 function arc(r,w,col){g.beginPath();g.arc(0,0,r,0,Math.PI*2);g.strokeStyle=col;g.lineWidth=w;g.stroke()}
 for(let r of [162,172,240])arc(r,3,'#ecc39477')
 for(let i=0;i<12;i++){
  g.rotate(Math.PI/6);g.beginPath();g.moveTo(-85,-143);g.lineTo(83,-143);g.lineTo(0,-214);g.closePath();g.lineWidth=2;g.strokeStyle='#ffba8f73';g.stroke()
 }
 g.rotate(-.81)
 for(let i=0;i<9;i++){
  g.lineWidth=i===4?12:3;g.strokeStyle=['#ef1648','#fd264d','#ff937a'][i%3]
  g.beginPath();g.ellipse(0,0,255-i*4,91-i*4,.5,3.4+i*.17,6.7+i*.07);g.stroke()
 }
 g.shadowColor='#fb1250';g.shadowBlur=32;g.scale(1.46,4.4);g.translate(-198.5,0);rig.piece(g,'flare')
 store('equipment/staff',c)
}
function parts(){
 const c=createCanvas(1024,244),g=c.getContext('2d'),pieces={}
 for(let [id,x,y,w,h,ox,oy] of [['staff',0,0,840,48,20,24],['flare',0,52,840,48,20,24],['pauldron',0,110,112,112,56,56],['upper',140,110,60,124,30,25],['fore',216,110,60,124,30,25],['lead',300,110,72,72,36,36],['base',384,110,72,72,36,36]]){
  g.save();g.translate(x+ox,y+oy);g.scale(2,2);rig.piece(g,id);g.restore()
  pieces[id]=[x,y,w,h,ox,oy]
 }
 store('combat/lance_gear',c);return pieces
}
function portrait(key,w,h,x,y,k){
 let cv=createCanvas(w,h),g=cv.getContext('2d')
 g.translate(x,y);g.scale(k,k);rig.render(g,0,{transparent:true,fx:false})
 store('combat/lance_'+key,cv)
}
function crop(g,c){
 const {width:w,height:h}=c
 const a=g.getImageData(0,0,w,h).data
 let x0=w,x1=0,y0=h,y1=0
 for(let j=3;j<a.length;j+=4)if(a[j]){
  let x=(j>>2)%w,y=Math.floor((j>>2)/w)
  x0=Math.min(x0,x);x1=Math.max(x1,x);y0=Math.min(y0,y);y1=Math.max(y1,y)
 }
 if(!x0||!y0||x1===w-1||y1===h-1)throw Error('canvas clipping')
 return [x0,y0,x1-x0+1,y1-y0+1]
}
async function bank(anim,count,offset){
 const poses=[],frames=[],pages=[]
 let page,g,x=2,y=2,row=0
 async function flush(){
  if(page){
   let key='combat/lance_'+anim+'_'+pages.length+'.webp'
   await sharp(page.toBuffer('image/png')).extract({left:0,top:0,width:2048,height:y+row+2}).webp({lossless:true,effort:4}).toFile(path+key)
   pages.push(key)
  }
  page=createCanvas(2048,2048);g=page.getContext('2d');x=y=2;row=0
 }
 await flush()
 for(let n=0;n<count;n++){
  const c=createCanvas(298,248),q=c.getContext('2d')
  q.translate(166,229)
  const pose=rig.bake(q,offset<0?n:0,offset<0?-1:n+offset)
  poses.push(pose)
  let [sx,sy,w,h]=crop(q,c)
  if(x+w>=2046){x=2;y+=row+4;row=0}
  if(y+h>=2046)await flush()
  g.drawImage(c,sx,sy,w,h,x,y,w,h)
  frames.push([pages.length,x,y,w,h,sx-166,sy-229])
  row=Math.max(row,h);x+=w+4
 }
 await flush()
 return {poses,actor:{pages,frames,scale:2}}
}
async function run(){
 let forms=JSON.parse(fs.readFileSync(out+'forms.json')),auto=['strike','idle','walk']
 let frames=(await Promise.all(auto.map(getFrames))).flat()
 let points=[...require('./points.json'),...require('./idle.json'),...require('./walk.json')]
 // Use the visible, forward thigh for the overlapping step frames.
 for(let j=0;j<56;j++){
  let p=points[168+j]
  let keys=[[0,-48,-59],[12,-37,-52],[18,-36,-62],[26,-33,-63],[37,-25,-57],[44,-20,-52],[49,-45,-64],[56,-48,-59]]
  let k=keys.findIndex(q=>q[0]>j),l=keys[k-1],r=keys[k],t=(j-l[0])/(r[0]-l[0])
  p[4]=l[1]+t*(r[1]-l[1]);p[5]=l[2]+t*(r[2]-l[2])
 }
 rig=sweepRig(createCanvas,frames,points)
 const data={pieces:parts(),pose:{}}
 equipment()
 portrait('portrait',192,192,132,307,1.48)
 portrait('stand',430,300,294,262,1.04)
 delete forms.lancelot_cut
 for(let [m,count,offset] of [['strike',116,-1],['idle',108,60],['walk',56,168]]){
  let {poses,actor}=await bank(m,count,offset),f=forms['lancelot_'+m]
  data.pose[m]=poses;f.frames=count;f.actor=actor;delete f.front;delete f.back
  if(m==='strike')Object.assign(f,{label:'巨型横扫',hits:[57],beats:[[26,'转棍蓄势'],[44,'横扫起手'],[57,'全力挥击'],[76,'收棍']]})
 }
 const f=forms.lancelot_np,b=forms.lancelot_strike.actor
 const ks=[[0,0],[30,24],[44,35],[52,44],[63,57],[67,61],[73,45],[78,57],[85,67],[125,115]]
 data.np=Array.from({length:f.frames},(_,n)=>{
  let j=ks.findIndex(t=>t[0]>=n);if(!j)return 0
  let l=ks[j-1],r=ks[j];return Math.round(l[1]+(r[1]-l[1])*(n-l[0])/(r[0]-l[0]))
 })
 f.actor={pages:b.pages,frames:data.np.map(i=>b.frames[i]),scale:2}
 f.beats=[[28,'解放魔力'],[54,'蓄势横扫'],[63,'湖光震击'],[78,'地裂迸发']]
 delete f.front;delete f.back
 json('staff',data);fs.writeFileSync(out+'forms.json',JSON.stringify(forms))
}
run().catch(e=>{console.error(e);process.exit(1)})
