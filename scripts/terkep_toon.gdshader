shader_type spatial;
render_mode ambient_light_disabled, cull_disabled, specular_disabled;

// A 3D térkép rajzfilmes festése: a modell saját színei, három fénylépcsővel.

// Mennyire világítson magától (kristályok, gyűrűk).
uniform float glow = 0.0;
// A világítás lassú lüktetése.
uniform float pulse = 0.0;
// Lassú úszás, a felhőkhöz.
uniform float sway = 0.0;

varying vec3 paint;

vec3 to_linear(vec3 c) {
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
}

void vertex() {
	paint = to_linear(COLOR.rgb);
	// Az átlátszóságban azt tároljuk, melyik felhő mikor mozdul.
	float phase = COLOR.a * TAU;
	VERTEX.x += sin(TIME * 0.35 + phase) * sway;
	VERTEX.y += sin(TIME * 0.6 + phase * 2.0) * sway * 0.35;
}

void fragment() {
	vec3 flat_normal = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	NORMAL = flat_normal.z < 0.0 ? -flat_normal : flat_normal;
	ALBEDO = paint;
	ROUGHNESS = 1.0;
	EMISSION = paint * glow * (1.0 + pulse * sin(TIME * 2.0));
}

void light() {
	float facing = dot(NORMAL, LIGHT);
	float tone = facing > 0.72 ? 1.12 : facing > 0.38 ? 0.82 : facing > 0.05 ? 0.6 : 0.42;
	tone = mix(min(tone, 0.46), tone, smoothstep(0.3, 0.6, ATTENUATION));
	DIFFUSE_LIGHT += mix(vec3(0.62, 0.6, 1.0), vec3(1.0), clamp(tone, 0.0, 1.0)) * tone;
}
