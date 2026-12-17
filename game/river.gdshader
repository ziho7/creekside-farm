shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://game/creek_light.gdshaderinc"

uniform sampler2D stone_field : repeat_disable, filter_linear;
uniform vec4 shallows : source_color = vec4(.47,.82,.70,1.);
uniform vec4 current : source_color = vec4(.13,.62,.66,1.);
uniform vec4 pool : source_color = vec4(.075,.42,.51,1.);
uniform vec4 sky : source_color = vec4(.71,.87,.84,1.);
uniform vec4 foam : source_color = vec4(.87,.96,.84,1.);
varying vec2 world_xz;

void vertex() {
    world_xz = (MODEL_MATRIX * vec4(VERTEX,1.)).xz;
}

// A few short crests travel downstream intact between the faster, flickering waves.
float traveling_crest(vec2 stream, float t) {
    vec2 uv = stream*vec2(1.65,.94) - vec2(0.,.31*t);
    vec2 cell = floor(uv);
    float seed = fract(sin(dot(cell,vec2(17.13,62.37)))*1573.37);
    vec2 at = fract(uv) - vec2(.34+.30*fract(seed*8.71),.43+.14*seed);
    float half_length = .095+.063*seed;
    float arc = .050*sin(at.x*9.+seed*4.+.55*sin(t+seed)) + .23*at.x;
    float distance_to_line = length(vec2(max(abs(at.x)-half_length,0.)*.73, at.y-arc));
    float aa = clamp(fwidth(at.y),.006,.025);
    float mark = 1.-smoothstep(.007,.014+aa,distance_to_line);
    return mark * smoothstep(.52,.79,seed) * (.48+.34*cos(t*1.6+seed*12.));
}

void fragment() {
    vec2 p = world_xz;
    float t = TIME;
    float across = p.x - creek_bank(p.y);
    float shore = min(across, 2.52-across) - .075;
    vec3 field = texture(stone_field, (p-vec2(6.75,-24.))/vec2(5.,48.)).rgb;
    float stone = (field.r - .5)*1.6;
    float wake = field.g;
    float depth = field.b;
    // In stream coordinates the flow follows the bends, including both bridge approaches.
    vec2 stream = vec2(across, p.y);
    vec2 water_uv = stream*vec2(.34,.21) + vec2(.008,-.034)*t;
    float eddy = texture(light_field, water_uv).g;
    vec2 bend = vec2(sin(p.y*1.83-.57*t),cos(2.35*across+.65*t));
    float flutter = texture(light_field, water_uv*1.88+.052*bend).b;
    float phase = p.y*14.2 - t*2.35 + 2.25*sin(3.18*across+.53*t+.7*sin(p.y*1.46))
                  + 1.60*(flutter-.5) + 1.9*wake;
    float chop = sin(phase);
    float crossing = sin(8.6*p.y + 5.7*across - t*1.55 + 1.4*eddy);
    float crest = smoothstep(.83,.998,.76*chop+.24*crossing);
    float packets = smoothstep(.45,.80,flutter+.19*eddy);
    float glint = max(crest*packets*(.65+.55*wake),
                      traveling_crest(stream,t)*smoothstep(.04,.40,shore));
    vec3 base = mix(shallows.rgb, current.rgb, smoothstep(.0,.64,depth));
    base = mix(base,pool.rgb,depth*(.46+.38*eddy));
    base = mix(base,sky.rgb,.039+.10*smoothstep(.35,.84,eddy)*(.55+.45*chop));
    // Short curls touch the actual stone silhouettes, with a second broken line below each wake.
    float ripple = .018*sin(p.y*12.+t*1.7) + .013*sin(13.*p.x-1.5*t);
    float contact = 1.-smoothstep(.011,.054,abs(stone-.033-ripple));
    float shore_lace = (1.-smoothstep(.012,.066,abs(shore-.018-ripple))) *
                       smoothstep(.26,.82,eddy+.14*chop);
    float outer = .138 + .048*sin(2.8*p.y-1.15*t) + .032*flutter;
    float curl = (1.-smoothstep(.012,.041,abs(stone-outer-ripple))) *
                 smoothstep(.39,.82,flutter+.38*wake);
    float lace = max(contact*(.54+.40*flutter), max(.71*shore_lace,.63*curl));
    base += vec3(.055,.10,.085)*bed_light(p,t)*(1.-.55*depth);
    ALBEDO = mix(base,foam.rgb,clamp(lace+glint*.72,0.,.94));
    ALPHA = clamp(mix(.40,.79,depth) + lace*.43 + glint*.16, .36,.98);
    ROUGHNESS = .34+.12*eddy;
    SPECULAR = .32;
    NORMAL = normalize(NORMAL + VIEW_MATRIX[0].xyz*.026*cos(phase)*sin(across*6.+t*.7)
                       + VIEW_MATRIX[2].xyz*(.055*cos(phase)+.025*cos(8.6*p.y-t*1.55)));
}
