shader_type canvas_item;
render_mode unshaded;
varying float phase;
varying vec2 variation;

void vertex() {
    phase = COLOR.a;
    variation = COLOR.rg;
}

float grain(vec2 cell) {
    vec3 p = fract(vec3(cell.xyx) * vec3(0.1031, 0.1030, 0.0973));
    p += dot(p, p.yzx + 33.33);
    return fract((p.x + p.y) * p.z);
}

void fragment() {
    vec4 texel = texture(TEXTURE, UV);
    vec2 tile = floor(UV / (TEXTURE_PIXEL_SIZE * 3.0));
    float threshold = grain(tile);
    float age = clamp(phase, 0.0, 1.0);
    float edge = threshold - (age * 1.21 - 0.17);
    vec3 ash = mix(texel.rgb, vec3(1.0, 0.89, 0.69), 0.55 * max(0.0, 1.0 - age * 4.0));
    ash = mix(ash, vec3(0.74, 0.52, 0.47), age * 0.52);
    ash = mix(ash, vec3(1.0, 0.78, 0.5), (1.0 - smoothstep(0.0, 0.14, edge)) * 0.89);
    vec3 tint = variation.y < .22 ? vec3(1.3,.40,.19) : (variation.y < .5 ? vec3(.46,1.08,1.28) : vec3(1.24,1.,.5));
    if (variation.y < .8) ash = mix(ash, tint, min(.83, age*1.4));
    COLOR = variation.x < .5 ? vec4(1.,.983,.927,texel.a*phase) : vec4(ash, texel.a * step(0.0, edge) * (1.0 - age * age));
}
