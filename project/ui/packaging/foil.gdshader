shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform sampler2D print_tex: source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D relief_tex: filter_linear_mipmap_anisotropic, repeat_disable;
uniform float clock;
uniform float side = 1.0;
uniform float stack_depth = .09;
uniform bool strip;
uniform bool card;
uniform bool shaped;
uniform float front;
uniform float peel;
uniform float open;
uniform float lift;
varying float torn;
varying float pressure;
varying vec3 right_vec;
varying vec3 up_vec;
varying float mouth;

// 袋身与封条用同一条裂口线，两侧各有独立曲面。热封边的高度在边缘归零。
vec3 pouch(vec2 point){
    float u=point.x;
    float v=point.y;
    float x=2.*u-1.;
    float edge=1.-abs(x);
    float press=smoothstep(.012,.112,edge);
    float band=smoothstep(.061,.096,min(v,1.-v));
    float seam=(1.-smoothstep(.055,.10,min(v,1.-v)));
    float ridge=(.002+.002*sin(296.*u+sin(u*15.)))*seam;
    float folds=.003*sin(v*47.+sin(v*24.)*2.+x*8.)+.004*sin(91.*v+20.*abs(x));
    float pinch=.006*sin(38.*u+sin(v*12.+u*34.)*1.9)+.004*sin(66.*u-8.*v);
    // 袋身紧贴一张或十张牌的实际厚度。只有封口和折边产生微小起伏。
    float z=.004+band*(stack_depth+.008);
    float corner=(1.-smoothstep(.06,.28,edge))*(1.-smoothstep(.09,.20,min(v,1.-v)));
    z+=corner*.003*sin(abs(x)*56.+v*51.)+.0011*sin(10.*x+v*16.)*band;
    z+=folds*band*(1.-smoothstep(.03,.39,edge))+pinch*(1.-band)*5.*v*(1.-v)+ridge;
    float released=smoothstep(-.018,.24,front-u);
    float lip=exp(-max(0.,v-.16)*11.);
    float fly=strip?1.:0.;
    z+=released*lip*(.083*open+.012*sin(u*23.+clock*8.))*(1.-fly);
    z*=press*smoothstep(0.,.009,min(v,1.-v));
    z+=.003*smoothstep(.0,.012,edge);
    float ripple=sin(u*30.+v*13.+clock*10.)*.003*band*(1.-band);
    vec3 p=vec3(x*(.963+.003*sin(v*25.+x*3.)*band+seam*.012),3.28*(.5-v),side*z+ripple);
    if(strip){
        float len=max(0.,front-u);
        float a=peel*(1.-u)*1.36+released*(.33+len*2.6);
        float y=p.y-1.22;
        float r=p.z;
        p.z=r*cos(a)+y*sin(a)+released*(.11+.21*len)+peel*.4;
        p.y=1.22+y*cos(a)-r*sin(a)+released*(.17+.30*len)+peel*(.68+.5*(1.-u));
        p.x+=released*len*(.15+.42*peel)+peel*1.48;
    }else{
        p.y-=released*lip*(.036+.04*open+.02*side*open)*press;
        p.x-=released*lift*.04*(1.-v);
        p.z+=open*.007*sin(u*22.+v*17.)*lip*press;
    }
    return p;
}

