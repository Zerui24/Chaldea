shader_type canvas_item;
render_mode unshaded, blend_add;

// RGB stores tint × energy; alpha is normalized lifetime. Each cell is animated
// independently, including when several instances of the same attack overlap.
varying vec4 drive;
void vertex(){drive=COLOR;}
float grain(vec2 p){
    vec3 p3=fract(vec3(p.xyx)*.1031);
    p3+=dot(p3,p3.yzx+33.33);
    return fract((p3.x+p3.y)*p3.z);
}
void fragment(){
    vec2 px=UV/TEXTURE_PIXEL_SIZE;
    float col=floor(px.x/313.5);
    float y=px.y;
    float row=y<303.?0.:(y<598.?1.:(y<896.?2.:3.));
    float top=row==0.?4.:(row==1.?304.:(row==2.?599.:897.));
    float high=row==3.?303.:(row==1.?291.:295.);
    vec2 local=(px-vec2(4.+col*313.5,top))/vec2(305.,high);
    int cell=int(row*4.+col);
    vec2 p=local*2.-1.;
    float rad=length(p);
    // 24 time slices give the start, crest and trail their own silhouettes.
    float t=floor(clamp(drive.a,0.,1.)*24.+.5)/24.;
    float seed=grain(floor(local*51.));
    float start=rad;
    float away=1.-rad;
    float pulse=0.;
    if(cell==0){
        // The leading edge travels around the sword instead of revealing it all at once.
        start=local.y*.87+rad*.1;
        away=start;
    }else if(cell==1 || cell==2 || cell==12){
        start=local.x;
        away=local.x*.82+abs(p.y)*.18;
    }else if(cell==8){
        start=local.y;
        away=local.y;
        pulse=step(.3,t)*(1.-step(.45,t))*.34;
    }else if(cell==6 || cell==14){
        start=1.-local.y;
        away=start;
    }else if(cell==4 || cell==5 || cell==7 || cell==10){
        float theta=atan(p.y,p.x+.0001);
        start=.34*rad+.47*abs(sin(theta*1.5))+.19*seed;
        away=.58*rad+.33*seed;
    }
    float k=clamp(.09+start*.81+.10*seed,0.,1.);
    float appear=smoothstep(-.21,.08,t*3.48-k);
    float gone=smoothstep(-.045,.18,(t-.59)*2.52-(.05+.62*away+.30*seed));
    float peak=exp(-abs(t*3.48-k)*11.);
    float release=1.-smoothstep(.81,1.,t);
    vec3 ink=texture(TEXTURE,UV).rgb;
    ink*=appear*(1.-gone)*release*(1.+peak*.79+pulse);
    vec2 anchor=(SCREEN_UV-.5)*vec2(1152.,648.)+vec2(0.,7.);
    float near_player=smoothstep(.48,1.18,length(anchor/vec2(50.,78.)));
    COLOR=vec4(ink*drive.rgb*(.29+.71*near_player),1.);
}
