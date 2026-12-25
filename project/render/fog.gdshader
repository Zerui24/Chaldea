shader_type canvas_item;
render_mode unshaded;
uniform float age;
uniform float density;
uniform vec2 lantern;
float hash(vec2 p){
    vec3 p3=fract(vec3(p.xyx)*.1031);
    p3+=dot(p3,p3.yzx+33.33);
    return fract((p3.x+p3.y)*p3.z);
}
float haze(vec2 p){
    vec2 u=fract(p);
    u=u*u*(3.-2.*u);
    vec2 i=floor(p);
    return mix(mix(hash(i),hash(i+vec2(1.,0.)),u.x),
        mix(hash(i+vec2(0.,1.)),hash(i+vec2(1.)),u.x),u.y);
}
void fragment(){
    vec2 pos=UV*vec2(1152.,648.);
    vec2 p=pos*vec2(.006,.012);
    float v=haze(p+vec2(age*.41,.0))*.61+haze(p*2.2-vec2(age*.21,age*.35))*.29+haze(p*4.6+age*.13)*.10;
    float strength=smoothstep(112.,315.,length(pos-vec2(576.,324.))+61.*v);
    float l=smoothstep(57.,179.,distance(pos,lantern));
    vec3 colour=mix(vec3(.055,.066,.135),vec3(.47,.60,.69),v*v);
    COLOR=vec4(colour,density*strength*(.20+.8*l)*(.77+.21*v));
}
