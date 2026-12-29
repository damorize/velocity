shader_type canvas_item;

// Világoskék, áttetsző szellem világos körvonallal, hogy a háttér előtt
// is jól látsszon. A sprite-nak csak az árnyalatai maradnak meg.
uniform vec4 tint : source_color = vec4(0.35, 0.9, 1.0, 0.7);
uniform vec4 outline : source_color = vec4(0.85, 1.0, 1.0, 0.9);
uniform float strength : hint_range(0.0, 1.0) = 0.6;

void fragment() {
	vec2 pixel = TEXTURE_PIXEL_SIZE;
	float around = texture(TEXTURE, UV + vec2(pixel.x, 0.0)).a;
	around = max(around, texture(TEXTURE, UV - vec2(pixel.x, 0.0)).a);
	around = max(around, texture(TEXTURE, UV + vec2(0.0, pixel.y)).a);
	around = max(around, texture(TEXTURE, UV - vec2(0.0, pixel.y)).a);

	if (COLOR.a < 0.1 && around > 0.5) {
		COLOR = outline;
	} else {
		COLOR.rgb = mix(COLOR.rgb, tint.rgb, strength);
		COLOR.a *= tint.a;
	}
}
