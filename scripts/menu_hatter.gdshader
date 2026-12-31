shader_type canvas_item;

// Élő menüháttér: lassan úszó köd és pislákoló kristályok.
// A maszk piros csatornája a köd helye, a zöld a kristályoké;
// a karaktert mindkettő kihagyja.
uniform sampler2D mask : filter_linear;
uniform sampler2D mist_noise : repeat_enable, filter_linear;
uniform vec3 mist_color : source_color = vec3(0.66, 0.6, 0.96);
uniform float mist_strength : hint_range(0.0, 1.0) = 0.38;
uniform float mist_speed = 0.008;
uniform vec3 glow_color : source_color = vec3(0.2, 0.85, 1.0);
uniform float glow_strength : hint_range(0.0, 1.0) = 0.4;

void fragment() {
	vec4 color = texture(TEXTURE, UV);
	vec2 areas = texture(mask, UV).rg;

	// Két, eltérő sebességgel úszó réteg, hogy ne látszódjon az ismétlődés.
	float near = texture(mist_noise, UV * vec2(1.0, 1.4) + vec2(TIME * mist_speed, 0.0)).r;
	float far = texture(mist_noise, UV * vec2(0.6, 1.0) - vec2(TIME * mist_speed * 0.6, 0.3)).r;
	float mist = smoothstep(0.35, 0.8, (near + far) * 0.5);
	color.rgb = mix(color.rgb, mist_color, mist * areas.r * mist_strength);

	// Minden kristálycsoport a saját ütemében világít.
	float pulse = 0.5 + 0.5 * sin(TIME * 1.6 + UV.x * 9.0);
	color.rgb += glow_color * areas.g * pulse * glow_strength;

	COLOR = color;
}
