uniform sampler2D engraving : filter_linear_mipmap, repeat_disable;

vec3 diffraction(float phase) {
    return .61 + .39*cos(6.2831853*(phase+vec3(.0,.333,.667)));
}

vec4 illuminate(vec2 uv,sampler2D frame_foil) {
    vec2 px = uv*CARD;
    // 顶边直接接名字栏，原框顶部的尖冠不参与采样。
    vec2 corner=abs(px-.5*CARD)-(.5*CARD-vec2(54.));
    float dist=54.-(length(max(vec2(0.),corner))+min(max(corner.x,corner.y),0.));
    float aa=max(.95,fwidth(dist));
    float shape=smoothstep(-aa*.4,aa*.65,dist);
    vec2 art_uv = (px - vec2(51.,118.)) / APERTURE;
    float sy;
    if(px.y<105.)sy=mix(186.,270.,px.y/105.);
    else if(px.y<1238.)sy=mix(270.,1602.,(px.y-105.)/1133.);
    else sy=1602.+(px.y-1238.)*2.09;
    vec4 enamel=texture(frame_foil,vec2(uv.x,sy/1774.));
    enamel.a*=step(sy,1774.);
    // 同一张半边雕纹镜像压印在正面、主菜单和鉴赏模型上。
    float inset=min(px.x,CARD.x-px.x);
    float etch=texture(engraving,vec2(inset/448.,uv.y)).a;
    float shift=look.x*.09-look.y*.06+seconds*.037;
    float foil_phase=uv.x*.67+uv.y*.53+.05*sin(uv.x*9.+uv.y*12.+shift*3.);
    vec3 opal=diffraction(foil_phase+shift);
    float facet_a=abs(fract((px.y+inset)*.0142)-.5);
    float facet_b=abs(fract((px.y-inset)*.0142)-.5);
    float step_cut=abs(facet_a-facet_b);
    float facet_light=(.54+.46*cos((uv.y*6.+uv.x*3.+shift)*6.2831853));
    vec3 backing=vec3(.103,.075,.239)+vec3(.12,.10,.19)*facet_light;
    backing+=opal*(.115+.27*step_cut+.07*facet_light);
    vec3 gild=mix(vec3(1.,.735,.44),vec3(.90,.98,1.),facet_light);
    vec3 inlay_ink=mix(gild,opal,.21);
    float groove=1.-smoothstep(1.2,3.6,abs(dist-22.));
    backing=mix(backing,inlay_ink,.60*groove);
    vec2 size=vec2(textureSize(relic,0));
    vec2 scale_fit=APERTURE/size;
    vec2 at=.5+(art_uv-.5)*scale_fit/min(scale_fit.x,scale_fit.y);
    // 原图完整等比居中。两侧的窄底衬用本张插图的低频颜色作延伸。
    vec4 art=texture(relic,clamp(at,vec2(.0),vec2(1.)));
    vec2 reflected=1.-abs(mod(at,2.)-1.);
    vec4 mat=textureLod(relic,reflected,3.6);
    float gap=max(max(-at.x,at.x-1.),max(-at.y,at.y-1.));
    // 彩釉折面接续画面两侧的颜色。金线与图像相接，正文保持原有明度。
    float linework=1.-smoothstep(.0009,.0046,abs(gap-.002));
    vec3 edge=mat.rgb*.57+backing*.74+opal*(.10+.18*step_cut);
    edge=mix(edge,inlay_ink,.90*linework);
    art.rgb=mix(art.rgb,edge,smoothstep(-.001,.002,gap));
    float inlay=step(48.,px.x)*step(px.x,839.)*step(112.,px.y)*step(px.y,1244.);
    vec3 paper=mix(backing,art.rgb,art.a);
    vec3 support=mix(backing,paper,inlay);
    float support_ink=etch*mix(.94,.77,inlay);
    vec3 col=mix(support,inlay_ink,support_ink);
    col=mix(col,enamel.rgb,enamel.a);
    float plate=step(15.,px.y)*step(px.y,104.)*step(50.,px.x)*step(px.x,837.);
    // 缩短两端装饰，给较长的卡名留足净空。
    float title_trim=plate*etch*(1.-smoothstep(128.,196.,inset));
    col=mix(col,gild,.84*title_trim);
    float opacity=shape;
    float metal=max(enamel.a,etch*.86);
    float prism = step(1.5,rank);
    float strength = .32+.27*rank;
    float cycle = seconds/7.2;
    float offset = look.x*.22-look.y*.075;
    float phase = fract(cycle*(1.+rank));
    float s = uv.x*.83+uv.y*.53;
    float d = abs(s+offset+.52-2.40*phase);
    float band = 1.-smoothstep(.0,.183,d);
    float line = 1.-smoothstep(.0,.032,d);
    float rim = 1.-smoothstep(.0,.015,abs(d-.066));
    vec3 tone = mix(vec3(.63,.80,1.),vec3(1.,.72,.28),step(.5,rank));
    vec3 hue = mix(tone,diffraction(s+uv.y+cycle+offset),prism);
    float facet = dot(enamel.rgb,vec3(.25,.6,.15));
    float track = .5+.5*cos(6.2831853*(1.51*uv.y+uv.x*.7-cycle*2.+offset));
    float glint = pow(track,9.)*strength;
    // Allow a little bounced light over the varnish, with most of the
    // energy confined to the faceted metal. Keep the lettering high-contrast.
    float varnish = inlay*(1.-enamel.a);
    vec3 light = strength*(band*.052+line*.018)*varnish*mix(vec3(1.),hue,.36);
    float gleam = (band*.48+line*.82+rim*.16)*strength;
    vec3 spec = mix(hue,vec3(1.),.65)*(gleam+glint*.34);
    vec3 fire = hue*(.10*prism+.21*glint)*(.48+focus);
    light += metal*(1.-plate*.83)*(spec+fire)*(.25+.98*facet);
    col = 1.-(1.-col)*(1.-clamp(light,vec3(0.),vec3(1.)));
    float label_y = (64.+(px.y-58.)*520./887.)/784.;
    vec4 text_color = texture(words,(sheet_position+vec2(uv.x,clamp(label_y,0.,1.)))*.5);
    col = mix(col,col*(1.-text_color.a)+text_color.rgb,plate);
    vec3 finish=mix(vec3(.76,.59,.34),hue,.65);
    float bevel=.42+.54*exp(-abs(dist-5.)*.31)+.35*exp(-abs(dist-13.)*.71);
    vec3 sides=finish*bevel+vec3(.38,.33,.28)*exp(-abs(dist-5.)*.4);
    col=mix(sides,col,smoothstep(13.-aa,14.+aa,dist));
    return vec4(col,opacity);
}
