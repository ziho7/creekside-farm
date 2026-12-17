shader_type spatial;
render_mode cull_disabled;

uniform float roughness : hint_range(0.0, 1.0) = 0.86;

void vertex() {
	// glTF stores vertex paint in linear light. The Compatibility renderer shades in sRGB.
	if (OUTPUT_IS_SRGB) {
		vec3 paint = COLOR.rgb;
		COLOR.rgb = mix(12.92 * paint, 1.055 * pow(paint, vec3(1.0 / 2.4)) - 0.055,
				step(vec3(0.0031308), paint));
	}
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = roughness;
	SPECULAR = 0.22;
}
