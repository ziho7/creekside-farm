shader_type spatial;
render_mode cull_disabled;

uniform sampler2D sprigs : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 tint : source_color = vec4(1.0);

vec3 turn_about(vec3 v, vec3 axis, float angle) {
	float c = cos(angle);
	return v*c + cross(axis,v)*sin(angle) + axis*dot(axis,v)*(1.0-c);
}

void vertex() {
	// Tilt only grazing sprays, around the twig where each is actually attached.
	// The main camera also drives this in the shadow pass.
	vec3 view = normalize(inverse(mat3(MODEL_MATRIX)) * MAIN_CAM_INV_VIEW_MATRIX[2].xyz);
	vec3 facing = normalize(NORMAL);
	float angle = max(acos(clamp(dot(facing,view),-1.0,1.0)) - 0.68, 0.0);
	vec3 axis = cross(facing,view);
	if (angle > 0.0001 && dot(axis,axis) > 0.000001) {
		axis = normalize(axis);
		vec2 words = round(UV2 * 2048.0);
		float depth = mod(words.x,8.0) + 8.0*mod(words.y,16.0);
		vec3 root = vec3(floor(words.x/8.0)*4.0/255.0-2.0,
				floor(words.y/16.0)*2.2/127.0+1.25, depth*3.0/127.0-1.5);
		VERTEX = root + turn_about(VERTEX-root,axis,angle);
		NORMAL = turn_about(facing,axis,angle);
	}
}

void fragment() {
	vec4 petals = texture(sprigs, UV);
	ALBEDO = petals.rgb * tint.rgb;
	ALPHA = petals.a;
	ALPHA_SCISSOR_THRESHOLD = 0.42;
	ROUGHNESS = 0.86;
	SPECULAR = 0.16;
}
