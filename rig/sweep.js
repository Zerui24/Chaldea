// Animation rig. Distances use the pixels of the original 2x atlas. Origin at feet.
function sweepRig(make,frames,points){
const {PI,sin,cos,hypot,min,max,atan2,pow,abs,sqrt}=Math,rad=PI/180
const sat=x=>max(0,min(1,x)),mix=(a,b,f)=>a+(b-a)*f, smooth=t=>(t=sat(t),t*t*(3-2*t)),ramp=(x,a,b)=>smooth((x-a)/(b-a))
const ink='#100d1d',edge='#211930'
let g
function curve(t,keys,k=1){
 let n=keys.length
 if(t<=keys[0][0])return keys[0][k]
 if(t>=keys[n-1][0])return keys[n-1][k]
 let j=1;while(t>keys[j][0])j++
 let p=keys[j-1],q=keys[j],a=keys[max(0,j-2)],b=keys[min(n-1,j+1)],d=q[0]-p[0],u=(t-p[0])/d
 let m1=(q[k]-a[k])/(q[0]-a[0]),m2=(b[k]-p[k])/(b[0]-p[0])
 if((p[k]-a[k])*(q[k]-p[k])<=0)m1=0
 if((q[k]-p[k])*(b[k]-q[k])<=0)m2=0
 return mix(p[k],q[k],u*u*(3-2*u))+u*(u-1)*d*((u-1)*m1+u*m2)
}
function group(x,y,ang,fn,sx=1,sy=1){g.save();g.translate(x,y);if(ang)g.rotate(ang);if(sx!=1||sy!=1)g.scale(sx,sy);fn();g.restore()}
function fade(v,fn){if(v<=.001)return;g.save();g.globalAlpha*=sat(v);fn();g.restore()}
function path(p){g.beginPath();g.moveTo(p[0],p[1]);for(let j=2;j<p.length;j+=2)g.lineTo(p[j],p[j+1])}
function poly(p,col,lw=0,ln=ink){path(p);g.closePath();if(col){g.fillStyle=col;g.fill()}if(lw){g.strokeStyle=ln;g.lineWidth=lw;g.stroke()}}
function line(p,col,w){path(p);g.strokeStyle=col;g.lineWidth=w;g.stroke()}
function disk(x,y,w,h,col,angle=0){g.fillStyle=col;g.beginPath();g.ellipse(x,y,w,h,angle,0,2*PI);g.fill()}
function grad(x,y,X,Y,pal){let l=g.createLinearGradient(x,y,X,Y);pal.forEach((c,i)=>l.addColorStop(i/(pal.length-1),c));return l}
function light(x,y,w,h,rgb,power=1){
 if(power<=0)return
 group(x,y,0,()=>{let l=g.createRadialGradient(0,0,0,0,0,w);l.addColorStop(0,'rgba('+rgb+','+power+')');l.addColorStop(.35,'rgba('+rgb+','+(.5*power)+')');l.addColorStop(1,'rgba('+rgb+',0)');disk(0,0,w,w,l)},1,h/w)
}
function clip(p){path(p);g.closePath();g.clip()}
// Per-sprite palette shader. Keep the original opacity, eye emissive and metal speculars.
const steel=[[0,4,3,10],[15,13,9,22],[28,27,18,42],[39,44,30,63],[53,62,42,84],[71,86,62,111],[92,116,91,145],[125,162,145,193],[170,210,198,236],[255,252,244,255]]
const hair=[[0,3,2,7],[15,9,7,17],[28,16,13,26],[39,24,20,36],[53,37,31,53],[71,53,45,75],[92,78,69,103],[125,121,110,147],[170,171,166,201],[255,237,230,253]]
function lut(pal){return Array.from({length:256},(_,i)=>{
 let j=1;while(j<pal.length-1&&i>pal[j][0])j++
 let s=pal[j-1],e=pal[j];return [1,2,3].map(k=>mix(s[k],e[k],(i-s[0])/(e[0]-s[0])))
})}
const armorMap=lut(steel),hairMap=lut(hair)
function tint(img,index){
 const w=img.width,h=img.height,o=make(w,h),ctx=o.getContext('2d')
 ctx.drawImage(img,0,0)
 let raw=ctx.getImageData(0,0,w,h),p=raw.data
 for(let j=0;j<p.length;j+=4){
  if(!p[j+3]||p[j]>p[j+1]+40)continue
  let ux=(j/4)%w-225-points[index][2],uy=Math.floor(j/4/w)-245-points[index][3];let a=(ux>30||uy<-31?hairMap:armorMap)[Math.round(p[j]*.26+p[j+1]*.60+p[j+2]*.14)]
  p[j]=a[0];p[j+1]=a[1];p[j+2]=a[2]
 }
 ctx.putImageData(raw,0,0)
 return o
}
const plates=frames.map(tint)
function drawFrame(i){g.drawImage(plates[i],-225,-245)}
function lower(i,x,y,ex,ey,kx,ky){
 g.save()
 // Keep the feet, knees, faulds, hip and the separate skirt plates.
 if(i>=60){clip([-90,7,-90,y-8,x-22,y-11,x-12,y-11,x+27,y-16,70,y+8,80,8]);drawFrame(i);g.restore();return}
 const h=ky-y,reach=ramp(h,3,16), t=ramp(i,32,35)*ramp(i,45,41)
 clip([kx-38,6,kx-23,ky+3,kx-9,ky-14,kx+4,ky-14-4*reach,kx+14,ky-17-11*reach,x-28,y-12+2*t,x-15,y-11,x+13,y-12,x+24,y-16,x+30,y-16,x+55,y+11,83,12,-138,12])
 drawFrame(i);g.restore()
}
function stream(i,x,y,ex,ey){
 g.save();g.translate(ex,ey)
 
 const v=i>=60?20:curve(i,[[0,22],[9,21],[16,47],[18,40],[21,19],[24,-6],[27,-10],[34,3],[38,9],[41,17],[43,20],[48,22],[59,25]])
 const sl=i>=60?1.25:curve(i,[[0,1.3],[11,1.45],[16,1.97],[21,1.18],[25,.31],[32,.48],[40,.85],[53,1.15],[59,1.34]])
 if(i>=13&&i<=19){
  g.save();clip([7,-46,24,-46,24,-19,7,-20]);g.translate(-points[12][2],-points[12][3]);drawFrame(12);g.restore()
 }
 const off=i>=13&&i<=19?20:5
 clip([off,-19,off,-52,160,-63,171,116,77,111,72,v+17*sl,55,v-(i>=20&&i<=43?3:0),44,min(-5,max(-16,v-11*sl)),39,-10,28,-16])
 g.translate(-ex,-ey)
 drawFrame(i);g.restore()
}
function skirts(x,y,kx,ky,t){
 const ang=atan2(ky-y,kx-x)
 group(x-2,y,ang,()=>{
  const len=hypot(ky-y,kx-x)
  poly([2,-10,16,-10,len-10,-9,len-4,0,len-9,8,15,11,4,8],'#231832',1)
  for(let j=1;j>=0;j--){
   const u=9+j*(len-22)*.39
   group(u,0,0,()=>{
    poly([-6,-10,5,-10,14,-5,12,8,4,11,-6,10],grad(2,-10,7,10,['#211830','#453053','#5c4677','#332344','#181229']),1.2)
    line([5,-9,11,-5,10,4,6,9],'#977aaa',.99)
    line([-5,0,7,4,10,4],'#79658b',.8)
   })
  }
 })
 group(x+12,y-4,-.19-ramp(t,17,25)*ramp(t,43,33)*.33,()=>{
  poly([-7,-3,6,-11,16,-10,22,3,24,11,10,6,0,11],grad(-1,-6,18,1,['#252037','#6b4d7e','#2d223e','#1e162c']),1.4)
  poly([-5,-2,6,-9,12,-6,14,6,16,16,5,11,-2,12],grad(-1,0,13,-4,['#352244','#4c3867','#231934']),1.3)
  line([2,-2,6,-7,10,1,14,7],'#a186b3',.85)
  line([5,7,12,12],'#937ca8',.8)
 })
}
function helmet(i,ex,ey,power){
 group(ex,ey,0,()=>{
  g.save()
  clip([-12,-11,-5,-27,5,-35,21,-32,36,-26,38,-16,36,-7,37,0,32,1,29,13,16,15,6,22,1,20,-11,8])
  g.translate(31,157);drawFrame(0);g.restore()
  // Flush brow ridges. No projections from the crown.
  line([-7,-8,1,-4,22,-12],'#100c1c',1.25)
  line([-4,-2,0,.2,21,-8.2],'#ec123b',2.3)
  line([-3,-2,.4,-.1,18.8,-7.4],'#fff5dd',1)
  line([1,4.2,12,.1],'#b7a8c9',.7)
  line([-.8,-12,1.8,-24,9,-30,18,-29],'#e1dbfb',.65)
  g.save();g.globalCompositeOperation='lighter'
  light(5,-1,14,6,'255,9,44',.27+.45*power)
  light(0,0,24,1.7,'246,20,55',.27+.43*power)
  fade(power,()=>{poly([-37,2,1,-.75,28,-3,.2,.4],'#ff536d');light(1,-1,4,3,'255,187,148',.8)})
  g.restore()
 })
}
function plate(x,y,w,h,depth=1){
 group(x,y,0,()=>{
 let v=[-w,-4,-5,2,1,4,w,-5,w-2,h-5,2,h+4,-w+1,h-2]
 poly(v,grad(-w,2,w,-3,['#23182f','#57406f','#886da3','#513b6d','#261b3c']),1.5)
 poly([-w,-4,1,4,w,-5,3,7,-w+1,0],'#37284e')
 poly([1,4,2,h+3,w-2,h-5,w,-5],'#120e236e')
 line([-w+2,-2,1,5,w-1,-4],'#b2a2cf',.8)
 line([-w+3,h-3,2,h+2,w-3,h-5],'#887498',.7)
 },1,depth)
}
function body(x,y,ex,ey,twist,power){
 let base=x-3,dx=ex+16-base,dy=ey+25-y
 group(base,y,atan2(dx,-dy),()=>{
  poly([-12,1,-19,-29,-25,-48,-21,-64,17,-62,23,-49,16,-26,15,-1,9,4],ink,1.5)
  poly([-13,-7,-14,-25,-18,-36,14,-36,15,-2,0,6],'#25192f',1)
  for(let j=0;j<3;j++)plate(-3,-15-7.6*j,13+1.45*j,6.6)
  const cx=-6+twist
  poly([-17,-66,-8,-53,4,-54,17,-67,20,-47,13,-38,-18,-39],'#20182d',1.5)
  poly([-19,-62,-4,-56,10,-59,18,-65,16,-49,-18,-48],grad(-16,-61,13,-43,['#8e7ba0','#392b4b','#150e23']),1.3)
  // breastplate and sternum keel
  poly([-22,-55,-13,-54,cx,-48,19,-56,23,-47,18,-35,cx,-25,-18,-32,-23,-43],
    grad(-16,-57,10,-26,['#9c82bb','#64477f','#261936','#443153']),1.7)
  poly([-22,-52,cx,-45,cx,-28,-17,-34,-22,-43],grad(-22,-50,cx,-30,['#44345d','#775a90','#4e345f','#2b203c']))
  poly([cx,-44,19,-54,21,-44,15,-40,cx,-33],grad(cx,-47,20,-43,['#80669d','#56386e','#241937']))
  line([-20,-53,cx,-46,17,-54],'#c3b4da',1.2)
  line([-20,-39,cx,-31,16,-40],'#171128',1.7)
  line([-19,-38,cx,-30,14,-38],'#9d84bc',1.1)
  poly([cx,-48,cx+4,-43,cx,-30,cx-2.5,-42],'#241832',.7)
  line([cx-1,-44,cx,-36,cx+2,-43],'#a78cbf',.8)
  line([-18,-50,-21,-43,-18,-36],'#ae94c4',1)
  // Hip fastening and upper rim of waist plate.
  poly([-15,-14,0,-7,16,-13,15,-7,2,-2,-14,-8],'#1e162b',1)
  line([-14,-13,0,-6,14,-12],'#847195',1)
  group(3,0,0,()=>{
   poly([-9,-4,-1,-14,6,-12,10,3,5,18,-4,13,-8,6],grad(-10,0,10,1,['#281935','#644679','#89669d','#342344']),1.35)
   line([-7,-4,-1,-12,6,-10],'#b39ac7',.9)
   line([-5,5,4,14,7,4],'#a887be',1)
   disk(0,0,2.6,2.6,ink);disk(-.3,-.3,1.55,1.55,'#c8b9cf')
  })
 },1,Math.hypot(dx,dy)/54.5)
}
// 3-D cylinder anchored by the grip. Yaw turns the staff toward the viewer, then left.
// Key, center X/Y, yaw, elevation, length ahead of grip, hand spacing, chest rotation.
const keys=[
 [0,-25,-104,-6,-18,255,59,0],
 [3,-32,-103,5,-19,247,57,-2],
 [7,-44,-98,51,-28,228,50,-5],
 [9,-44,-99,88,-28,226,50,-6],
 [12,-26,-96,127,-19,246,48,-1],
 [15,3,-98,151,-8,274,52,3],
 [17,11,-99,159,-5,291,54,5],
 [19,11,-98,163,-4,299,54,6],
 [20,5,-97,161,-3,302,54,6],
 [21,-7,-97,149,-3,304,53,5],
 [22,-28,-98,122,-3,308,51,3],
 [23,-56,-102,86,-2,312,49,0],
 [24,-79,-102,44,-2,318,49,-3],
 [25,-96,-102,6,-1,321,50,-5],
 [26,-99,-101,-5,0,321,53,-6],
 [28,-99,-101,-17,3,319,55,-6],
 [32,-91,-98,-23,7,316,56,-5],
 [36,-81,-91,-14,10,309,53,-4],
 [40,-64,-90,-6,12,288,55,-3],
 [45,-45,-93,5,8,265,58,-1],
 [50,-31,-99,3,-3,248,61,1],
 [55,-24,-102,-3,-14,251,60,1],
 [59,-25,-104,-6,-18,255,59,0]]
function weapon(t){
 let [x,y,yaw,tilt,front,span,twist]=[1,2,3,4,5,6,7].map(k=>curve(t,keys,k))
 yaw*=rad;tilt*=rad
 const dx=-cos(tilt)*cos(yaw),dz=sin(yaw)*cos(tilt),dy=sin(tilt)*.978+dz*.211,depth=dz*.978-sin(tilt)*.211
 const project=u=>{let k=1/(1-depth*u/1390);return [x+dx*u*k,y+dy*u*k,k]}
 let back=front-397,tip=project(front),tail=project(back)
 return {x,y,twist,front,back,span,dx,dy,depth,tip,tail,project,angle:atan2(dy,dx),lead:project(span/2+14*ramp(t,22,25)*ramp(t,43,31)),base:project(-span/2+6*ramp(t,22,25)*ramp(t,43,31))}
}
function shoulder(x,y,rotation,far=false){
 group(x,y,rotation,()=>{
  poly([-14,0,-10,-9,3,-19,8,-10,18,-15,16,0,21,5,13,8,6,17,-8,14,-14,7],grad(-13,-8,17,9,['#25192e','#684c86','#39254b','#140f1d']),1.7)
  poly([-13,-2,-9,-9,3,-18,7,-8,17,-14,11,-4,0,2],grad(-10,0,4,-14,['#372444','#614675','#c4a6d8']),1.1)
  poly([-2,-8,3,-17,6,-8,1,-1],'#322441',.9)
  line([-10,-7,-1,-9,3,-16,6,-9],'#ded1f3',.8)
  poly([-15,-4,-4,0,5,-1,16,-10,14,0,7,8,-4,10,-12,6],grad(-8,-6,11,9,['#362542','#9672b8','#624880','#271933']),1.4)
  poly([-11,6,-3,7,9,3,15,-4,11,6,3,10,-6,10],'#22172f')
  line([-12,-2,-4,1,5,0,14,-7],'#d2c0ed',1)
  line([-9,8,-3,10,6,8,14,1],'#897399',.9)
  poly([-5,2,-2,0,0,3,-3,6],'#251432',.6)
  disk(-2.6,2.5,1,1,'#cebad9')
 },far?-.83:1,far?.84:1)
}
function joint(A,B,U,V,dir){
 const dx=B[0]-A[0],dy=B[1]-A[1],d=max(1,hypot(dx,dy)),e=min(d,U+V-.1)
 const proj=max(0,min(e,(U*U+e*e-V*V)/(2*e))),s=sqrt(max(0,U*U-proj*proj))*.78
 return [A[0]+dx*proj/e-dy/d*s*dir,A[1]+dy*proj/e+dx/d*s*dir]
}
function link(A,B,fore,far){
 let x=B[0]-A[0],y=B[1]-A[1],h=hypot(x,y)
 group(A[0],A[1],atan2(-x,y),()=>{
  line([0,0,0,h],ink,fore?14:16)
  line([0,0,0,h],'#2e213e',fore?10:12)
  if(!fore){
   poly([-8,5,7,4,8,h*.62,1,h*.79,-8,h*.68],grad(-8,0,7,0,['#2b1d39','#694f81','#3a2a50','#1b1328']),1.3)
   line([-7,h*.58,0,h*.7,7,h*.51],'#a490b4',.9)
   line([-6,h*.73,0,h*.86,6,h*.71],'#0f0a20',1.3)
   return
  }
  disk(0,0,9,9,ink);disk(.5,0,7,7,'#423052')
  poly([-11,-3,0,-8,10,-2,8,h*.38,5,h-5,-5,h-5,-9,h*.3],grad(-9,1,10,3,['#413053','#74568e','#9879b7','#382648','#21192f']),1.45)
  poly([-7,1,0,-5,6,0,0,h*.7],'#47325e',1)
  line([-7,1,-1,-4,5,0,0,h*.56],'#b4a3ce',.9)
  line([-9,2,-6,h*.46,0,h-5],'#c1aed6',.8)
  disk(0,1,1.9,1.9,edge);disk(0,.5,.92,.92,'#dacfe1')
  poly([-9,h-13,-2,h-10,8,h-13,7,h-6,1,h-3,-7,h-6],grad(-9,0,7,0,['#362440','#85699d','#453059','#20162a']),1.4)
  line([-8,h-12,-2,h-9,6,h-12],'#d0bdd9',.8)
 })
}
function gauntlet(pt,w,side,energy){
 let angle=w.angle
 if(cos(angle)<0)angle+=PI
 group(pt[0],pt[1],angle,()=>{
  poly([-8,-2,-6,-8,4,-9,8,-4,8,5,4,8,-5,8,-8,5],'#251831',1.6)
  for(let j=0;j<4;j++){
   const k=j*3.6-7.1,h=abs(j-1.4)
   poly([k,-4+h,k+1,-7+h,k+3.8,-7+h,k+4,1+h,k+2.6,4+h,k+.5,3+h],grad(0,-7,0,5,['#523f68','#9e87b9','#483257','#281f3b']),.95)
   line([k+.6,-3+h,k+3.3,-3.1+h],'#dccbe4',.69)
   line([k+.4,0+h,k+3,0+h],'#231832',.8)
  }
  group(0,0,0,()=>{poly([-8,5,-4,1,1,3,3,6,0,8,-6,8],'#614a78',1.2);line([-5,4,-1,5,1,7],'#c5aeda',.85)},side,1)
  fade(energy,()=>line([-7,5,1,8,6,5],'#ff365c',.9))
 },pt[2],pt[2])
}
function stick(w,power,t){
 const {tail,tip,project,back,front}=w
 const L=hypot(tip[0]-tail[0],tip[1]-tail[1])
 const X=u=>{let q=project(u);return hypot(q[0]-tail[0],q[1]-tail[1])}
 const r=4.8,r1=r*tail[2],r2=r*tip[2]
 group(tail[0],tail[1],w.angle,()=>{
  line([0,0,L,0],'#0a0911',8)
  
  const color=grad(0,-r,0,r,['#0a0714','#302d40','#484057','#1c1425','#100b14','#180c14','#3b2841'])
  poly([0,-r1,L,-r2,L,r2,0,r1],color,1.45,'#0b0712')
  line([1,r1*.61,L-1,r2*.61],'#95849e',.85)
  line([1,-r1*.72,L-1,-r2*.72],'#555069',.72)
  for(let end of [0,1]){
   let dir=end?-1:1,u=end?front:back,z=end?r2:r1,visible=(end?1:-1)*w.depth
   let v=end?L:0
   for(let c of [3,8]){
    let x=X(u+dir*c),y=X(u+dir*(c+1.6))
    poly([x,-z,y,-z,y,z,x,z],grad(0,-z,0,z,['#2c1c33','#836f89','#473955','#1a101e']),.6)
   }
   if(visible>0){
    let rx=z*abs(visible)
    disk(v,0,rx+.6,z+.6,ink);disk(v,0,rx,z-.35,'#554561');disk(v,0,rx*.75,z*.76,'#191222')
    disk(v,0,rx*.45,z*.45,'#c9234c');disk(v,0,rx*.34,z*.35,'#21132d')
   }
  }
  let crack=[],seed=42
  function rand(){return (seed=seed*16807%2147483647)/2147483647}
  for(let u=12;u<390;u+=6+rand()*9){
   let dx=X(back+u),ht=(rand()-.5)*3.2
   crack.push(dx,ht)
   if(rand()>.69)line([dx,ht,X(back+u+3),ht-.5,X(back+u+7),-3.5],'#e62149',.9)
  }
  line(crack,'#8b102b',2.24);line(crack,'#ff234c',1.22)
  fade(power,()=>{g.globalCompositeOperation='lighter';line(crack,'#ff22414d',4.5);line(crack,'#ff9991',.8)})
 })
}
// Suppress subpixel remnants of the old weapon that are cut off by the moving masks.
function takePart(i,paint){
 const c=make(335,260),prev=g
 g=c.getContext('2d');g.translate(225,245);paint(i,...points[i]);const im=g.getImageData(0,0,335,260)
 const d=im.data,seen=new Uint8Array(335*260)
 for(let z=0;z<seen.length;z++)if(d[z*4+3]<20)d[z*4+3]=0
 for(let z=0;z<seen.length;z++){
  if(!d[z*4+3]||seen[z])continue
  let q=[z];seen[z]=1
  for(let p=0;p<q.length;p++){
   let a=q[p]
   for(let b of [a-335,a+335,a-1,a+1])if(!seen[b]&&d[b*4+3]){seen[b]=1;q.push(b)}
  }
  if(q.length<52)for(let a of q)d[a*4+3]=0
 }
 g.resetTransform();g.clearRect(0,0,c.width,c.height);g.putImageData(im,0,0)
 g=prev
 return c
}
const plumes=frames.map((_,i)=>takePart(i,stream)),legs=frames.map((_,i)=>takePart(i,lower))
const at=(t,j)=>{let a=Math.floor(t),u=t-a;return mix(points[a][j],points[min(59,a+1)][j],u)}
function sample(t,j){
 let T=x=>at(min(59,max(0,x)),j)
 return (.2*T(t-.84)+.6*T(t)+.2*T(t+.84))
}
function figure(t,energy,bake=false,idx=-1){
 let i=max(0,min(59,Math.round(t))),[,,iex,iey,kx,ky]=points[i]
 let x=sample(t,0),y=sample(t,1),ex=sample(t,2),ey=sample(t,3)
 let w=weapon(t),turn=ramp(t,10,16)*ramp(t,25,21)
 if(idx>=60){
  i=idx;[x,y,ex,ey,kx,ky]=points[i];iex=ex;iey=ey
  const dx=ex+31,dy=ey+157
  w.x+=dx;w.y+=dy
  for(let q of [w.base,w.lead,w.tip,w.tail]){q[0]+=dx;q[1]+=dy}
 }
 let front=[ex+31-turn*7-ramp(t,6,9)*ramp(t,15,10)*8,ey+29+turn*5],rear=[ex+2+turn*8,ey+31-turn*2]
 let reach=joint(front,w.base,34,35,-1),far=joint(rear,w.lead,33,33,-1)
 // Let the near elbow lead as the hands cross during a staff roll.
 let rot=ramp(t,7,11)*ramp(t,25,22)
 far[0]=mix(far[0],rear[0]-10,rot);far[1]=mix(far[1],rear[1]+24,rot)
 reach[0]=mix(reach[0],front[0]+14,rot);reach[1]=mix(reach[1],front[1]+25,rot)
 g.drawImage(plumes[i],-225+ex-iex,-245+ey-iey)
 if(!bake)link(rear,far,false,true);shoulder(rear[0],rear[1],.16,true)
 if(!bake&&rot<.4)link(far,w.lead,true,true)
 g.drawImage(legs[i],-225,-245)
 skirts(x,y,kx,ky,t)
 poly([ex+8,ey+7,ex+25,ey+3,ex+29,ey+19,x+7,y-38,ex+8,ey+31],grad(ex+12,ey+11,ex+30,ey+20,[ink,"#3a2a50",ink]),1.5)
 body(x,y,ex,ey,w.twist,energy)
 helmet(i,ex,ey,energy)
 if(bake)return {grip:[w.x,w.y],base:w.base,lead:w.lead,tip:w.tip,tail:w.tail,front,rear,reach,far,cross:rot>=.4,
   pauldron:-.17+.34*turn-.13*ramp(t,21,25)*ramp(t,45,34),energy}
 if(rot>=.4)link(far,w.lead,true,true)
 link(front,reach,false,false)
 shoulder(front[0],front[1],-.17+.34*turn-.13*ramp(t,21,25)*ramp(t,45,34))
 link(reach,w.base,true,false)
 stick(w,energy,t)
 gauntlet(w.lead,w,-1,energy);gauntlet(w.base,w,1,energy)
}

// Rendered at 50 Hz. The anticipation and the turn after contact stretch only local time.
const timing=[[0,0],[9,.65],[18,4],[26,10],[34,15.5],[41,18.4],[44,19.9],[48,21.5],[51,22.6],[54,23.85],[57,25],[60,25.18],[65,28.5],[72,34],[80,40],[88,46],[98,53],[107,57.5],[116,59]]
const frameTime=f=>curve(f,timing)
function polar(seed){let v=sin(seed*1197.31+31.31)*41109.2;return v-Math.floor(v)}
function floorRing(x,y,r,col,weight,a=0,b=PI*2){
 g.beginPath();g.ellipse(x,y,r,r*.202,0,a,b);g.lineWidth=weight;g.strokeStyle=col;g.stroke()
}
function training(){
 g.fillStyle=grad(0,-276,0,74,['#c5c8d6','#e0e2e9','#eeeef3','#e0dfe8','#cbccd9'])
 g.fillRect(-480,-300,888,410)
 light(-44,-92,460,280,'255,255,255',.53)
 light(-32,7,475,104,'131,134,172',.16)
 for(let [size,c,l] of [[303,'#5e5d7c23',.9],[298,'#ffffffb0',.9],[272,'#6c687e28',.8],[212,'#77749015',.7],[114,'#ffffff80',.85]]){
  floorRing(-33,1,size,c,l)
 }
 for(let j=0;j<40;j++){
  let a=PI*j/20,h=j%5===0?272:290
  line([-33+296*cos(a),1+60*sin(a),-33+h*cos(a),1+.202*h*sin(a)],'#78788d43',j%5===0?1.15:.65)
  if(j%5===0){
   const x=-33+284*cos(a),y=1+57.37*sin(a)
   poly([x-9,y,x,y-2.3,x+9,y,x,y+2.3],'#9696af62')
  }
 }
 for(let j=0;j<4;j++){
  floorRing(-33,1,282,'#ffffff8c',1.3,j*PI/2+.09,(j+1)*PI/2-.09)
 }
}
function battleground(map){
 g.drawImage(map,-491,-324,898,576)
 g.fillStyle='#100b2042';g.fillRect(-480,-300,888,410)
 light(-11,-97,237,161,'148,137,203',.30)
 light(-42,2,305,56,'111,80,154',.29)
}
function contact(i,charge){
 const [x,y,ex,ey,kx,ky]=points[i],lfoot=curve(i,[[0,-45],[16,-45],[20,-68],[24,-85],[28,-94],[38,-88],[46,-67],[53,-52],[59,-45]])
 const lift=ramp(i,16,20)*ramp(i,24,20)+ramp(i,41,47)*ramp(i,52,47)*.5
 light(x-5,0,114,14,'33,24,54',.25)
 light(x-7,0,71,8,'34,25,56',.15)
 light(34,1,23,3.3,'20,13,40',.73)
 light(lfoot,1,24,3.7,'22,16,44',.7-.46*lift)
 fade(.42*charge,()=>light(x,2,95,22,'237,44,90',.34))
}
function eyeFlame(f,t){
 const [,,x,y]=points[Math.round(t)]
 let u=ramp(f,35,50)*ramp(f,72,57)
 if(u<=0)return
 fade(u,()=>{
 let path1=[x,y],path2=[x,y+1.5],n=18
 for(let j=1;j<n;j++){
  let v=j/(n-1),a=frameTime(max(0,f-v*10)),j0=Math.floor(a),b=points[j0],d=points[min(59,j0+1)]
  let xx=mix(b[2],d[2],a-j0)+v*20,yy=mix(b[3],d[3],a-j0)+1.8*sin(v*4.5+f*.21)*v
  path1.push(xx,yy-v*(1-v)*5);path2.unshift(xx,yy+1.2-v+.9*sin(PI*v))
 }
 poly(path1.concat(path2),grad(x,y,x+75,y,['#ff2446ec','#ff2446aa','#dd0e4460','#fb1c5c00']))
 })
}
function segment(a,b,r){return [mix(a[0],b[0],r),mix(a[1],b[1],r)]}
function exactPoint(t,d=0,r=1){
 let w=weapon(t),p=segment([w.x,w.y],w.tip,r),a=weapon(t-.014).tip,b=weapon(t+.014).tip
 let X=b[0]-a[0],Y=b[1]-a[1],len=max(.001,hypot(X,Y))
 return [p[0]-Y*d/len,p[1]+X*d/len]
}
// Precompute subframe samples once for inexpensive scrubbing on a phone.
const TICKS=160
const tipPath=Array.from({length:26*TICKS+2},(_,i)=>{
 const t=i/TICKS,w=weapon(t),p=exactPoint(t,1)
 return [w.x,w.y,w.tip[0],w.tip[1],p[0]-w.tip[0],p[1]-w.tip[1]]
})
function curvePt(t,d=0,r=1){
 const f=t*TICKS,n=Math.floor(f),a=tipPath[n],b=tipPath[n+1]
 if(!a||!b)return exactPoint(t,d,r)
 const at=i=>mix(a[i],b[i],f-n)
 return [mix(at(0),at(2),r)+at(4)*d,mix(at(1),at(3),r)+at(5)*d]
}
// Tapered ink ribbons follow the projected tip, not a fixed ellipse.
function streak(t0,t1,col,off,width,phase=0,taper=1,rough=0,r=1){
 if(t0>=t1-.018)return
 const n=100,A=[],B=[]
 for(let j=0;j<=n;j++){
  let u=j/n,t=mix(t0,t1,u),wave=sin(PI*u),v=pow(max(0,wave),taper),k=off+(sin(u*12+phase)+.5*cos(7.8*u+phase*2.1))*rough*v
  let w=width*v*(.5+.52*u)*(.91+.08*sin(18*u+phase))
  const p=curvePt(t,k-w,r),q=curvePt(t,k+w,r)
  A.push(...p);B.unshift(...q)
 }
 poly(A.concat(B),col)
}
function sweepLight(f,t,field){
 const force=ramp(f,45,52)*ramp(f,76,59)
 if(force<.002)return
 let tip=weapon(t).tip
 fade(force,()=>{
  light(tip[0],tip[1]+83,152,19,'255,28,66',.18)
  if(field)light(tip[0],tip[1],168,76,'255,28,85',.24)
 })
}
function slash(f,t,field){
 if(f<=44||f>76)return
 let p=ramp(f,44,51)*ramp(f,76,60),start=20+5.18*ramp(f,56,75),end=min(25.36,t)
 if(end<start+.09)return
 const endPt=curvePt(end),red=field?'#f32361':'#da163c'
 fade(p*ramp(end-start,.1,1.6),()=>{
  // Wide, translucent wake and a dense leading edge.
  streak(start,end,field?'#ff1f5338':'#d60c4127',0,37,0,1,1)
  streak(start,end,field?'#fe2d6141':'#bd144120',0,26,2,.87,.6)
  streak(start,end,'#221128bf',-.5,13,0,.84,1.85)
  streak(start+.08,end,'#170d21',-.3,9.4,0,.58,.93)
  streak(start+.08,end,red,1,7,2,.59,.85)
  streak(start+.32,end,'#fd385a',1,4.5,4,.54,.54)
  streak(start+.55,end,'#ffd4c5',1,1.7,0,.42,.33)
  streak(start+.81,end,'#fffcdb',.6,.77,1,.47,.14)
  for(let j=0;j<24;j++){
   let side=j%2?-1:1,a=polar(j*1.35),b=polar(j*2.1),lx=start+(end-start)*a*.82
   let rx=min(end,lx+(end-start)*(.09+b*.57))
   let shift=side*(7+polar(j+31)*17)*pow(max(0,sin(PI*((rx+lx)/2-start)/(end-start))),.74)
   streak(lx,rx,['#240f28b9','#241425ea','#eb0c3da8','#2d13328e','#f3384fac'][j%5],shift,.5+b*1.75,j,.95,.92)
  }
  // A second fine crescent on the radial side of the moving pole.
  for(let j=0;j<5;j++){
   let a=start+.1+.29*j,b=end-.08*j
   streak(a,b,j%2?'#ff35558f':'#4419326a',0,1.65-.24*j,j,1,1,.825-.074*j)
  }
  streak(start+.4,end,'#ff3860a5',0,2,0,.82,.8,1.064)
  streak(start+.7,end,'#ffffffdf',0,.86,1,.8,.2,1.05)
  if(f<60){
   light(endPt[0],endPt[1],29,28,'255,15,54',.37)
   light(endPt[0],endPt[1],54,3,'255,56,93',.44)
  }
 })
}
function windup(f,t){
 if(f<13||f>43)return
 let w=weapon(t),alpha=ramp(f,13,22)*ramp(f,43,32)
 fade(alpha*.44,()=>{
  let start=max(1,t-4),end=min(t,17)
  streak(start,end,'#530f3059',0,5.2,.8,1,.55)
  streak(start,end,'#d510399c',0,1.4,.8,1,.55)
  streak(start+.3,end,'#9e1a4355',4,1,.5,1,.3,.95)
 })
}
function blur(f,t){
 let k=ramp(f,44,52)*ramp(f,60,56)
 if(k<=0)return
 for(let j=3;j>=1;j--){
 let a=weapon(frameTime(f-.47*j)),b=weapon(frameTime(f-.47*j+.45))
 fade(k*(4-j)*.046,()=>{poly([...a.tip.slice(0,2),...b.tip.slice(0,2),...b.lead.slice(0,2),...a.lead.slice(0,2)],'#a51f42');line([...a.lead.slice(0,2),...a.tip.slice(0,2)],'#240e28',5)})
 }
}
function sparks(f,t,field){
 if(f<44||f>86)return
 const w=weapon(t)
 for(let j=0;j<106;j++){
  let b=46+polar(j)*11.3,age=f-b,duration=4+polar(j*5.7)*15
  if(age<0||age>duration)continue
  let a=weapon(frameTime(b)).tip,B=weapon(frameTime(b+.6)).tip,d=atan2(B[1]-a[1],B[0]-a[0])+.92*(polar(j+30)-.5),v=3+8*polar(j+52)
  const u=age/duration,x=a[0]+cos(d)*v*age*(1-.54*u),y=a[1]+sin(d)*v*age*(1-.46*u)-age*1.1+.12*age*age
  if(x<-450||x>360)continue
  fade((1-u)*ramp(age,0,.7),()=>group(x,y,d,()=>{
   let l=(.25+polar(12+j)*.94)*(13-9*u),h=.5+polar(j*3.3)
   poly([-l,0,-.2*l,-h,h,0,-.36*l,h*.7],['#230e28','#e41547','#ed3359',field?'#ffdda9':'#962144'][j%4])
  }))
 }
 let hot=ramp(f,54.5,57)*ramp(f,65,57)
 if(hot>0){
  const x=-423,y=-99
  fade(hot,()=>{
   light(x,y,36,30,'255,22,70',.43)
   light(x,y,69,4,'255,29,54',.49)
   poly([x-27,y+2,x-5,y-2,x-10,y-24,x+1,y-4,x+57,y-2,x+6,y+1,x+8,y+17,x,y+4],'#ff5d73')
   poly([x-17,y+1,x-2,y-1,x-6,y-15,x+1,y-2,x+38,y-1,x+3,y+1,x+4,y+9,x,y+2],'#fffdd3')
  })
 }
 for(let j=0;j<27;j++){
  let dt=f-56-polar(74+j)*3,life=6+polar(j+45)*13
  if(dt<0||dt>=life)continue
  let d=-1.7+polar(71+j)*3,v=(4+polar(j*4.1)*12)*(1-.36*dt/life)
  let x=-421+cos(d)*v*dt,y=-100+sin(d)*v*dt+dt*dt*.16
  fade(1-pow(dt/life,.76),()=>group(x,y,d,()=>poly([-11,0,-2,-1,2,0,-2,1],j%2?'#ea053f':'#4e0d28')))
 }
}
function dust(f,i,field){
 if(f<53||f>87)return
 for(let j=0;j<23;j++){
  let tau=f-54-polar(j+98)*4,life=9+polar(j+123)*17
  if(tau<=0||tau>life)continue
  let u=tau/life,x=(j%2?-90:32)+(1+polar(j+14)*3.6)*tau*(1-.54*u),y=1-(2+polar(j+42)*11)*sin(u*PI)
  fade((1-u)*.53,()=>{light(x,y,7+u*12,1.5+u*3,field?'228,154,123':'118,110,149',.39);if(!(j%4))disk(x,y-5*sin(u*PI),2,1,field?'#c19973':'#645971',-u)})
 }
}
function render(ctx,f,options={}){
 g=ctx
 const t=frameTime(f),i=Math.round(t),field=!!options.map,fx=options.fx!==false&&!options.original,energy=ramp(f,26,49)*ramp(f,83,58)
 const j=f-57,shake=fx&&j>=0?Math.exp(-.32*j):0
 const cx=shake*(-3*cos(j*1.42)),cy=shake*(1.2*sin(j*1.63))
 g.save();g.lineCap='round';g.lineJoin='round';g.translate(cx,cy)
 if(!options.transparent){if(field)battleground(options.map);else training()}
 if(!options.transparent)contact(i,energy)
 if(options.original){g.drawImage(frames[i],-225,-245);g.restore();return}
 if(fx){dust(f,i,field);sweepLight(f,t,field);windup(f,t);eyeFlame(f,t)}
 if(fx)blur(f,t)
 figure(t,energy)
 if(fx){slash(f,t,field);sparks(f,t,field)}
 g.restore()
}

function debug(ctx,i){g=ctx;g.lineJoin='round';g.lineCap='round';figure(i,0)}
function bake(ctx,f,idx=-1){
 g=ctx;g.lineJoin='round';g.lineCap='round'
 let t=frameTime(f),energy=ramp(f,26,49)*ramp(f,83,58)
 if(idx<0)eyeFlame(f,t)
 return figure(t,energy,true,idx)
}
function piece(ctx,id){
 g=ctx;g.lineJoin='round';g.lineCap='round'
 if(id==='pauldron')shoulder(0,0,0)
 if(id==='upper'||id==='fore')link([0,0],[0,34],id==='fore',false)
 if(id==='lead'||id==='base')gauntlet([0,0,1],{angle:0},id==='lead'?-1:1,0)
 if(id==='staff'||id==='flare')stick({tail:[0,0,1],tip:[397,0,1],back:-76,front:321,angle:0,depth:0,project:u=>[u+76,0,1]},id==='flare'?1:0,25)
}
return {debug,weapon,render,frameTime,bake,piece,length:116}
}
if(typeof module!=='undefined')module.exports=sweepRig
