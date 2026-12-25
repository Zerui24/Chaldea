shader_type canvas_item;
render_mode unshaded;
// 以战场为坐标，镜头移动、时停和倍速都与脚下地形同步。
uniform sampler2D ground : source_color, filter_nearest, repeat_disable;
uniform int scene;
uniform vec2 center;
uniform float age;
uniform vec4 dye : source_color;
uniform float scale_px;
uniform bool simple;

float hash(vec2 p) {
    vec3 v=fract(vec3(p.xyx)*vec3(.1031,.11369,.13787));
    v+=dot(v,v.yzx+19.19);
    return fract((v.x+v.y)*v.z);
}
float noise(vec2 p) {
    vec2 i=floor(p), f=fract(p);
    f=f*f*(3.-2.*f);
    return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),f.x),f.y);
}
float island(vec2 p) {
    // 两处内湾伸进起始镜头。远离岸线的地形不参与浪花运算。
    vec2 extent=vec2(996.,585.);
    float inlet=0.;
    if(p.y<0.) {
        float x=(p.x+436.)/307.;
        inlet=416.*exp(-x*x);
    } else {
        float x=(p.x-515.)/313.;
        inlet=390.*exp(-x*x);
    }
    extent.y-=inlet;
    extent.x-=72.*sin(p.y*.008+p.x*.002)*cos(p.y*.006)+76.;
    vec2 q=abs(p)-extent+203.;
    return length(max(q,vec2(0.)))+min(max(q.x,q.y),0.)-203.;
}
vec3 coast(vec2 p,vec3 base, float t) {
    float d=island(p);
    if(d < -151.)return base;
    float shore=(noise(p*.009)-.5)*81.+(noise(p*.030)-.5)*19.+(noise(p*.117)-.5)*6.;
    d+=shore;
    float flecks=hash(p);
    float pulse=sin(t*1.65+p.x*.014+1.7*noise(p*.015));
    float sea=d+pulse*9.+6.*sin(t*.96+p.y*.03);
    // 干沙、湿沙与回流的水痕。
    vec3 sand=mix(base,vec3(.87,.68,.43)+(.075*flecks-.033),.20*smoothstep(-116.,-46.,sea));
    sand=mix(sand,sand*vec3(.73,.82,.91)+vec3(.033,.018,.016),.74*smoothstep(-56.,-16.,sea));
    sand+=vec3(.27,.28,.23)*smoothstep(-45.,-36.,sea)*(1.-smoothstep(-36.,-33.,sea))*max(0.,pulse+flecks-.85);
    if(sea < -3.)return sand;
    vec2 current=p*vec2(.018,.047)+vec2(t*.28,-t*.48);
    float rip=noise(current)+.51*noise(2.27*current+vec2(-t*1.3,t*1.7));
    float shoal=1.-smoothstep(-20.,132.,max(abs(p.x)-1024.,abs(p.y)-608.)+12.*rip);
    float depth=smoothstep(-26.,310.,d+22.*rip)*(1.-.74*shoal);
    float s=smoothstep(0.,84.,sea);
    vec3 water=mix(vec3(.47,.81,.73),vec3(.033,.59,.67),s);
    water=mix(water,vec3(.025,.19,.39),depth);
    float patches=noise(p*.007+vec2(-t*.032,t*.053));
    water+=vec3(.046,.147,.169)*(patches*1.3+rip-.97);
    water+=vec3(.055,.138,.14)*(1.-smoothstep(.0,.06,abs(rip-.78)))*s;
    water=mix(sand,water,smoothstep(-5.,23.,sea)*.48+.50);
    float wave=fract((sea+13.*rip+22.*t)/74.);
    float crest=(smoothstep(.71,.98,wave)*.43+(1.-smoothstep(.01,.09,wave))*.56)
        *smoothstep(13.,35.,sea)*(1.-smoothstep(64.,180.,sea))*smoothstep(.37,.86,rip);
    float foam=1.-smoothstep(-1.,11.,abs(sea+flecks*4.-6.+rip*4.));
    foam+=.73*smoothstep(.67,1.,rip)*smoothstep(.51,.89,flecks)*(1.-smoothstep(8.,43.,sea));
    float flash=noise(current*vec2(1.8,2.6)-vec2(t,t*.2));
    float light=smoothstep(1.02,1.26,rip)*smoothstep(0.,85.,sea)*(.23+flecks*.25)*smoothstep(.2,.9,flash);
    water=mix(water,vec3(.12,.67,.69)+.09*(rip-.7),.32*depth*shoal);
    water=mix(water,vec3(.89,1.,.95),clamp(crest+foam+light,.0,1.));
    return mix(sand,water,smoothstep(-3.,1.,sea));
}
void fragment() {
    vec2 xy=floor((UV*vec2(1152.,648.)-center)/scale_px);
    vec2 world=xy*scale_px;
    // 收拢界外景物，屏幕在角落也覆盖到原画的城墙、门楼与天际。
    vec2 edge=max(vec2(0.),abs(world)-vec2(960.,597.));
    vec2 extra=max(abs(world)-vec2(752.,435.),vec2(.0));
    vec2 curve=vec2(.452,.208)*mix(extra*extra/256.,extra-64.,step(vec2(128.),extra));
    if(scene==3)curve=vec2(.0);
    vec2 coord=world-sign(world)*curve;
    vec2 uv=.5+coord/(scale_px*vec2(1536.,1024.));
    vec3 col=texture(ground,uv).rgb*dye.rgb;
    float t=age;
    float light=hash(xy);
    if(scene==3){
        col=coast(world,col,t);
    }else{
        // 不同场地的风、云影和反射只作用于地面，不改变敌人或伤害预警的颜色。
        float haze=noise(world*vec2(.0041,.005)+vec2(t*.067,-t*.042));
        if(scene==1 || scene==6) {
            float ray=sin(dot(world,vec2(.014,.008))+haze*2.5+.23*t)*.5+.5;
            col*=.9+.115*haze+.085*ray;
            if(scene==1 && !simple) {
                float leaves=noise(world*.041+vec2(sin(t*.82)*.25,cos(t*.8)*.19));
                float flutter=smoothstep(.58,.69,leaves*.37+haze*.63);
                col*=1.-.225*flutter;
                col+=vec3(.065,.049,.009)*smoothstep(.83,.96,ray)*leaves;
            }
        }else if(scene==2 || scene==5) {
            float wind=noise(world*vec2(.0028,.021)+vec2(t*.4,.0))*.86+haze*.14;
            col+=vec3(.086,.055,.024)*smoothstep(.66,.95,wind);
            col*=.94+.11*haze;
        }else if(scene==4) {
            float puddle=smoothstep(.63,.71,haze*.67+.33*noise(world*vec2(.019,.045)));
            float ripple=noise(world*vec2(.049,.22)+vec2(.0,t*.75));
            col=mix(col,col*vec3(.72,.84,.92)+vec3(.016,.05,.1),puddle*.79);
            col+=vec3(.16,.17,.21)*smoothstep(.78,.98,ripple)*puddle;
        }else if(scene==7) {
            float blaze=noise(world*vec2(.003,.012)+vec2(t*.13,0.));
            col*=.94+.12*blaze;
            col+=vec3(.098,.031,.004)*smoothstep(.54,.93,haze)*blaze;
        }else if(scene==8) {
            col+=vec3(.032,.022,.105)*smoothstep(.45,.89,haze);
            float r=length(world);
            float line=1.-smoothstep(.0,4.,abs(mod(r-t*39.,306.)-153.));
            col+=vec3(.19,.135,.29)*line*(.17+.5*haze);
        }
        float exterior=max(edge.x/610.,edge.y/326.);
        col=mix(col,vec3(.03,.025,.082),.78*smoothstep(.53,1.04,exterior));
    }
    col+=.019*(light-.5);
    COLOR=vec4(col,1.);
}
