shader_type canvas_item;
render_mode unshaded;

// All layers are on the same rigid plane. z-correct interpolation keeps the
// illustrated opening, enamel nameplate and facets aligned when dragged.
uniform sampler2D words : filter_linear, repeat_disable;
uniform sampler2D relic : filter_linear_mipmap, repeat_disable;
uniform vec2 sheet_position;
uniform vec2 tilt;
uniform vec2 look;
uniform float rank = 0.;
uniform float seconds = 0.;
uniform float focus = 0.;
uniform float appear = 1.;
varying vec3 perspective;
const vec2 CARD = vec2(887.,1330.5);
const vec2 APERTURE = vec2(785.,1120.);

void vertex() {
    vec2 u = UV - .5;
    vec2 p = u * CARD * (260./887.);
    vec2 co = cos(tilt);
    vec2 si = sin(tilt);
    vec3 world = vec3(co.y*p.x, co.x*p.y + si.x*si.y*p.x, si.x*p.y - co.x*si.y*p.x);
    float z = 1. - world.z / 1200.;
    perspective = vec3(UV,1.) / z;
    VERTEX = (887./260.) * world.xy / z;
}

#include "res://ui/ritual/enamel.gdshaderinc"
void fragment() {
    vec2 uv = perspective.xy / perspective.z;
    COLOR = illuminate(uv,TEXTURE);
    COLOR.a *= appear;
}
