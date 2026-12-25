shader_type spatial;
render_mode unshaded,cull_back,shadows_disabled;
uniform sampler2D print_tex:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform vec3 metal:source_color=vec3(1.0,.78,.35);
uniform bool reverse=false;
uniform bool missing=false;
uniform float seconds=0.;
uniform float clock=0.;
uniform vec2 look=vec2(0.);
float lightness(vec2 uv){
    return dot(texture(print_tex,uv).rgb,vec3(.29,.59,.12));
}
void fragment(){
    vec3 base=texture(print_tex,UV).rgb;
    if(missing)base=mix(vec3(.01,.023,.07),vec3(.13,.20,.34),UV.y);
    vec2 dir=vec2(NORMAL.x,-NORMAL.y);
    float t=reverse?clock:seconds;
    vec2 d=vec2(.001953,.001143);
    vec2 grad=vec2(lightness(UV+vec2(d.x,0.))-lightness(UV-vec2(d.x,0.)),
        lightness(UV+vec2(0.,d.y))-lightness(UV-vec2(0.,d.y)));
    vec2 b=min(UV,1.-UV)*vec2(1.,1.71);
    float border=1.-smoothstep(.004,.034,min(b.x,b.y));
    float mask=reverse?.88:clamp(.05+border+smoothstep(.838,.91,UV.y)*.64,0.,1.);
    vec2 h=dir+grad*mask*.33;
    float a=.71*UV.x+.48*UV.y+.46*h.x+.19*h.y-.62-.36*sin(t*.71);
    float strip=.36*exp(-48.*a*a)+.23*exp(-530.*a*a);
    float lobe=pow(max(0.,1.-length(h-vec2(.19,-.065))*.73),4.);
    vec3 prism=vec3(.75)+.24*cos(6.28318*(vec3(.0,.33,.67)+UV.x*.55+UV.y*.52+t*.039+dir.x*.55));
    vec3 reflection=mix(metal,prism,.41);
    float edge_light=clamp(dot(grad,normalize(vec2(.32,-.73)+dir*.35))*.58,-.3,.3)*mask;
    float rim=1.-smoothstep(.001,.006,min(b.x,b.y));
    vec3 lit=base*(.99-.19*dot(dir,dir)+edge_light)+reflection*(mask*(lobe*.17+strip)+strip*.052+rim*.20);
    ALBEDO=lit;
}