void vertex(){
    right_vec=normalize((MODELVIEW_MATRIX*vec4(1.,0.,0.,0.)).xyz);
    up_vec=normalize((MODELVIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz);
    torn=0.;
    pressure=0.;
    mouth=0.;
    if(!card){
        VERTEX=pouch(UV);
        vec3 x=pouch(UV+vec2(.002,0.))-pouch(UV-vec2(.002,0.));
        vec3 y=pouch(UV-vec2(0.,.001))-pouch(UV+vec2(0.,.001));
        NORMAL=normalize(cross(x,y))*side;
        right_vec=normalize((MODELVIEW_MATRIX*vec4(x,0.)).xyz);
        up_vec=normalize((MODELVIEW_MATRIX*vec4(y,0.)).xyz);
        torn=UV2.x;
        pressure=UV2.y;
        mouth=smoothstep(-.018,.24,front-UV.x);
    }
}

void fragment(){
    vec2 st=UV;
    float gold_edge=0.;
    if(shaped){
        st=vec2(.5)+(st-.5)*vec2(1.04,1.022);
        vec2 corners=abs(UV-.5)*vec2(887.,1330.5)-vec2(389.5,611.25);
        gold_edge=54.-length(max(corners,vec2(0.)))-min(max(corners.x,corners.y),0.);
    }
    vec4 relief=texture(relief_tex,st);
    vec3 albedo=texture(print_tex,st).rgb;
    if(shaped && gold_edge<18.){
        albedo=vec3(.067,.052,.13)+vec3(.94,.78,.43)*(.65*exp(-abs(gold_edge-5.)*.26)+.76*exp(-abs(gold_edge-13.)*.58));
        relief=vec4(.5,.5,1.,.81);
    }
    vec3 n=normalize(NORMAL);
    bool inside=dot(n,VIEW)<0.;
    if(inside && card){ discard; }
    n=inside?-n:n;
    vec2 embossed=relief.xy*2.-1.;
    float metal=relief.a;
    if(inside && !card){
        albedo=vec3(.15,.16,.24)+.21*mouth*exp(-torn*17.);
        metal=.58;
        embossed=vec2(0.);
    }
    vec3 tangent=normalize(right_vec-n*dot(n,right_vec));
    vec3 vertical=normalize(cross(n,tangent))*sign(dot(cross(n,tangent),up_vec));
    n=normalize(n+(tangent*embossed.x+vertical*embossed.y)*(card?1.18:.76));
    vec3 r=reflect(-VIEW,n);
    vec3 lamp=normalize(vec3(.72*sin(3.96*clock+.34),.31+.35*sin(2.1*clock),1.));
    float fres=pow(1.-clamp(dot(VIEW,n),0.,1.),2.);
    float glare=pow(max(0.,dot(r,lamp)),54.);
    float rim=pow(max(0.,dot(r,normalize(vec3(-.68,.55,.59)))),32.);
    float edge=pow(max(0.,dot(r,normalize(vec3(.96,-.31,.20)))),20.);
    float scan=(UV.x+.46*UV.y)+.7*r.x+.22*r.y;
    float band=exp(-abs(scan-(1.5-1.26*cos(clock*3.5+.23)))*10.);
    float detail=exp(-abs(UV.x+.42*UV.y+dot(n,vec3(.24,.10,0.))-(clock-2.04)*1.93)*11.);
    vec3 prism=.62+.38*cos(vec3(.1,4.28,2.19)+6.*(r.x-r.y)+UV.y*6.-clock*2.);
    vec3 base=albedo*(.68+.28*max(0.,dot(n,lamp))+.07*metal);
    base+=vec3(1.,.84,.52)*rim*(.22+metal*.46)+vec3(.50,.72,1.)*edge*.44;
    base+=mix(vec3(.91,.91,1.),vec3(1.,.88,.65),metal)*glare*(.105+.57*metal);
    base+=prism*band*(.15+metal*.46)+fres*(prism*.21+.096);
    if(card){
        base+=detail*mix(prism,vec3(1.,.88,.64),.69)*(.065+metal*.64);
        base+=metal*.14*dot(n,normalize(vec3(-.8,.45,.12)));
    }else{
        float fold=exp(-abs(r.x+.61+r.y*.3)*12.)+exp(-abs(r.x-.63+.25*r.y)*14.);
        base+=fold*mix(prism,vec3(.86,.94,1.),.36)*(.13+.18*metal);
        float cut=mouth*(1.-smoothstep(.0007,.0048,torn));
        base=mix(base,vec3(1.,.96,.78),cut);
        base+=mouth*exp(-torn*36.)*vec3(.26,.20,.12)*open;
        base+=smoothstep(.86,.97,pressure)*vec3(.065,.046,.018);
    }
    ALBEDO=base;
}
