shader_type spatial;
render_mode cull_disabled;
uniform vec4 tint : source_color = vec4(1.0);
uniform float grain = 0.0;
varying vec3 local_p;
float noise_at(vec3 p) {
    return 0.5+0.18*sin(dot(p,vec3(8.1,6.3,4.7)))+0.18*sin(dot(p,vec3(-11.7,4.2,9.2)))+0.14*sin(dot(p,vec3(13.5,14.3,-8.9)));
}
void vertex() {local_p=VERTEX;}
void fragment() {
    vec3 p=local_p;
    float broad=noise_at(p*.79);
    float ink=noise_at(p*2.4);
    float line=sin(p.x*34.+p.z*8.+p.y*18.+3.*sin(p.z*2.1+p.x));
    float variation=(broad-.5)*.20+(ink-.5)*.070+grain*.048*line;
    ALBEDO=tint.rgb*(1.+variation);
    ROUGHNESS=.82;
    SPECULAR=.24;
}
