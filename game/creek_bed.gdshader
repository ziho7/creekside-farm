shader_type spatial;
render_mode cull_disabled;
#include "res://game/creek_light.gdshaderinc"

uniform sampler2D pigment : source_color, hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 tint : source_color = vec4(1.);
uniform float bed_sand = 0.;
uniform bool soil_bank = false;
varying vec3 position_world;

void vertex() { position_world = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz; }

void fragment() {
    vec2 p = position_world.xz;
    vec3 albedo = texture(pigment,UV).rgb * tint.rgb;
    float damp = 1.-smoothstep(-.15,-.022,position_world.y+.013*sin(p.x*18.+p.y*13.));
    float immersed = 1.-smoothstep(-.20,-.135,position_world.y);
    vec2 grain_uv = p*vec2(.32,.46);
    vec3 pigment_noise = texture(light_field,grain_uv).rgb;
    if (soil_bank) {
        // The turf overhang gives way to warm wet sand at the waterline.
        float lip = smoothstep(-.11,-.005,position_world.y+(pigment_noise.b-.5)*.038);
        albedo = mix(albedo,vec3(.62,.52,.34),.42);
        albedo = mix(albedo,vec3(.42,.54,.24),lip*.68);
    }
    albedo *= 1. + bed_sand*((pigment_noise.g-.5)*.41 + (texture(light_field,p*2.3).b-.5)*.13);
    albedo = mix(albedo,albedo*vec3(.64,.79,.79),damp*.77);
    albedo = mix(albedo,vec3(.31,.56,.51),immersed*.34);
    float lens = bed_light(p,TIME);
    ALBEDO = albedo + immersed*vec3(.30,.38,.24)*lens;
    ROUGHNESS = mix(.84,.42,damp);
    SPECULAR = mix(.18,.34,damp);
}
