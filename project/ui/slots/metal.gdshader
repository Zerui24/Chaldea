shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform float phase = 0.;
uniform vec3 lamps = vec3(0.);
uniform float win = 0.;
varying vec3 local;
void vertex(){
    local=VERTEX;
}
void fragment(){
    vec3 n=normalize(NORMAL);
    vec3 v=normalize(VIEW);
    vec3 r=reflect(-v,n);
    float face=abs(dot(n,v));
    float rim=pow(1.-clamp(face,0.,1.),2.);
    vec3 tint=COLOR.rgb;
    float sheen=UV.x;
    vec3 col=tint*(.59+.40*max(.0,dot(n,normalize(vec3(-.4,.85,.9))))+.14*n.z);
    // Softbox strips and a rose-coloured reflection from below the cabinet.
    float band=pow(max(0.,1.-abs(r.y+.19*r.x-.62)),7.);
    float side=pow(max(0.,1.-abs(abs(r.x)-.77)),17.);
    float white=pow(max(0.,dot(r,normalize(vec3(-.3,.62,.73)))),22.);
    vec3 edge=vec3(1.,.24,.53)*max(0.,.3-r.y)*.29;
    float sweep=pow(max(0.,1.-abs((local.x-.25*local.y)/220.-mod(phase*.92+1.5,3.7)+1.85)),9.);
    col+=((.28*band+.27*side+.20*rim+.17*sweep+.53*white)*vec3(1.,.93,.82)+edge)*sheen;
    if(UV.y>.1){
        float bulb=sin(phase*13.+UV.y*1.8+1.8);
        float activeLamp=.49+.5*bulb;
        if(UV.y>=99.5){
            int idx=int(clamp(UV.y-100.+.05,0.,2.));
            activeLamp=lamps[idx];
        }
        float lit=max(activeLamp,win*.78);
        col=mix(tint*.50,tint*1.33,lit);
        col+=vec3(1.,.9,.69)*(.47*lit*pow(face,3.)+.65*white+.19*rim);
    }
    if(!OUTPUT_IS_SRGB){col=pow(max(col,vec3(0.)),vec3(2.2));}
    ALBEDO=col;
}
