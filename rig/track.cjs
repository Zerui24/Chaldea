const {getFrames,OX,OY,W,H}=require('./parts.cjs')
const fs=require('fs')
async function register(){
 let seq=process.argv[2]||"strike",frames=await getFrames(seq),pixels=[(await getFrames())[0],...frames].map(f=>f.getContext("2d").getImageData(0,0,W,H).data)
 const at=(x,y)=>((x+OX)+(y+OY)*W)*4
 function track(x0,y0,dx,dy,w,h,Xmin,Xmax,Ymin,Ymax){
  let temp=[]
  for(let y=0;y<h;y++)for(let x=0;x<w;x++){
   let i=at(x0+dx+x,y0+dy+y)
   temp.push([((y+dy)*W+x+dx)*4,pixels[0][i],pixels[0][i+1],pixels[0][i+2]])}
  return pixels.slice(1).map((p,frame)=>{
   let best=1e10,bx,by
   for(let y=Ymin;y<=Ymax;y++)for(let x=Xmin;x<=Xmax;x++){
    let idx=at(x,y),sum=0
    for(let j=0;j<temp.length;j++){
     let [off,r,g,b]=temp[j],i=idx+off
     sum+=Math.min(145,Math.abs(p[i]-r)+Math.abs(p[i+1]-g)*.5+Math.abs(p[i+2]-b))
     if(sum>best)break
    }
    if(sum<best){best=sum;bx=x;by=y}
   }
   return [bx,by,Math.round(best/temp.length)]
  })
 }
 let hip=track(-5,-77,-5,-5,10,12,-41,14,-82,-58)
 let eye=track(-31,-157,2,-10,21,18,-87,0,-160,-132)
 let head=track(-31,-157,15,-18,15,22,-87,0,-160,-132)
 let knee=track(-46,-60,-6,-4,10,11,-100,2,-84,-20)
 let data=hip.map(([x,y,c],i)=>{let [a,b,d]=eye[i], [q,r,e]=head[i]
 console.log([i,x,y,c,a,b,d,q,r,e,...knee[i]].join(' '))
 return [x,y,a,b,knee[i][0],knee[i][1]]
 })
 fs.writeFileSync(seq==='strike'?'points.json':seq+'.json',JSON.stringify(data))
}
register()
