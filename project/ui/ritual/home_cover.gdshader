shader_type canvas_item;
render_mode unshaded;

// 沿用鉴赏卡背的浮雕法线和金属遮罩，小幅摆动时让烫金纹样随光变化。
uniform sampler2D relief : filter_linear_mipmap, repeat_disable;
uniform float seconds;
uniform vec2 tilt;
varying vec3 projection;

void vertex() {
    vec2 c=cos(tilt);
    vec2 s=sin(tilt);
    vec2 p=VERTEX*.25;
    vec3 q=vec3(c.y*p.x,c.x*p.y+s.x*s.y*p.x,s.x*p.y-c.x*s.y*p.x);
    float k=1.-q.z/980.;
    projection=vec3(UV,1.)/k;
    VERTEX=q.xy*4./k;
}

void fragment() {
    vec2 st=projection.xy/projection.z;
    vec4 layer=texture(relief,st);
    vec3 rgb=texture(TEXTURE,st).rgb;
    vec3 n=normalize(vec3(layer.xy*2.-1.,.78));
    vec3 lamp=normalize(vec3(.37*sin(.83*seconds)+tilt.y*2.,.32+.2*cos(seconds)-tilt.x*2.,1.));
    float metal=layer.a;
    float glaze=pow(max(0.,dot(n,lamp)),28.);
    float line=st.x+.6*st.y+.20*n.x-.11*n.y;
    float sweep=exp(-abs(line-(.8-1.26*cos(.93*seconds)))*11.);
    vec3 paint=rgb*(.78+.24*max(0.,dot(lamp,n)));
    paint+=vec3(1.,.87,.61)*glaze*(.042+.48*metal);
    paint+=mix(vec3(.58,.81,1.),vec3(1.,.91,.75),metal)*sweep*(.11+.43*metal);
    vec2 r=abs((st-.5)*vec2(256.,384.))-vec2(247.,375.)*.5+4.5;
    float edge=length(max(r,vec2(0.)))+min(max(r.x,r.y),0.)-9.;
    float mask=1.-smoothstep(-.92,.0,edge);
    COLOR=vec4(paint,mask);
}
