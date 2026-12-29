shader_type canvas_item;

// Világoskék, áttetsző szellem. Csak a sprite árnyalatai maradnak meg belőle.
uniform vec4 tint : source_color = vec4(0.45, 0.9, 1.0, 0.65);
uniform float strength : hint_range(0.0, 1.0) = 0.65;

void fragment() {
	COLOR.rgb = mix(COLOR.rgb, tint.rgb, strength);
	COLOR.a *= tint.a;
}
