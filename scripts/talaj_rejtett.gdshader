shader_type canvas_item;
// Nem rajzol semmit. A talaj rétegén van, mert a látható képet a talaj.gd
// rakja fölé. A szerkesztőben az ecset alatti csempe ettől még látszik.

void fragment() {
	discard;
}
