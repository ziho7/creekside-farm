shader_type spatial;
render_mode cull_disabled;
varying vec2 plane_pos;
uniform vec4 meadow_low : source_color = vec4(0.43, 0.64, 0.33, 1.0);
uniform vec4 meadow_high : source_color = vec4(0.64, 0.77, 0.42, 1.0);
uniform vec4 path_low : source_color = vec4(0.73, 0.55, 0.355, 1.0);
uniform vec4 path_high : source_color = vec4(0.87, 0.73, 0.50, 1.0);
float hash(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float noise2(vec2 p) {
    vec2 i=floor(p), f=fract(p);
    f=f*f*(3.0-2.0*f);
    return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+vec2(1.,1.)),f.x),f.y);
}
float segment(vec2 p, vec2 a, vec2 b) {
    vec2 ab=b-a;
    return length(p-a-ab*clamp(dot(p-a,ab)/dot(ab,ab),0.0,1.0));
}
float tracks(vec2 p) {
    float d=segment(p,vec2(-6.,-2.15),vec2(-5.1,-1.41))-.50;
    d=min(d,segment(p,vec2(-5.1,-1.41),vec2(-3.4,-1.1))-.54);
    d=min(d,segment(p,vec2(-3.4,-1.1),vec2(2.1,-1.22))-.56);
    d=min(d,segment(p,vec2(2.1,-1.22),vec2(4.75,-1.13))-.54);
    d=min(d,segment(p,vec2(4.75,-1.13),vec2(6.12,-.71))-.54);
    d=min(d,segment(p,vec2(6.12,-.71),vec2(7.22,.20))-.52);
    d=min(d,segment(p,vec2(7.22,.20),vec2(8.3,.65))-.52);
    d=min(d,segment(p,vec2(-.52,-1.35),vec2(-.49,4.12))-.62);
    d=min(d,segment(p,vec2(-.49,4.12),vec2(-.20,5.5))-.62);
    d=min(d,segment(p,vec2(-.20,5.5),vec2(.56,7.40))-.55);
    d=min(d,segment(p,vec2(.56,7.40),vec2(.45,13.))-.53);
    d=min(d,segment(p,vec2(-7.26,4.54),vec2(4.8,4.47))-.37);
    d=min(d,segment(p,vec2(10.7,.69),vec2(12.55,.77))-.55);
    d=min(d,segment(p,vec2(12.55,.77),vec2(18.4,-.55))-.56);
    return d;
}
void vertex() {plane_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xz;}
void fragment() {
    vec2 p=plane_pos;
    float broad=noise2(p*.67);
    float tuft=noise2(p*vec2(3.8,5.6));
    float fleck=noise2(p*15.);
    float track=tracks(p)+(noise2(p*4.)-.5)*.21+(fleck-.5)*.08;
    float mix_path=1.0-smoothstep(-.18,.18,track);
    vec3 green=mix(meadow_low.rgb,meadow_high.rgb,clamp(broad*.68+tuft*.32,0.,1.));
    green*=.976+.055*fleck;
    vec3 earth=mix(path_low.rgb,path_high.rgb,clamp(.33+broad*.41+fleck*.22,0.,1.));
    ALBEDO=mix(green,earth,mix_path);
    SPECULAR=.16;
    ROUGHNESS=.95;
}
