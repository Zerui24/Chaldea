const {createCanvas,loadImage}=require('@napi-rs/canvas'),meta=require('./source/frames.json')
const OX=225,OY=245,W=335,H=260
async function getFrames(anim='strike'){
 let a=meta[anim],p=await Promise.all(a.pages.map(n=>loadImage(__dirname+'/source/'+n)))
 return a.frames.map(([page,x,y,w,h,u,v])=>{
 let o=createCanvas(W,H),g=o.getContext('2d')
 g.drawImage(p[page],x,y,w,h,OX+u,OY+v,w,h)
 return o
 })
}
module.exports={OX,OY,W,H,getFrames}
