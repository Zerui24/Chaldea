shader_type canvas_item;
render_mode unshaded;
uniform bool missing_reverse=false;
uniform float yaw=0.;
uniform float pitch=0.;
uniform float glint=-2.;
uniform float energy=0.;
uniform vec3 hue: source_color=vec3(1.,0.79,0.41);
varying vec3 uvq;
varying vec4 tint;
void vertex() {
    tint=COLOR;
    float a=sin(yaw),b=sin(pitch);
    float ca=max(0.007,abs(cos(yaw)));
    float z=(UV.x-.5)*a*0.35+(UV.y-.5)*b*0.44;
    float d=1./(1.-z);
    VERTEX=vec2(VERTEX.x*ca+VERTEX.y*a*b*.24,VERTEX.y*cos(pitch))*d;
    uvq=vec3(UV*d,d);
}
void fragment(){
    vec2 v=uvq.xy/uvq.z;
    vec4 ink=texture(TEXTURE,v);
    if(missing_reverse){
        vec2 p=abs(v-.5)*vec2(1.,1.71);
        float ring=1.-smoothstep(.002,.008,abs(length(p)-.285));
        float diamond=1.-smoothstep(.002,.009,abs(p.x+.52*p.y-.15));
        float edge=1.-smoothstep(.002,.01,abs(min(.5-p.x,.855-p.y)-.036));
        ink=vec4(mix(vec3(.02,.064,.164),hue,.64*max(edge,max(ring,diamond))),1.);
    }
    float light=v.x*.8+v.y*.49-glint;
    float sparkle=exp(-light*light*160.)*.44+exp(-light*light*21.)*.12;
    vec2 m=min(v,1.-v)*vec2(1.,1.71);
    float edge=1.-smoothstep(.003,.021,min(m.x,m.y));
    float ang=abs(sin(yaw));
    vec3 rim=mix(hue,vec3(1.),.46);
    vec3 shading=ink.rgb*(1.-.31*ang);
    shading+=sparkle*rim*(.8+.57*edge);
    shading+=edge*(.24*energy+.47*ang)*rim+rim*pow(ang,9.)*.38;
    COLOR=vec4(shading,ink.a)*tint;
}
