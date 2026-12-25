shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform sampler2D emblem:source_color,filter_linear;
uniform float phase;
uniform float win;
void fragment(){
    vec3 c=texture(emblem,UV).rgb;
    vec2 q=UV*vec2(450.,769.);
    float blink=pow(.5+.5*sin(floor(q.x/9.)*1.93+q.y*.077+phase*11.),2.);
    float strip=pow(max(0.,1.-abs(q.x-.4*(q.y-290.)-mod(phase*266.+25.,760.)+164.)*.017),4.);
    float pink=smoothstep(.3,.84,c.r)*smoothstep(.38,.77,c.b);
    c+=vec3(.14,.33,.13)*pink*(blink+.6*win);
    c+=vec3(.23,.18,.25)*strip*(.34+.66*pink);
    ALBEDO=c;
}
