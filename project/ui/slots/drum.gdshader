shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform sampler2D strip:source_color,filter_linear,repeat_enable;
uniform sampler2D crystal:source_color,filter_linear;
uniform bool qp_mode=false;
uniform float blur = 0.;
uniform float shine = 0.;
uniform float line_up = 0.;
uniform float prize = 0.;
vec3 symbol(vec2 p){
    float h=fract(p.y)*6.;
    if(qp_mode && h<1.)return texture(crystal,vec2(p.x,h)).rgb;
    return texture(strip,p).rgb;
}
void fragment(){
    vec3 n=normalize(NORMAL);
    float v=clamp(n.y,-1.,1.);
    float a=abs(v);
    vec3 art=symbol(UV);
    if(blur>.001){
        vec2 offset=vec2(0.,blur*.004);
        for(int j=1;j<5;j++){
            art+=symbol(UV+offset*float(j));
            art+=symbol(UV-offset*float(j));
        }
        art*=1./9.;
    }
    float edge=smoothstep(.34,.5,abs(UV.x-.5));
    float shade=.98-.66*a*a-.21*edge;
    float top=pow(max(0.,1.-abs(v-.43)),14.);
    float bar=pow(max(0.,1.-abs(v+.32)),21.);
    vec3 col=mix(vec3(.32,.035,.21),art,shade);
    col+=vec3(.27,.24,.27)*top+vec3(.13,.08,.12)*bar;
    col+=vec3(.13,.075,.1)*shine;
    col+=vec3(.28,.13,.02)*line_up*(edge+.47*smoothstep(.26,.57,a));
    col=mix(col,vec3(.27,.075,.25),.44*prize*(1.-line_up));
    ALBEDO=col;
}
