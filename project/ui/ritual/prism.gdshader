shader_type canvas_item;
render_mode unshaded;

uniform sampler2D words : filter_linear, repeat_disable;
uniform sampler2D crest : filter_linear_mipmap, repeat_disable;
uniform sampler2D halo : filter_linear, repeat_disable;
uniform sampler2D relic : filter_nearest, repeat_disable;
uniform vec2 sheet_position;
uniform vec2 icon_scale = vec2(1.0);
uniform float rank = 0.0;
uniform float seconds = 0.0;
uniform float focus = 0.0;
uniform float appear = 1.0;
uniform float reject = 0.0;
uniform float blocked = 0.0;
uniform float portrait = 0.0;
uniform vec2 look = vec2(0.0);
uniform vec2 tilt = vec2(0.0);
varying vec3 perspective;

// Fit a real tilted plane to the ordinary 2D UI. Interpolate u/z, v/z, 1/z
// so artwork, lettering and filigree do not slide across the diagonal.
void vertex() {
    vec2 p = VERTEX * .5;
    vec2 co = cos(tilt);
    vec2 si = sin(tilt);
    vec3 world = vec3(co.y*p.x,co.x*p.y+si.x*si.y*p.x,si.x*p.y-co.x*si.y*p.x);
    float z = 1.0 - world.z / 945.0;
    perspective = vec3(UV,1.0) / z;
    VERTEX = 2.0 * world.xy / z;
}

