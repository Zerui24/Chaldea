shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
uniform sampler2D frame: source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D words: source_color, filter_linear, repeat_disable;
uniform sampler2D relic: source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec2 sheet_position = vec2(0.);
uniform vec2 look;
uniform float rank = 2.;
uniform float seconds;
uniform float focus = .8;
const vec2 CARD = vec2(887.,1330.5);
const vec2 APERTURE = vec2(785.,1120.);
#include "res://ui/ritual/enamel.gdshaderinc"
void fragment() {
    vec4 col=illuminate(UV,frame);
    ALBEDO=mix(vec3(.105,.077,.14),col.rgb,col.a);
}
