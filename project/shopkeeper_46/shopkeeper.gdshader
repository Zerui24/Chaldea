shader_type canvas_item;
render_mode unshaded, blend_mix;

// Shared static mesh, independent joints per instance. UV integer parts encode
// the layer and shadow flag. VERTEX is the original painted bind position.
uniform vec4 P[26];
uniform sampler2D expressions : source_color, filter_linear_mipmap, repeat_disable;
varying vec2 bind_xy;
varying float intensity;
varying flat int part;
#define CLOCK (P[0].x)
#define LEAN (P[0].w)
#define TURN (P[1].x)
#define BOW (P[1].y)
#define TILT (LEAN + P[2].x)
#define HIP (P[7].x)
#define YAW (P[19].z)
#define PITCH (P[19].w)
#define JOY (P[5].x)

float bell(float x) {return exp(-x*x);}
vec2 rot(vec2 v,float a){return vec2(cos(a)*v.x-sin(a)*v.y,sin(a)*v.x+cos(a)*v.y);}
vec2 bone(vec2 v,vec4 joint){return joint.xy+rot(v,joint.z)*joint.w;}
vec2 project_head(vec2 p,float z){
    vec2 v=vec2(p.x*cos(YAW)+z*sin(YAW),p.y*cos(PITCH)+(z*cos(YAW)-p.x*sin(YAW))*sin(PITCH));
    return P[19].xy+0.575*rot(v,TILT);
}
float face_depth(float u,float v){
    float temple=90.0*smoothstep(141.0,271.0,abs(u));
    float cheek=44.0*smoothstep(67.0,190.0,abs(u))*smoothstep(41.0,188.0,v);
    return 211.0-0.00042*u*u-0.00032*v*v-temple-cheek-16.0*smoothstep(167.0,284.0,v);
}
vec3 face(vec2 point,int id){
    vec2 p=point-vec2(654.0,435.0);
    float light=1.0;
    if(id==10 || id==11){
        p=(point-vec2(624.0,1194.0))*vec2(0.537,0.476)+vec2(0.0,281.0);
        light=0.93-0.13*sin(YAW)*sign(p.x);
        return vec3(project_head(p,63.0+0.91*(237.0-abs(p.x))),light);
    }
    if(id==12){
        p.y=(point.y-1194.0)*0.476+281.0;
        p.x=(point.x-624.0)*0.534*(1.0+0.051*smoothstep(86.0,221.0,p.y));
        light=1.009-0.065*sin(YAW)*(p.x/234.0)-0.053*smoothstep(175.0,237.0,abs(p.x))-0.034*sin(PITCH);
    }
    if(id==14 || id==16){
        float lift=P[2].w*14.0+4.0*P[2].y*(id==14?1.0:-1.0)-4.0*JOY;
        p.y-=lift*(1.0-0.0024*abs(p.x));
    }
    return vec3(project_head(p,id==18?241.0:face_depth(p.x,p.y)),light);
}
vec3 hair(vec2 point,bool front){
    float x=point.x, y=point.y;
    float u=x-654.0,v=y-435.0;
    float side=2.0*smoothstep(-192.0,192.0,u)-1.0;
    vec4 flow=mix(P[8],P[9],0.5+0.5*side);
    float root=smoothstep(front?455.0:382.0,847.0,y);
    float tip=smoothstep(641.0,1200.0,y);
    vec2 shape=vec2((u+17.0)/349.0,(min(y,474.0)-437.0)/430.0);
    float rho=dot(shape,shape);
    if(front){
        v-=21.0*bell((y-220.0)/150.0)*bell((x-700.0)/209.0);
        u-=30.0*bell((y-350.0)/94.0)*bell((x-495.0)/139.0);
        u+=15.0*bell((y-416.0)/96.0)*bell((x-817.0)/88.0);
    }else{
        float left_wave=(1.0-smoothstep(284.0,617.0,x))*smoothstep(326.0,756.0,y);
        u+=left_wave*(19.0*sin(y*0.0141-0.75)-16.0);
        v+=left_wave*(-48.0+24.0*sin(x*0.0095));
    }
    float depth=front?max(36.0,256.0-202.0*pow(rho,1.19)-47.0*smoothstep(300.0,477.0,y)*smoothstep(138.0,219.0,abs(u))):min(25.0,114.0*rho-110.0);
    float z=mix(depth,front?183.0:-98.0,root);
    vec2 a=project_head(vec2(u,v),z);
    float sway=sin(CLOCK*4.0-y*0.004+side*0.72);
    float drift=mix(mix(flow.x,flow.y,smoothstep(590.0,918.0,y)),flow.z,tip);
    a.x+=root*((front?0.79:0.63)*drift+sin(TILT)*(y-515.0)*0.52+side*16.0*BOW+(6.0+12.0*tip)*sway);
    a.y+=root*(0.63*flow.w-u*sin(TILT)*0.37+side*5.1*sway+tip*6.0*sin(6.0*CLOCK-y*0.007));
    float light=(front?1.0:0.89)+0.055*sin(YAW)*(u/220.0)+root*0.035*sway;
    if(front){
        light+=0.047*bell((u+92.0+160.0*sin(YAW)+v*0.22)/96.0)*bell((v+262.0)/171.0);
    }else{
        float ribbon=(1.0-smoothstep(-475.0,-280.0,u))*bell((y-535.0)/178.0);
        a.y+=ribbon*(7.0*sin(5.0*CLOCK-0.2)-0.26*P[8].x);
        a.x+=ribbon*(4.0*sin(4.0*CLOCK)+0.32*P[8].x);
    }
    return vec3(a,light);
}
vec3 rear_bow(vec2 point){
    vec2 pin=hair(vec2(347.0,485.0),false).xy;
    float angle=TILT*0.74+0.041*sin(4.0*CLOCK-0.55)+P[8].x*0.0017;
    vec2 d=rot((point-vec2(366.0,229.0))*vec2(0.772*(1.0+0.10*sin(YAW)),0.778),angle);
    return vec3(pin+d*0.575+P[8].xy*vec2(0.13,0.10),0.93);
}
vec3 dress(vec2 point,int id){
    float x=point.x,y=point.y,u=x-864.0;
    float up=1.0-smoothstep(359.0,930.0,y);
    float outer=smoothstep(141.0,371.0,abs(u))*smoothstep(389.0,700.0,y);
    float wind=outer*smoothstep(418.0,1012.0,y);
    float hem=smoothstep(566.0,1001.0,y);
    float depth=(113.0+62.0*bell((y-580.0)/108.0))*bell(u/224.0)*(0.62+0.38*up);
    float yaw=TURN*0.31;
    float z=sin(yaw)*(depth-36.0*outer-46.0);
    float ripple=sin(3.0*CLOCK+x*0.006+y*0.003);
    float breath=P[0].y*bell((y-574.0)/165.0)*(1.0-outer);
    float neck=(1.0-smoothstep(275.0,394.0,y))*bell(u/145.0);
    float billow=24.0*sin(3.0*CLOCK-0.65)+9.0*sin(5.0*CLOCK+0.84);
    float h=u*(1.0-(1.0-cos(yaw))*(0.6+0.4*up))*(1.0+0.05*BOW*up)+z*(0.45+0.55*up);
    h+=wind*(mix(P[10].x,P[10].y*0.83+P[10].x*0.23,hem)+sign(u)*billow+14.0*ripple)+breath*u*0.012+neck*(P[2].y*9.0+P[2].x*39.0);
    float v=y-854.0+up*(41.0*BOW-P[1].z)+P[1].w*clamp(u/190.0,-1.0,1.0)*up;
    v+=-breath*5.0+outer*(wind*9.0*ripple+5.0*sin(CLOCK*3.0+0.8))-16.0*neck;
    float tie=bell((x-897.0)/103.0)*bell((y-505.0)/64.0);
    h+=(P[11].w*5.0+P[11].z*30.0+1.5*sin(CLOCK*5.0))*tie;
    v+=tie*(3.0*sin(5.0*CLOCK-1.3)+P[12].x*10.0);
    vec2 a=vec2(908.0+P[0].z,1026.0-0.86*hem*sin(LEAN)*h)+rot(vec2(h,v),LEAN);
    float light=1.0+0.045*TURN*u/205.0*bell(u/320.0)+0.038*wind*ripple;
    if(id==7 || id==8){
        float side=id==7?-1.0:1.0;
        float weight=smoothstep(445.0,553.0,y);
        float dx=(P[10].z*0.66+3.4*sin(5.0*CLOCK+side)+side*4.5*sin(3.0*CLOCK-0.7))*weight;
        a.x+=dx;
        a.y+=weight*(P[11].x*0.72+sin(CLOCK*4.0+side)*3.0)-dx*side*0.26;
        light+=0.084*weight*cos(CLOCK*4.0+side+(y-455.0)*0.02);
    }
    return vec3(a,light);
}
// Both the rod and the metalwork use a shared translation, with no bending,
// rotation or non-uniform scaling of the circular head.
float axis_at(float y){
    if(y<435.0){return mix(201.0,198.4,clamp((y-405.0)/30.0,0.0,1.0));}
    if(y<458.0){return mix(198.4,197.0,(y-435.0)/23.0);}
    if(y<504.0){return mix(197.0,193.0,(y-458.0)/46.0);}
    if(y<539.0){return 193.0;}
    if(y<559.0){return mix(193.0,189.0,(y-539.0)/20.0);}
    if(y<579.0){return mix(189.0,187.0,(y-559.0)/20.0);}
    if(y<605.0){return mix(187.0,184.0,(y-579.0)/26.0);}
    if(y<620.0){return mix(184.0,181.9,(y-605.0)/15.0);}
    if(y<640.0){return mix(181.9,180.6,(y-620.0)/20.0);}
    if(y<705.0){return mix(180.6,174.0,(y-640.0)/65.0);}
    if(y<741.0){return mix(174.0,171.5,(y-705.0)/36.0);}
    if(y<770.0){return mix(171.5,170.0,(y-741.0)/29.0);}
    if(y<807.0){return mix(170.0,169.3,(y-770.0)/37.0);}
    if(y<831.0){return mix(169.3,168.6,(y-807.0)/24.0);}
    if(y<902.0){return mix(168.6,167.0,(y-831.0)/71.0);}
    if(y<978.0){return mix(167.0,165.55,(y-902.0)/76.0);}
    if(y<997.0){return mix(165.55,165.5,(y-978.0)/19.0);}
    return mix(165.5,165.2,min(1.0,(y-997.0)/293.0));
}
vec2 staff(vec2 v){
    float x=(v.x-1140.0-axis_at(v.y))*(1.0+0.075*smoothstep(636.0,770.0,v.y));
    float y=v.y-716.0+11.0*(1.0-smoothstep(405.0,461.0,v.y))+4.0*(1.0-smoothstep(560.0,630.0,v.y));
    return P[16].xy+0.864*vec2(x,y);
}
vec3 holding_arm(vec2 v,int id){
    if(id==22){
        return vec3(staff(v),1.0+0.033*cos(CLOCK*5.0)*(1.0-smoothstep(450.0,720.0,v.y)));
    }
    if(id>=23){
        vec2 metal=id==25?rot(v,P[25].z):v;
        vec2 a=P[16].xy-vec2(0.0,474.336)+metal*0.432;
        float light=1.0+0.018*cos(CLOCK*5.0);
        if(id==25){
            float streak=bell(((v.x+0.35*v.y)/3.0-sin(3.0*CLOCK)*198.0)/32.0);
            light=1.0+0.093*sin(4.0*CLOCK)+0.32*streak+0.17*P[12].z+0.38*P[25].y;
        }
        return vec3(a,light);
    }
    vec2 upper=bone(v-vec2(948.0,540.0),P[14]);
    if(id==4){
        upper.x+=(v.x-998.0)*P[0].y*0.012;
        return vec3(upper,1.0+0.048*TURN);
    }
    vec2 fore=bone(v-vec2(1050.0,866.0),P[15]);
    float k=smoothstep(1128.0,1240.0,v.x)*(1.0-smoothstep(831.0,903.0,v.y));
    vec2 a=mix(fore,staff(v),k);
    return vec3(mix(a,upper,0.54*(1.0-smoothstep(756.0,874.0,v.y))*(1.0-smoothstep(1044.0,1120.0,v.x))),1.0);
}
// Fold at the same elbow that terminates the upper arm, even during the
// palm-up sweep. The gold ring sits over the joint when the elbow closes.
float elbow_flex(){
    vec2 upper=normalize(P[17].xy-P[13].xy);
    vec2 lower=vec2(cos(P[17].z),sin(P[17].z));
    return smoothstep(-0.55,0.95,-dot(upper,lower));
}
vec2 glove(vec2 v){
    float flex=elbow_flex();
    float band=1.0-smoothstep(58.0,252.0,v.x);
    float slim=1.0-0.096*smoothstep(120.0,304.0,v.x);
    float y=v.y*0.866*P[16].w*slim*(1.0+0.065*band);
    float x=v.x*P[17].w/315.0-band*(17.0+33.0*flex)*P[16].w;
    return P[17].xy+rot(vec2(x,y),P[17].z);
}
vec2 palm_root(vec2 v){return P[18].xy+rot(v,P[18].z)*P[18].w;}
vec3 open_hand(vec2 v){
    float x=v.x,y=v.y;
    vec2 d=v-vec2(294.0,592.0);
    vec2 pw=P[18].xy+rot(d*vec2(1.0-0.08*P[4].x,1.0),P[18].z)*P[18].w*(0.59+0.41*P[3].w);
    float curl=P[4].x*(1.0-smoothstep(38.0,220.0,x));
    float lift=curl*(0.7+0.3*smoothstep(518.0,563.0,y));
    pw+=vec2(lift*18.0,lift*(-32.0)+5.0*sin(5.0*CLOCK)*(1.0-smoothstep(68.0,227.0,x)));
    float thumb=bell((x-167.0)/52.0)*(1.0-smoothstep(521.0,549.0,y));
    pw+=thumb*vec2(11.0*P[4].x,9.0*P[4].x+4.0*sin(4.0*CLOCK-0.5));
    vec2 axes=vec2(dot(d,vec2(-220.0,-231.0)),dot(d,vec2(231.0,-220.0)))/length(vec2(220.0,231.0));
    float pad=max(0.0,abs(axes.y)-50.0)*0.91*smoothstep(1050.0,1125.0,P[18].y);
    return vec3(mix(glove(vec2(315.0,0.0)+axes),pw,smoothstep(-34.0-pad,46.0+pad,axes.x)),1.0+0.045*sin(P[3].z*2.0));
}
vec3 finger(vec2 v,int n){
    vec2 base=n==0?vec2(88.0,-29.2):(n==1?vec2(95.0,-9.0):(n==2?vec2(89.0,10.7):vec2(77.0,29.15)));
    // Use the bind coordinates as a longitudinal bone parameter. Slightly
    // wider knuckles and a narrowing distal phalanx replace a uniform tube.
    float lengthwise=clamp(v.x/103.0,0.0,1.0);
    float girth=mix(0.984,0.814,smoothstep(0.09,0.91,lengthwise));
    girth+=0.041*bell((v.x-41.0)/7.6)+0.030*bell((v.x-73.0)/6.0);
    girth*=1.0-0.042*smoothstep(87.0,105.0,v.x);
    if(n==3){girth*=0.959;}
    float gather=P[25].w*smoothstep(0.0,92.0,v.x);
    base.y+=gather*(1.45-float(n))*3.35;
    if(n==0){base.y+=gather*2.75;}
    v.y*=girth;
    vec4 data=P[21+n];
    // Integrate the changing tangent along three phalanges, keeping the fingertip rounded.
    vec2 pos=base;
    float step_x=max(0.0,v.x)/10.0;
    for(int i=0;i<10;i++){
        float k=(float(i)+0.5)*step_x-0.5;
        float angle=data.x+(data.y-data.x)*smoothstep(32.0,57.0,k)+(data.z-data.y)*smoothstep(64.0,86.0,k);
        pos+=vec2(cos(angle),sin(angle))*step_x*data.w;
    }
    float tangent=data.x+(data.y-data.x)*smoothstep(32.0,57.0,v.x)+(data.z-data.y)*smoothstep(64.0,86.0,v.x);
    pos+=rot(vec2(min(v.x,0.0)*data.w,v.y),tangent);
    return vec3(palm_root(pos),1.0-0.09*float(n)/3.0+0.035*sin(CLOCK*2.0)-0.035*HIP);
}
vec3 presenting_arm(vec2 v,int id){
    if(id==3 || id==27){
        vec2 d=v-vec2(669.0,534.0);
        // The elbow, lace and puff sleeve use one pivot. Fold the exposed
        // skin and give the metal band a soft contact shadow on the arm.
        vec2 a;
        if(id==27){
            vec2 down=normalize(vec2(-155.0,289.0));
            float h=dot(v-vec2(514.,823.),down);
            float flex=elbow_flex();
            float lateral=dot(v-vec2(514.,823.),vec2(down.y,-down.x));
            float cap=15.5+5.0*smoothstep(5.,52.,abs(lateral));
            d-=down*(cap*flex*smoothstep(-39.0,60.0,h));
            a=bone(d,P[13]);
            vec2 local=rot(a-P[17].xy,-P[17].z)/P[16].w;
            float r=(local.y-7.)/55.;
            float rim=(24.+18.*r*r)*P[17].w/(315.*P[16].w)-(17.+33.*flex);
            float side=max(0.,abs(local.y-5.)-48.);
            float shade=bell(length(vec2(min(0.,local.x-rim),side))*.072);
            return vec3(a,1.0-.148*shade);
        }
        a=bone(d,P[13]);
        a.x+=(v.x-617.0)*P[0].y*0.014;
        return vec3(a,1.0-0.048*TURN);
    }
    if(id==28){return vec3(glove(v),1.0);}
    if((id==29)!=(P[12].w>0.5)){return vec3(-200.0,-200.0,1.0);}
    if(id==29){return open_hand(v);}
    if(id==30){
        // The thumb follows the supplied silhouette in palm space. The old
        // glove's bind rows run from the cuff to the tip in negative Y.
        float u=-v.y;
        float center=37.0+30.0*smoothstep(29.0,65.0,u)+6.0*smoothstep(63.0,103.0,u);
        float width=.30+.23*smoothstep(10.0,45.0,u)+.235*smoothstep(43.0,70.0,u);
        float offset=(v.x-center)*width*(1.0-.115*smoothstep(78.,105.,u));
        float base=smoothstep(-16.0,15.0,u);
        float joint=smoothstep(15.0,58.0,u);
        float tip=smoothstep(59.0,111.0,u);
        float fold=smoothstep(.43,.80,P[25].x);
        float contact=P[25].w;
        // Flare gradually from the wrist, then reveal a short hollow web.
        // Compensate for the changing width of the painted thenar. Map
        // its outer contour onto a single smooth curve from cuff to knuckle.
        float p=max(u-15.0,0.0);
        float q=max(u-56.0,0.0);
        float edge=1.0+.958*max(14.0-u,0.0)+.36*max(u-14.0,0.0)
            +.0148*p*p+.28*max(u-50.0,0.0)-.104*q*q;
        float border=-26.0-.385*(u+16.0)-9.5*smoothstep(-19.0,15.0,u)
            -2.1*smoothstep(38.0,54.0,u)+3.5*smoothstep(53.0,71.0,u)
            -2.0*bell((u-23.0)/11.0)-1.8*bell((u+4.0)/9.0);
        float radial=mix(border+(center-edge)*width,-52.3-12.5*tip,smoothstep(54.0,67.0,u));
        vec2 thumb=vec2(1.012*u,radial);
        thumb+=vec2(1.75,-2.9)*smoothstep(77.,105.,u);
        thumb.y-=4.0*(1.0-contact)*tip;
        thumb.x-=14.0*fold*joint;
        thumb.y+=fold*(13.0*base+6.0*joint+5.0*tip);
        thumb+=offset*vec2(-.045*tip,1.0);
        thumb.y*=1.0-.39*HIP;
        thumb.y+=fold*(1.0-smoothstep(53.0,86.0,u))*16.0;
        return vec3(palm_root(thumb),.91);
    }
    if(id==35){
        vec2 hand=vec2(v.x,v.y*mix(0.97,0.933,smoothstep(0.0,65.0,v.x)));
        vec2 a=mix(glove(vec2(315.0,0.0)+v),palm_root(hand),smoothstep(-57.0,50.0,v.x));
        return vec3(a,1.0-0.053*HIP+0.055*P[0].y);
    }
    return finger(v,34-id);
}
void vertex(){
    int id=int(floor(UV.x*0.5));
    part=id;
    bool shadow=UV.y>1.5;
    UV-=vec2(2.0*float(id),shadow?2.0:0.0);
    bind_xy=VERTEX;
    vec3 a;
    if(id==0 || id==20){a=hair(VERTEX,id==20);}
    else if(id==1){a=rear_bow(VERTEX);}
    else if(id>=10 && id<=19){a=face(VERTEX,id);}
    else if(id==3 || id>=27){a=presenting_arm(VERTEX,id);}
    else if(id==4 || id>=21){a=holding_arm(VERTEX,id);}
    else if(id==6){
        a=vec3(bone(VERTEX-vec2(912.0,521.0),P[20]),1.0+0.14*sin(CLOCK*5.0+1.0)+0.24*bell((VERTEX.x-918.0+sin(6.0*CLOCK)*22.0)/6.0));
    }
    else{a=dress(VERTEX,id);}
    if(shadow){
        a.xy+=(id==6 || id==7 || id==8 || id>=30)?vec2(1.5,3.8):vec2(6.0,12.0);
    }
    VERTEX=a.xy;
    intensity=a.z;
}