vec3 spectrum(float t) {
    return .61+.39*cos(6.283185*(t+vec3(0.0,.34,.67)));
}
vec3 shine(vec3 bg, vec3 light) {
    return 1.0 - (1.0-bg)*(1.0-clamp(light,vec3(0.0),vec3(1.0)));
}
vec2 spin(vec2 d, float a) {
    vec2 sc=vec2(sin(a),cos(a));
    return vec2(d.x*sc.y-d.y*sc.x,d.x*sc.x+d.y*sc.y);
}
void fragment() {
    vec2 tc = perspective.xy/perspective.z;
    vec2 px = tc*vec2(308.,456.)-vec2(24.,32.);
    vec2 uv = px/vec2(260.,392.);
    vec4 base = texture(TEXTURE,tc);
    float gold = step(.5,rank);
    float rainbow = step(1.5,rank);
    vec3 lamp = mix(mix(vec3(.94,.38,.26),vec3(1.,.59,.17),gold),vec3(.61,.39,1.),rainbow);
    lamp = mix(lamp,vec3(1.,.17,.20),reject);
    float wave = .5+.5*sin(seconds*2.45);
    float fog = texture(halo,tc).a;
    float aura = (gold*(.59+.18*wave) + focus*.69 + (1.-appear)*.65)*fog;
    vec3 rim = lamp + vec3(.46,.27,.09)*rainbow*smoothstep(.15,.45,fog);
    float sh = texture(halo,tc-vec2(0.,.022)).a;
    float outer = min(.97,aura+sh*(.55+.27*focus));
    vec3 col = base.rgb;
    float on_icon = 0.0;
    if (base.a>.015) {
        vec2 d = px-vec2(130.,138.);
        float dist = length(d);
        float tint = 1.-smoothstep(0.,117.,dist);
        float paper = .57*uv.x+.43*uv.y;
        float shift = .5+.5*cos(seconds*mix(.61,.87,rainbow));
        float folded = smoothstep(.463,.468,paper)*(1.-smoothstep(.47,.59,paper));
        vec3 print_color = mix(vec3(.3,.43,.94),vec3(1.,.53,.11),gold);
        print_color = mix(print_color,spectrum(paper*1.6+shift*.94),rainbow);
        float ink = .026+.16*gold+.025*rainbow+.066*folded;
        ink *= .26+.74*pow(abs(sin(5.55*paper-2.66*shift)),2.);
        col = shine(col,print_color*ink+vec3(.06)*folded);
        col = shine(col,(lamp*.36+rainbow*vec3(.0,.4,.5))*tint);
        if (dist < 114.0 && portrait < .5) {
            float ang = seconds*mix(6.283185/60.,6.283185/31.,gold);
            ang += seconds*.122*rainbow;
            vec2 circle = .5+spin(d,-ang)/164.;
            float stamp = texture(crest,circle).a;
            vec3 seal = mix(vec3(1.,.74,.36),vec3(1.,.93,.66),gold);
            if (rainbow>.5) {
                float spoke = max(0.,cos(atan(d.y,d.x)*18.+seconds*5.14));
                float rays = pow(spoke,5.)*(1.-smoothstep(30.,111.,dist));
                col = shine(col,vec3(.96,.73,.42)*rays*.65+vec3(.19,.58,.91)*tint+.07*vec3(1.,.72,.32)*sin(seconds*3.+dist*.1)*tint);
            }
            col = mix(col,seal,stamp*(.59+.20*gold+.19*rainbow));
            float offset = gold*3.0*sin(seconds*1.91);
            vec2 icon_uv = .5+(d-vec2(0.,offset)-look*vec2(9.,7.))/((101.4+10.4*gold)*icon_scale);
            if (all(greaterThan(icon_uv,vec2(0.))) && all(lessThan(icon_uv,vec2(1.)))) {
                vec4 icon=texture(relic,icon_uv);
                on_icon=icon.a;
                col=mix(col,icon.rgb,icon.a);
            }
        }
        if (portrait > .5) {
            vec2 realSize = icon_scale / vec2(260.,392.);
            vec2 cardUV = (uv-.5) * min(realSize.x,realSize.y)/realSize+.5;
            vec4 art = texture(relic,cardUV);
            float inset=min(min(uv.x,1.-uv.x),min(uv.y,1.-uv.y));
            float mask=smoothstep(.044,.063,inset)*smoothstep(.045,.10,uv.y)*(1.-smoothstep(.87,.94,uv.y));
            col=mix(col,art.rgb,mask*art.a);
            on_icon=0.;
        }
        // The iridescent reflection follows the light, not the card surface.
        vec2 spot=uv-(.5+.49*look);
        float lit=1.-smoothstep(.0,.63,length(spot*vec2(1.,1.48)));
        float sun=paper+.215*look.x+.17*look.y;
        float foil=pow(.5+.5*sin(16.*sun+1.3),2.);
        vec3 glass = spectrum(1.98*sun+.07);
        float reading=(1.-.62*smoothstep(.50,.56,uv.y))*(1.-.68*on_icon);
        col=shine(col,focus*reading*(glass*(.09+.27*foil)+vec3(.43,.49,.55)*lit*lit));
        float cycle = fract(seconds/mix(3.4,2.7,rainbow)+.05);
        float sweep = .55*uv.x+.45*uv.y-(-.35+1.72*smoothstep(.02,.60,cycle));
        float polish=exp(-abs(sweep)*20.)*.55+.22*exp(-abs(sweep)*6.);
        col=shine(col,vec3(1.,.88,.68)*polish*gold*reading);
        // Text is a cached transparent viewport. Its colour is premultiplied.
        if (all(greaterThan(uv,vec2(0.))) && all(lessThan(uv,vec2(1.)))) {
            vec4 type_layer = texture(words,.5*(sheet_position+uv));
            col=col*(1.-type_layer.a)+type_layer.rgb;
        }
        col=shine(col,vec3(1.,.08,.09)*reject*(.13+.21*focus));
        col=mix(col,vec3(dot(col,vec3(.299,.587,.114)))*.63,.81*blocked);
    }
    float a=base.a+(1.-base.a)*outer;
    vec3 rgb=(col*base.a + rim*aura*(1.-base.a))/max(.001,a);
    COLOR=vec4(rgb,a*appear);
}
