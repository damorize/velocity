shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

// Fekete tuskörvonal a 3D térképre: ott rajzol, ahol a mélység hirtelen ugrik.

uniform sampler2D depth_picture : hint_depth_texture, filter_nearest;

float get_distance(vec2 uv, mat4 inverse_projection) {
	uv = clamp(uv, vec2(0.002), vec2(0.998));
	vec4 point = inverse_projection * vec4(uv * 2.0 - 1.0, texture(depth_picture, uv).r, 1.0);
	return -point.z / point.w;
}

void vertex() {
	// Az egész képernyőt lefedi.
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	// 1080 soros képen 1,6 képpont, más felbontáson arányosan.
	vec2 width = 1.6 * vec2(VIEWPORT_SIZE.y / VIEWPORT_SIZE.x, 1.0) / 1080.0;
	float here = get_distance(SCREEN_UV, INV_PROJECTION_MATRIX);
	float edge = 0.0;

	for (int i = 0; i < 4; i++) {
		float angle = float(i) * 0.785398;
		vec2 offset = vec2(cos(angle), sin(angle)) * width;
		float around = get_distance(SCREEN_UV + offset, INV_PROJECTION_MATRIX)
			+ get_distance(SCREEN_UV - offset, INV_PROJECTION_MATRIX);
		edge = max(edge, around - 2.0 * here);
	}

	ALBEDO = vec3(0.003, 0.0033, 0.0103);
	ALPHA = smoothstep(0.10, 0.17, edge);
}