// A fixed eyelid opening clips the moving painted iris and reflection.
// The right lid mirrors the left while the two pupils move together.
const vec2 SHEET = vec2(2304.0,3328.0);
vec4 eye_color(vec2 point, bool right_side){
    float level=clamp(log2(max(length(dFdx(point)),length(dFdy(point))))-0.17,0.0,2.0);
    vec2 p=vec2(right_side ? 1308.0-point.x : point.x,point.y);
    vec2 uv=p-vec2(424.0,382.0);
    if(uv.x<4.0 || uv.x>=188.0 || uv.y<4.0 || uv.y>=140.0){return vec4(0.0);}
    float blink=right_side?P[6].x:P[5].w;
    float f=round(3.0*clamp(JOY,0.0,1.0))*18.0+round(17.0*clamp(blink,0.0,1.0));
    vec2 loc=vec2(mod(f,12.0)*192.0,floor(f/12.0)*144.0)+uv;
    vec4 white=textureLod(expressions,loc/SHEET,level);
    vec4 ink=textureLod(expressions,(loc+vec2(0.0,864.0))/SHEET,level);
    vec2 delta=vec2(point.x-(right_side?773.0:535.0),point.y-465.0)/vec2(1.02,1.115);
    delta.y+=0.5+0.9*JOY;
    vec2 gaze=P[6].zw-P[2].yz*vec2(0.21,0.1);
    vec2 pupil=(delta-gaze*vec2(14.6,8.0))/(1.0+JOY*0.008);
    vec2 shine=(delta-gaze*vec2(12.3,6.0))/(1.0+JOY*0.008);
    vec2 space=vec2(126.0/105.0,148.0/123.0);
    vec4 iris=textureLod(expressions,(vec2(79.0,3247.0)+clamp(pupil*space,vec2(-62.0,-73.0),vec2(62.0,73.0)))/SHEET,level);
    vec4 gleam=textureLod(expressions,(vec2(319.0,3247.0)+clamp(shine*space,vec2(-62.0,-73.0),vec2(62.0,73.0)))/SHEET,level);
    vec3 rgb=mix(white.rgb,iris.rgb,iris.a);
    rgb=mix(rgb,gleam.rgb,gleam.a*(0.95+0.05*P[6].y));
    float a=ink.a+white.a*(1.0-ink.a);
    return vec4((ink.rgb*ink.a+rgb*white.a*(1.0-ink.a))/max(a,0.00001),a);
}
vec4 lip_color(vec2 point){
    float level=clamp(log2(max(length(dFdx(point)),length(dFdy(point))))-0.23,0.0,1.8);
    vec2 uv=point-vec2(577.0,581.0);
    if(uv.x<4.0 || uv.x>=156.0 || uv.y<4.0 || uv.y>=76.0){return vec4(0.0);}
    float r=round(4.0*clamp(P[5].z/0.8,0.0,1.0));
    float f=(round(3.0*clamp(JOY,0.0,1.0))*5.0+r)*12.0+round(11.0*clamp(P[5].y,0.0,1.0));
    return textureLod(expressions,(vec2(mod(f,14.0)*160.0,1728.0+floor(f/14.0)*80.0)+uv)/SHEET,level);
}
void fragment(){
    vec4 col;
    if(part==15 || part==17){col=eye_color(bind_xy,part==17);}
    else if(part==19){col=lip_color(bind_xy);}
    else{col=texture(TEXTURE,UV);}
    if(part>=28 && part<=35){
        // The cuff is one continuous sleeve. Suppress only the high contrast
        // creases around the wrist, keeping the outer ink and finger joints.
        float open_thumb=(1.0-smoothstep(.43,.76,P[25].x))*(1.0-smoothstep(.035,.44,HIP));
        if(part==30){
            // Soft blue fabric on the thumb pad and web. Keep the inked silhouette.
            float u=-bind_xy.y;
            float edge=smoothstep(.19,.385,col.b);
            float roll=bell((bind_xy.x-61.0)/12.0)*smoothstep(58.0,84.0,u);
            vec3 pad=mix(vec3(.198,.303,.76),vec3(.30,.40,.89),smoothstep(33.0,102.0,u));
            pad+=vec3(.06,.096,.09)*roll;
            col.rgb=mix(col.rgb,pad,edge*.69);
            col.rgb+=vec3(.034,.057,.079)*edge*bell((u-33.0)/21.0)*open_thumb;
        }
        if(part==35){
            col.a*=smoothstep(-59.0,-28.0,bind_xy.x);
            float cuff=(1.0-smoothstep(-5.0,48.0,bind_xy.x))
                *(1.0-smoothstep(27.0,36.0,abs(bind_xy.y)))
                *smoothstep(.21,.38,col.b);
            float lit=clamp(.49-.014*bind_xy.y+.0016*bind_xy.x,0.0,1.0);
            vec3 satin=mix(vec3(.062,.096,.34),vec3(.29,.39,.895),lit);
            satin+=vec3(.055,.029,.060)*bell((bind_xy.y+13.0)/16.0);
            col.rgb=mix(col.rgb,satin,cuff*.825);
            // The rim under the thumb is an internal join. Preserve the
            // outline when the thumb is hidden behind a folded hand.
            float overlap=smoothstep(-3.3,3.6,bind_xy.x)*(1.0-smoothstep(40.0,62.0,bind_xy.x));
            overlap*=1.0-smoothstep(-35.0,-20.0,bind_xy.y);
            vec3 web=mix(vec3(.19,.255,.675),vec3(.25,.344,.795),smoothstep(0.0,39.0,bind_xy.x));
            col.rgb=mix(col.rgb,web,overlap*open_thumb);
        }
        float knit=(part>=30 && part<=34)?0.86:(part==35?0.62:0.39);
        vec3 cloth=col.rgb*vec3(0.94,0.91,0.98);
        float highlight=smoothstep(0.36,0.98,cloth.g+cloth.r*.32);
        cloth=mix(cloth,vec3(.37,.465,.88),highlight*.84);
        col.rgb=mix(col.rgb,cloth,knit);
    }
    COLOR=vec4(min(vec3(1.0),col.rgb*intensity),col.a);
}
