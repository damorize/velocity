extends SceneTree
# A 3D terkep modelljeinek es jelenetenek elkeszitoje. Csak uj tajhoz kell ujra futtatni:
#   godot --headless --path <projekt> --script menu_terv/terkep_keszito.gd
# FIGYELEM: felulirja a Scenes/terkep.tscn es Scenes/terkep_pont.tscn jelenetet!
const DIR = "res://assets/terkep/"
var R = RandomNumberGenerator.new(); var N1 = FastNoiseLite.new(); var N2 = FastNoiseLite.new()
var V = PackedVector3Array(); var C = PackedColorArray(); var phase = 0.0
var scene: Node3D; var land_root: Node3D; var glows: Node3D; var mats = {}
func mat(name, glow = 0.0, pulse = 0.0, sway = 0.0):
	var m = ShaderMaterial.new(); m.shader = load("res://scripts/terkep_toon.gdshader")
	m.set_shader_parameter("glow", glow); m.set_shader_parameter("pulse", pulse); m.set_shader_parameter("sway", sway)
	ResourceSaver.save(m, DIR + name + ".tres"); m.take_over_path(DIR + name + ".tres"); mats[name] = m
func mesh(name, origin = Vector3.ZERO) -> ArrayMesh:
	for i in V.size(): V[i] -= origin
	var a = []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = V; a[Mesh.ARRAY_COLOR] = C; var m = ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	V = PackedVector3Array(); C = PackedColorArray(); phase = 0.0; var p = DIR + name.to_snake_case() + ".res"; ResourceSaver.save(m, p, ResourceSaver.FLAG_COMPRESS); m.take_over_path(p); return m
func node(parent, name, m, material, origin = Vector3.ZERO, shadow = true) -> MeshInstance3D:
	var i = MeshInstance3D.new(); i.name = name; i.mesh = m; i.material_override = mats[material] if material is String else material; i.cast_shadow = 1 if shadow else 0; i.position = origin; parent.add_child(i); return i
func part(name, origin, material = "taj", shadow = true): node(land_root, name, mesh(name, origin), material, origin, shadow)
var glow_mats = {}
func halo(p: Vector3, r, k: Color, flat = false, a = .7, parent = null):
	var key = str(k, flat, a)
	if not glow_mats.has(key):
		var g = Gradient.new(); g.set_color(0, Color(k, a)); g.set_color(1, Color(k, 0)); g.add_point(.45, Color(k, a * .35)); var t = GradientTexture2D.new(); t.gradient = g; t.fill = 1; t.fill_from = Vector2(.5, .5); t.fill_to = Vector2(1, .5); t.width = 128; t.height = 128
		var m = StandardMaterial3D.new(); m.shading_mode = 0; m.transparency = 1; m.blend_mode = 1; m.albedo_texture = t; m.no_depth_test = not flat; m.billboard_mode = 0 if flat else 1; m.render_priority = 5; glow_mats[key] = m
	var q = QuadMesh.new(); q.size = Vector2(r, r) * 2; var i = node(glows if parent == null else parent, "Feny", q, glow_mats[key], p, false)
	if flat: i.rotation.x = -PI / 2
func col(h) -> Color: return Color(h)
func tri(a, b, c, k): V.append_array([a, b, c]); k.a = phase; C.append_array([k, k, k])
func quad(a, b, c, d, k): tri(a, b, c, k); tri(a, c, d, k)
# rings: [[y, radius], ...] around p
func lathe(p: Vector3, rings, n, k: Array, rot = 0.0, jit = 0.0, lean = Vector3.ZERO):
	var pts = []
	for r in rings:
		var row = []; for i in n: var a = rot + i * TAU / n; var q = r[1] * (1.0 + R.randf_range(-jit, jit)); row.append(p + lean * r[0] + Vector3(cos(a) * q, r[0], sin(a) * q))
		pts.append(row)
	for j in rings.size() - 1: for i in n: quad(pts[j][i], pts[j][(i + 1) % n], pts[j + 1][(i + 1) % n], pts[j + 1][i], k[min(j, k.size() - 1)])
	for i in range(1, n - 1): tri(pts[-1][0], pts[-1][i], pts[-1][i + 1], k[-1])
func box(p: Vector3, s: Vector3, k, yaw = 0.0, roll = 0.0):
	var b = Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, roll); var c = []
	for i in 8: c.append(p + b * Vector3((-.5 if i & 1 == 0 else .5) * s.x, (0.0 if i & 2 == 0 else 1.0) * s.y, (-.5 if i & 4 == 0 else .5) * s.z))
	for f in [[0, 1, 3, 2], [4, 5, 7, 6], [0, 1, 5, 4], [2, 3, 7, 6], [0, 2, 6, 4], [1, 3, 7, 5]]: quad(c[f[0]], c[f[1]], c[f[2]], c[f[3]], k)
# ---- the land
const SPOTS = {"tut": Vector2(-6.3, 1.9), "l1": Vector2(-1.7, .9), "l2": Vector2(3.4, 1.15), "l3": Vector2(7.0, -1.6)}
const ROUTE = [Vector2(-6.3, 1.9), Vector2(-5.0, 2.7), Vector2(-3.4, 2.3), Vector2(-1.7, .9), Vector2(-.2, 1.5), Vector2(1.6, 2.3), Vector2(3.4, 1.15), Vector2(5.2, 1.5), Vector2(6.6, .3), Vector2(7.0, -1.6)]
func land(x, z) -> float: # >0 on land
	var a = 1.0 - Vector2((x + 2.6) / 6.6, z / 4.5).length(); var b = 1.0 - Vector2((x - 4.6) / 4.6, (z + .4) / 4.2).length()
	return maxf(a, b) + N1.get_noise_2d(x * 9, z * 9) * .22
func height(x, z) -> float:
	var m = land(x, z); if m <= 0: return -4.0 + m * 6.0
	var h = .55 + .25 * N2.get_noise_2d(x * 7, z * 7)
	var pk = [[Vector2(3.3, -1.9), 2.9, 3.6], [Vector2(5.5, -2.4), 2.0, 2.3], [Vector2(1.5, -2.7), 1.8, 1.7], [Vector2(-3.2, -2.5), 1.9, .9], [Vector2(-6.4, -1.0), 1.7, .7]]
	for q in pk: var d = 1.0 - q[0].distance_to(Vector2(x, z)) / q[1]; if d > 0: h += q[2] * pow(d, 1.15) * (1.0 + .5 * N2.get_noise_2d(x * 23, z * 23))
	for k in SPOTS: var d = SPOTS[k].distance_to(Vector2(x, z)); h = lerpf(.58, h, smoothstep(.65, 1.35, d))
	for i in ROUTE.size() - 1: var c = Geometry2D.get_closest_point_to_segment(Vector2(x, z), ROUTE[i], ROUTE[i + 1]); h = lerpf(.58, h, smoothstep(.42, .95, c.distance_to(Vector2(x, z))))
	return h
func ground(x, z) -> float: return height(x, z)
func terrain():
	var st = .27; var nx = 82; var nz = 50; var g = []
	for j in range(nz): g.append([])
	R.seed = 4
	for j in nz: for i in nx: var x = -11.0 + i * st + (st * .5 if j % 2 else 0.0) + R.randf_range(-.06, .06); var z = -6.6 + j * st + R.randf_range(-.06, .06); g[j].append(Vector3(x, height(x, z), z))
	for j in nz - 1: for i in nx - 1:
		var a = g[j][i]; var b = g[j][i + 1]; var c = g[j + 1][i]; var d = g[j + 1][i + 1]
		for t in ([[a, b, c], [b, d, c]] if j % 2 == 0 else [[a, b, d], [a, d, c]]): face(t[0], t[1], t[2])
func face(a, b, c):
	var m = (a + b + c) / 3; if minf(a.y, minf(b.y, c.y)) < -8: return
	var n = (b - a).cross(c - a).normalized(); var up = absf(n.y); var j = R.randf_range(-.025, .025); var k: Color
	var cave = smoothstep(.2, 1.6, m.x + N2.get_noise_2d(m.x * 12, m.z * 12) * 2.5)
	var lo = minf(a.y, minf(b.y, c.y))
	if lo < .1:
		k = col("6b4a68") if m.y > -.9 else col("4b365f")
		if cave > .5: k = col("4c5596") if m.y > -.9 else col("373d74")
	elif m.y > 2.7 and up > .35: k = col("dfe4ff")
	elif m.y > 1.35 or up < .55: k = col("6872b8") if cave > .4 else col("7a5a86")
	else: k = col("2f9f86").lerp(col("46c79b"), clampf(N1.get_noise_2d(m.x * 20, m.z * 20) + .5, 0, 1)); if cave > .5: k = col("565fa8").lerp(col("7c86cf"), clampf(N1.get_noise_2d(m.x * 20, m.z * 20) + .5, 0, 1))
	tri(a, b, c, k.lightened(j) if j > 0 else k.darkened(-j))
func at(x, z) -> Vector3: return Vector3(x, ground(x, z), z)
func pine(p, s):
	var g = [col("1f8a7c"), col("23806f"), col("2f9f86")][R.randi() % 3]; lathe(p - Vector3(0, .1, 0), [[0, .07 * s], [.3 * s, .06 * s]], 5, [col("4b365f")])
	var r = R.randf() * 6; for q in [[.22, .34, .42], [.45, .27, .38], [.68, .19, .36]]: lathe(p + Vector3(0, q[0] * s, 0), [[0, q[1] * s], [q[2] * s, .005]], 7, [g], r, .06)
func rock(p, s, k): lathe(p - Vector3(0, .08, 0), [[0, s], [s * .7, s * .85], [s * 1.15, s * .4]], 6, [k, k, k.lightened(.1)], R.randf() * 6, .18)
func crystal(p, h, r, lean = Vector3.ZERO, k = "2ab2ee"): lathe(p - Vector3(0, .1, 0), [[0, r * .75], [h * .7, r], [h, .01]], 6, [col(k), col("8cf0ff")], R.randf() * 6, 0, lean)
func tower(p, r, h, roof = true):
	var a = col("6a5fbd"); var b = col("8579d6"); lathe(p - Vector3(0, .2, 0), [[0, r * 1.1], [h, r], [h, r * 1.25], [h + .13, r * 1.25]], 8, [a, b, b])
	if roof: lathe(p + Vector3(0, h - .07, 0), [[0, r * 1.15], [r * 3.4, .005]], 8, [col("3e2f7e")])
	else: for i in 4: var g = i * TAU / 4 + .4; box(p + Vector3(cos(g) * r, h - .07, sin(g) * r), Vector3(.1, .13, .1), b, -g)
func land_parts():
	# forest
	var pts = []
	for t in 2600:
		var x = R.randf_range(-9, 2.2); var z = R.randf_range(-4.5, 4.4); var p = Vector2(x, z); if land(x, z) < .1 or height(x, z) > 1.25: continue
		var ok = N2.get_noise_2d(x * 14 + 90, z * 14) > -.12; for q in pts: if q.distance_to(p) < .36: ok = false; break
		for k in SPOTS: if SPOTS[k].distance_to(p) < 1.05 or (SPOTS[k] + Vector2(0, .9)).distance_to(p) < .8: ok = false
		if p.distance_to(Vector2(-2.0, -.75)) < 1.25 or p.distance_to(Vector2(-6.4, 1.3)) < 1.25: ok = false
		for i in ROUTE.size() - 1: if Geometry2D.get_closest_point_to_segment(p, ROUTE[i], ROUTE[i + 1]).distance_to(p) < .48: ok = false
		if ok: pts.append(p); pine(at(x, z), R.randf_range(.8, 1.25))
	part("Erdo", Vector3.ZERO)
	# castle ruin behind level 1
	var c = at(-2.0, -.75); c.y -= .05; tower(c + Vector3(0, 0, -.2), .3, 1.5); tower(c + Vector3(.75, 0, .1), .2, .95); tower(c + Vector3(-.75, 0, .15), .22, .7, false)
	box(c + Vector3(.38, -.2, 0), Vector3(.6, .75, .14), col("6a5fbd")); box(c + Vector3(-.4, -.2, .05), Vector3(.6, .6, .14), col("6a5fbd")); for i in 3: box(c + Vector3(.18 + i * .2, .55, 0), Vector3(.1, .1, .16), col("8579d6"))
	box(c + Vector3(0, .75, .1), Vector3(.13, .28, .05), col("ffe08a")); box(c + Vector3(-.4, -.15, .13), Vector3(.2, .34, .04), col("1d1530"))
	part("Kastely", at(-2.0, -.75))
	for q in [[-3.3, .35], [-.4, .1], [-.6, -.9]]: rock(at(q[0], q[1]), .15, col("7a5a86"))
	part("Kovek", Vector3.ZERO)
	# tutorial camp: sign, fence, tent, fire
	var s = at(-7.25, 1.5); box(s, Vector3(.07, .62, .07), col("5e3f5c")); box(s + Vector3(.05, .38, .05), Vector3(.52, .2, .06), col("a57a92"), .1)
	for i in 5: box(at(-7.1 + i * .3, 2.95), Vector3(.06, .3, .06), col("7d5870")); if i < 4: box(at(-6.95 + i * .3, 2.95) + Vector3(0, .15, 0), Vector3(.3, .05, .04), col("a57a92"))
	var t = at(-6.2, .7); var w = .42; var tc = col("2ab2ee"); var a = t + Vector3(-.1, 0, -.45); var b = t + Vector3(.1, 0, .5)
	for e in [-1, 1]: quad(a + Vector3(w * e, 0, 0), b + Vector3(w * e, 0, 0), b + Vector3(0, .7, 0), a + Vector3(0, .7, 0), tc if e > 0 else col("1b6fb8"))
	for e in [a, b]: tri(e + Vector3(w, 0, 0), e - Vector3(w, 0, 0), e + Vector3(0, .7, 0), col("8cf0ff"))
	tri(b + Vector3(.17, 0, .02), b + Vector3(-.17, 0, .02), b + Vector3(0, .5, .02), col("1d1530"))
	part("Tabor", at(-6.6, 2.0))
	# cave mouth behind level 2
	var m = Vector3(3.4, .5, .42); var arch = []; for i in 9: var g = PI * i / 8; arch.append(m + Vector3(cos(g) * .66, sin(g) * 1.15, 0))
	for i in 8: var e = arch[i]; var f = arch[i + 1]; var o1 = m + (e - m) * 1.38; var o2 = m + (f - m) * 1.38; var k = col("7c86cf") if i % 2 else col("a5aef0"); var fz = Vector3(0, 0, .28); quad(e + fz, f + fz, o2 + fz, o1 + fz, k); quad(o1 + fz, o2 + fz, o2 - fz * 3, o1 - fz * 3, k); quad(e + fz, f + fz, f - fz, e - fz, col("373d74"))
	for i in range(1, 8): tri(arch[0] + Vector3(0, 0, .2), arch[i] + Vector3(0, 0, .2), arch[i + 1] + Vector3(0, 0, .2), col("0a0b1a"))
	part("Barlang", m)
	for q in [[5.6, .5, .2], [2.0, .9, .22], [4.7, 2.3, .16], [6.9, 1.2, .18], [2.7, 2.9, .2], [5.8, 2.2, .24], [8.2, -.4, .2], [1.1, -.9, .2]]: rock(at(q[0], q[1]), q[2], col("565fa8"))
	part("BarlangKovek", Vector3.ZERO)
	# crystals
	for q in [[2.25, .55, .8], [4.5, .5, .95], [4.85, .75, .5], [2.0, .3, .45], [4.4, 2.6, .4], [6.1, -.9, .6], [1.0, 1.1, .35], [7.9, .7, .45]]:
		var p = at(q[0], q[1]); crystal(p, q[2], q[2] * .2); crystal(p + Vector3(.17, 0, .04), q[2] * .65, q[2] * .15, Vector3(.35, 0, 0)); crystal(p + Vector3(-.16, 0, .06), q[2] * .55, q[2] * .14, Vector3(-.4, 0, .1)); halo(p + Vector3(0, .3, 0), q[2] * 1.5, col("2ab2ee"), false, .35)
	part("Kristalyok", Vector3.ZERO, "kristaly")
	# sea of clouds
	R.seed = 11
	for i in 210:
		var g = R.randf() * TAU; var x = cos(g) * R.randf_range(4, 17); var z = sin(g) * R.randf_range(2, 11) ; if land(x, z) > -.13: continue
		phase = R.randf(); var r = R.randf_range(.7, 1.7); lathe(Vector3(x, -1.55 - R.randf() * .3, z), [[0, r], [r * .22, r * .94], [r * .4, r * .7], [r * .48, r * .35]], 9, [col("40388a"), col("4c439b"), col("5a50ae")], g, .05)
	part("FelhoTenger", Vector3.ZERO, "felho", false)
	phase = 0.0; lathe(Vector3(13, -1.6, 0), [[0, 64], [.01, 64]], 32, [col("332b73")]); part("FelhoAlap", Vector3.ZERO, "taj", false)
	for e in [Vector3(-9.2, 1.5, 3.0), Vector3(9.6, 1.9, 2.9), Vector3(-9.4, 2.1, -3.2)]:
		phase = absf(sin(e.x * 7)); for i in 3: var r = [.8, .6, .5][i]; lathe(e + Vector3([0, .95, -.85][i], 0, .1 * i), [[0, r * .8], [r * .25, r], [r * .55, r * .75], [r * .7, r * .3]], 9, [col("6a5fbd"), col("8a7edb"), col("a99df0")], i, .05)
	part("FelhokElol", Vector3.ZERO, "felho_kozel", false)
# sunset ruins around level 3: temple, columns, arch and a broken bridge
func ruins():
	R.seed = 21; var a = col("c9a7b4"); var b = col("f2d9cc"); var d = col("8a6f92"); var t = at(7.5, -2.95); t.y = .62
	box(t - Vector3(0, .5, 0), Vector3(1.75, .6, 1.0), d); box(t + Vector3(0, .1, 0), Vector3(1.55, .1, .85), a)
	for i in 4: for z in [-.3, .3]:
		var p = t + Vector3(-.6 + i * .4, .2, z); var h = .8 if not (i == 3 and z > 0) else .38; lathe(p, [[0, .1], [.05, .075], [h - .06, .065], [h, .1]], 7, [b, a, b])
	box(t + Vector3(-.2, 1.0, 0), Vector3(1.15, .13, .85), b); box(t + Vector3(.52, .97, -.28), Vector3(.42, .13, .28), b, 0, -.12)
	for z in [-.36, .36]: tri(t + Vector3(-.78, 1.13, z), t + Vector3(.38, 1.13, z), t + Vector3(-.2, 1.5, z), b)
	quad(t + Vector3(-.78, 1.13, -.4), t + Vector3(-.2, 1.5, -.4), t + Vector3(-.2, 1.5, .4), t + Vector3(-.78, 1.13, .4), a); quad(t + Vector3(.38, 1.13, -.4), t + Vector3(-.2, 1.5, -.4), t + Vector3(-.2, 1.5, .4), t + Vector3(.38, 1.13, .4), d)
	box(t + Vector3(-.2, .2, -.1), Vector3(.5, .66, .1), col("1d1530"))
	for q in [[6.05, -1.25, .75, 0.0], [5.95, -1.95, .45, .1], [8.15, -1.9, .6, 0.0], [8.3, -1.35, .35, -.12]]: var p = at(q[0], q[1]); lathe(p - Vector3(0, .1, 0), [[0, .15], [.12, .15], [.13, .1], [q[2], .09], [q[2] + .01, .14], [q[2] + .1, .14]], 7, [a, a, b, a, b], 0, 0, Vector3(q[3], 0, 0))
	part("Romok", Vector3(7.0, .56, -2.2))
	# the bridge leaves the cliff and breaks off over the clouds
	for i in 5: box(Vector3(8.75 + i * .3, .6 - .02 * (i % 2), -.55), Vector3(.29, .13, .55), b if i % 2 else a)
	for x in [9.15, 9.85]: box(Vector3(x, -1.6, -.55), Vector3(.2, 2.1, .42), d)
	for i in 3: box(Vector3(10.35 + i * .33, .42 - i * .17, -.55 + .1 * i), Vector3(.24, .12, .3), a, .3 * i, .25 * i - .2)
	part("RomosHid", Vector3(8.4, .5, -.55))
	for q in [[6.2, -2.55, .6], [6.55, -3.1, .8], [7.95, -1.05, .4]]: var p = at(q[0], q[1]); crystal(p, q[2], q[2] * .2); crystal(p + Vector3(.15, 0, .04), q[2] * .6, q[2] * .14, Vector3(.35, 0, 0)); crystal(p + Vector3(-.14, 0, .05), q[2] * .5, q[2] * .13, Vector3(-.4, 0, .1))
	part("RomosKristalyok", Vector3.ZERO, "kristaly")
# floating islands beyond the cliff, level 4. SKY = the spot, ROUTE_SKY = the road in the air (relative to the road)
const SKY = Vector3(11.3, 1.56, -2.6)
const ROUTE_SKY = [Vector3(8.35, 0, -.8), Vector3(9.5, .16, -.55), Vector3(10.5, .5, -1.25), Vector3(11.3, 1.0, -2.6)]
func islet(p: Vector3, r, h, n = 9):
	lathe(p - Vector3(0, h, 0), [[0, .03], [h * .35, r * .36], [h * .68, r * .72], [h * .9, r * .98]], n, [col("7b4a48"), col("a56e50"), col("dda878")], r * 9, .1)
	lathe(p - Vector3(0, .13, 0), [[0, r * 1.02], [.09, r * 1.06], [.13, r]], n, [col("3c9a35"), col("62b346"), col("78c552")], r * 9, .03)
func leafy(p: Vector3, k):
	lathe(p, [[0, .05], [.25 * k, .045]], 5, [col("8a5742")]); lathe(p + Vector3(0, .2 * k, 0), [[0, .12 * k], [.16 * k, .27 * k], [.38 * k, .2 * k], [.5 * k, .05]], 7, [col("2f8a35"), col("46a040"), col("78c552")], p.x, .05)
func cliff(p: Vector3, r, h): # a step of rock with a grassy top
	lathe(p, [[0, r * 1.05], [h * .5, r * .96], [h, r]], 8, [col("a56e50"), col("c98c60")], r * 7, .05); lathe(p + Vector3(0, h - .03, 0), [[0, r * 1.06], [.08, r * 1.1], [.13, r * 1.02]], 8, [col("3c9a35"), col("62b346"), col("78c552")], r * 7, .02)
func sky():
	R.seed = 33; var t = SKY + Vector3(0, 0, -.35); islet(t, 1.55, 2.0, 12)
	var m = t + Vector3(-.72, 0, -.62); cliff(m, .62, .5); cliff(m + Vector3(-.12, .5, -.1), .4, .5); cliff(t + Vector3(.45, 0, -1.0), .38, .32)
	leafy(m + Vector3(-.2, 1.08, -.15), 1.1); leafy(m + Vector3(.42, .58, .05), .7); leafy(t + Vector3(.45, .4, -1.0), .9); leafy(t + Vector3(1.05, 0, -.3), 1.0); leafy(t + Vector3(1.1, 0, .35), .7); leafy(t + Vector3(-1.2, 0, .35), .8)
	var g = m + Vector3(.1, .62, .42) # the gate of light
	box(g + Vector3(0, -.3, .24), Vector3(.2, .42, .05), col("8feaff")); for x in [-.15, .15]: box(g + Vector3(x, -.3, .25), Vector3(.1, .46, .1), col("d9cbb5"))
	box(g + Vector3(0, -.04, .25), Vector3(.42, .1, .1), col("d9cbb5"))
	box(t + Vector3(.45, -2.3, 1.42), Vector3(.3, 2.26, .05), col("8fe6ff")); box(t + Vector3(.45, -.06, 1.2), Vector3(.3, .08, .5), col("5fd0fb"))
	lathe(t + Vector3(-.75, .12, .85), [[0, .01], [.2, .1], [.38, .01]], 4, [col("d46bff"), col("ff9df0")])
	part("LebegoSziget", SKY)
	for q in [[10.35, 1.0, -1.0, .3], [10.95, 1.33, -1.95, .26], [13.3, 1.9, -3.9, .6], [9.5, 1.6, -3.9, .42], [12.9, .7, -.9, .4]]: islet(Vector3(q[0], q[1] - .02, q[2]), q[3], q[3] * 1.5, 7)
	part("KisSzigetek", Vector3.ZERO)
# glowing forest: a land of its own beyond the floating islands, level 5
const FOREST = Vector3(17.9, .56, .5)
const ROUTE_FOREST = [Vector3(12.5, .8, -1.9), Vector3(13.6, .36, -1.0), Vector3(14.9, 0, -.1), Vector3(16.3, 0, .9), Vector3(17.9, 0, .5)]
func land5(x, z) -> float: # >0 on land
	return maxf(1.0 - Vector2((x - 18.3) / 5.0, z / 4.1).length(), 1.0 - Vector2((x - 20.6) / 3.3, (z + 1.2) / 3.2).length()) + N1.get_noise_2d(x * 9 + 300, z * 9) * .22
func height5(x, z) -> float:
	var m = land5(x, z); if m <= 0: return -4.0 + m * 6.0
	var h = .55 + .25 * N2.get_noise_2d(x * 7, z * 7); var p = Vector2(x, z)
	for q in [[Vector2(16.2, -2.5), 1.9, .8], [Vector2(19.0, -3.0), 2.4, 1.5], [Vector2(21.6, -1.6), 2.0, .9]]: var d = 1.0 - q[0].distance_to(p) / q[1]; if d > 0: h += q[2] * pow(d, 1.15) * (1.0 + .5 * N2.get_noise_2d(x * 23, z * 23))
	h = lerpf(.58, h, smoothstep(.75, 1.45, p.distance_to(Vector2(FOREST.x, FOREST.z))))
	return lerpf(.58, h, smoothstep(.42, .95, minf(road5(p), road6(p))))
func road5(p: Vector2) -> float: # distance from the road on the land
	var d = 99.0; for i in range(1, 4): d = minf(d, Geometry2D.get_closest_point_to_segment(p, Vector2(ROUTE_FOREST[i].x, ROUTE_FOREST[i].z), Vector2(ROUTE_FOREST[i + 1].x, ROUTE_FOREST[i + 1].z)).distance_to(p))
	return d
func road6(p: Vector2) -> float: # distance from the road towards level 6
	var d = 99.0; for i in ROUTE_ICE.size() - 1: d = minf(d, Geometry2D.get_closest_point_to_segment(p, Vector2(ROUTE_ICE[i].x, ROUTE_ICE[i].z), Vector2(ROUTE_ICE[i + 1].x, ROUTE_ICE[i + 1].z)).distance_to(p))
	return d
func at5(x, z) -> Vector3: return Vector3(x, height5(x, z), z)
func terrain5():
	var st = .27; var nx = 50; var nz = 42; var g = []; R.seed = 5
	for j in nz: g.append([]); for i in nx: var x = 12.2 + i * st + (st * .5 if j % 2 else 0.0) + R.randf_range(-.06, .06); var z = -5.5 + j * st + R.randf_range(-.06, .06); g[j].append(Vector3(x, height5(x, z), z))
	for j in nz - 1: for i in nx - 1:
		var a = g[j][i]; var b = g[j][i + 1]; var c = g[j + 1][i]; var d = g[j + 1][i + 1]
		for t in ([[a, b, c], [b, d, c]] if j % 2 == 0 else [[a, b, d], [a, d, c]]):
			if minf(t[0].y, minf(t[1].y, t[2].y)) < -8: continue
			var m = (t[0] + t[1] + t[2]) / 3; var up = absf((t[1] - t[0]).cross(t[2] - t[0]).normalized().y); var s = R.randf_range(-.025, .025); var k: Color
			if minf(t[0].y, minf(t[1].y, t[2].y)) < .1: k = col("5a4488") if m.y > -.9 else col("3d2f68")
			elif up < .55: k = col("54508f")
			else: k = col("13736f").lerp(col("27a58c"), clampf(N1.get_noise_2d(m.x * 20, m.z * 20) + .5, 0, 1))
			tri(t[0], t[1], t[2], k.lightened(s) if s > 0 else k.darkened(-s))
	part("ErdoSziget", Vector3.ZERO)
var caps = [] # the glowing caps are a mesh of their own
func shroom(p: Vector3, h, r, k, d, lean = 0.0): # stem now, the cap later
	lathe(p - Vector3(0, .08, 0), [[0, r * .3], [h + .08, r * .2]], 7, [col("f3e3cf"), col("d9c2c0")], 0, 0, Vector3(lean, 0, 0)); caps.append([p + Vector3(lean * (h + .08), h, 0), r, k, d])
func cap(top: Vector3, r, k, d): # with pale spots
	lathe(top - Vector3(0, r * .12, 0), [[0, r * .25], [r * .1, r], [r * .42, r * .8], [r * .7, r * .38], [r * .78, .01]], 10, [col("ffe9a0"), col(d), col(k), col(k).lightened(.15)], r * 5)
	for i in 5: var a = i * TAU / 5 + .5; var q = top + Vector3(cos(a) * r * .68, r * .36, sin(a) * r * .68); lathe(q, [[0, r * .15], [r * .1, r * .1], [r * .13, .01]], 6, [col("fff3dc")])
func gnarly(p: Vector3, k): # dark mossy tree
	lathe(p, [[0, .17 * k], [.3 * k, .1 * k], [1.0 * k, .08 * k]], 7, [col("3a3f78"), col("4a5190")], 0, .08, Vector3(.12 * k, 0, 0))
	for q in [[.1, 1.05, 0, .42], [-.28, .85, .08, .28], [.45, .88, .1, .27]]: lathe(p + Vector3(q[0], q[1] - .1, q[2]) * k, [[0, q[3] * .5 * k], [.14 * k, q[3] * k], [.34 * k, q[3] * .8 * k], [.48 * k, .05]], 8, [col("14706c"), col("1f9a86"), col("3fc99a")], q[0] * 7, .06)
func forest():
	terrain5(); R.seed = 52; var spot = Vector2(FOREST.x, FOREST.z); var kinds = [["ff9c3a", "d9642a"], ["b07cff", "7a49d0"], ["46dcf0", "2a9cc8"], ["ff7fc0", "c9488e"]]
	# the giants behind the level, then trees, then small mushrooms in the gaps
	var big = [[17.0, -1.15, 1.55, .78, 0], [18.75, -.95, 1.05, .55, 1], [16.0, -.55, .75, .4, 2], [19.75, .25, .8, .42, 3], [21.3, 2.45, 1.1, .56, 0], [15.3, 1.95, .7, .38, 1], [21.9, -.3, .9, .46, 2], [19.5, 2.95, .6, .34, 2]]
	var pts = []; for q in big: pts.append([Vector2(q[0], q[1]), q[3] + .3]); shroom(at5(q[0], q[1]), q[2], q[3], kinds[q[4]][0], kinds[q[4]][1], R.randf_range(-.06, .06))
	for t in 3000:
		var x = R.randf_range(13.3, 24.0); var z = R.randf_range(-4.4, 4.3); var p = Vector2(x, z); var tree = t < 1500; var w = .36 if tree else .15
		if land5(x, z) < (.1 if tree else .07) or p.distance_to(spot) < (1.45 if tree else .95) or p.distance_to(spot + Vector2(0, 1.0)) < (1.25 if tree else .75) or road5(p) < (.75 if tree else .4): continue
		if tree and z > .2 and absf(x - spot.x) < 1.6: continue
		if pts.size() > (62 if tree else 125) or pts.any(func(q): return q[0].distance_to(p) < q[1] + w): continue
		pts.append([p, w])
		var made = V.size(); var capped = caps.size()
		if tree: gnarly(at5(x, z) - Vector3(0, .05, 0), R.randf_range(.8, 1.3))
		else: var r = R.randf_range(.1, .19); var k = kinds[R.randi() % 4]; shroom(at5(x, z), r * R.randf_range(1.2, 2.0), r, k[0], k[1], R.randf_range(-.1, .1))
		if road6(p) < (.8 if tree else .36): V.resize(made); C.resize(made); caps.resize(capped)
	part("GombaErdo", FOREST); for q in caps: cap(q[0], q[1], q[2], q[3])
	part("GombaKalapok", FOREST, "fenyes")
	for q in [[0, "ff9c3a", 1.9], [1, "b07cff", 1.5], [2, "46dcf0", 1.2], [3, "ff7fc0", 1.2], [4, "ff9c3a", 1.5], [6, "46dcf0", 1.3]]: halo(caps[q[0]][0], q[2], col(q[1]), false, .3)
	# the sea of clouds goes on around it
	R.seed = 12
	for i in 120:
		var a = R.randf() * TAU; var x = 20.0 + cos(a) * R.randf_range(4, 14); var z = sin(a) * R.randf_range(3, 11); if land5(x, z) > -.13 or land(x, z) > -.13 or x < 12.5: continue
		phase = R.randf(); var r = R.randf_range(.7, 1.7); lathe(Vector3(x, -1.55 - R.randf() * .3, z), [[0, r], [r * .22, r * .94], [r * .4, r * .7], [r * .48, r * .35]], 9, [col("40388a"), col("4c439b"), col("5a50ae")], a, .05)
	part("FelhoTenger2", Vector3.ZERO, "felho", false); phase = 0.0
# the frozen empire: snowy land after the forest, level 6
const ICE = Vector3(28.7, .56, .5)
const ROUTE_ICE = [Vector3(17.9, 0, .5), Vector3(19.3, 0, 1.45), Vector3(20.9, 0, 1.35), Vector3(22.4, 0, .7), Vector3(24.2, 0, .45), Vector3(26.0, 0, .9), Vector3(27.4, 0, 1.1), Vector3(28.7, 0, .5)]
func land6(x, z) -> float: # >0 on land
	return maxf(1.0 - Vector2((x - 29.8) / 4.8, (z + .1) / 4.1).length(), 1.0 - Vector2((x - 31.4) / 3.6, (z + 1.3) / 3.3).length()) + N1.get_noise_2d(x * 9 + 600, z * 9) * .22
func height6(x, z) -> float:
	var m = land6(x, z); if m <= 0: return -4.0 + m * 6.0
	var h = .55 + .25 * N2.get_noise_2d(x * 7, z * 7); var p = Vector2(x, z)
	for q in [[Vector2(26.9, -2.3), 1.7, 1.8], [Vector2(31.6, -2.9), 2.3, 3.0], [Vector2(33.4, -1.2), 1.9, 2.0]]: var d = 1.0 - q[0].distance_to(p) / q[1]; if d > 0: h += q[2] * pow(d, 1.15) * (1.0 + .5 * N2.get_noise_2d(x * 23, z * 23))
	h = lerpf(.58, h, smoothstep(.9, 1.5, p.distance_to(Vector2(ICE.x, ICE.z)))); h = lerpf(.58, h, smoothstep(1.3, 1.9, p.distance_to(Vector2(29.0, -1.35)))); h = lerpf(.5, h, smoothstep(.8, 1.1, p.distance_to(Vector2(31.3, 1.9))))
	return lerpf(.58, h, smoothstep(.42, .95, minf(road6(p), road7(p))))
func at6(x, z) -> Vector3: return Vector3(x, height6(x, z), z)
func snow_pine(p, s):
	lathe(p - Vector3(0, .1, 0), [[0, .07 * s], [.3 * s, .06 * s]], 5, [col("3b3a6b")]); var r = R.randf() * 6
	for q in [[.22, .34, .42], [.45, .27, .38], [.68, .19, .36]]: lathe(p + Vector3(0, q[0] * s, 0), [[0, q[1] * s], [q[2] * s * .4, q[1] * s * .62], [q[2] * s, .005]], 7, [col("3d74b0"), col("eaf4ff")], r, .06)
func ice_tower(p, r, h, roof):
	lathe(p - Vector3(0, .15, 0), [[0, r * 1.1], [h + .15, r], [h + .15, r * 1.22], [h + .25, r * 1.22]], 8, [col("8cc4f2"), col("b4dcfa"), col("d8f0ff")]); lathe(p + Vector3(0, h + .1, 0), [[0, r * 1.14], [roof, .005]], 8, [col("e9f7ff")])
func ice_land():
	var st = .27; var nx = 50; var nz = 42; var g = []; R.seed = 6
	for j in nz: g.append([]); for i in nx: var x = 23.6 + i * st + (st * .5 if j % 2 else 0.0) + R.randf_range(-.06, .06); var z = -5.8 + j * st + R.randf_range(-.06, .06); g[j].append(Vector3(x, height6(x, z), z))
	for j in nz - 1: for i in nx - 1:
		var a = g[j][i]; var b = g[j][i + 1]; var c = g[j + 1][i]; var d = g[j + 1][i + 1]
		for t in ([[a, b, c], [b, d, c]] if j % 2 == 0 else [[a, b, d], [a, d, c]]):
			if minf(t[0].y, minf(t[1].y, t[2].y)) < -8: continue
			var m = (t[0] + t[1] + t[2]) / 3; var up = absf((t[1] - t[0]).cross(t[2] - t[0]).normalized().y); var s = R.randf_range(-.02, .02); var k: Color
			if minf(t[0].y, minf(t[1].y, t[2].y)) < .1: k = col("4a66a8") if m.y > -.9 else col("2f4480")
			elif Vector2(m.x, m.z).distance_to(Vector2(31.3, 1.9)) < .9: k = col("5fd0f5")
			elif up < .5: k = col("6f8fd0")
			else: k = col("b9d4f4").lerp(col("e8f3ff"), clampf(N1.get_noise_2d(m.x * 20, m.z * 20) + .5, 0, 1))
			tri(t[0], t[1], t[2], k.lightened(s) if s > 0 else k.darkened(-s))
	part("JegSziget", Vector3.ZERO)
	# the palace behind the level
	R.seed = 61; var c = Vector3(29.0, .55, -1.5)
	box(c + Vector3(0, -.2, 0), Vector3(1.7, .75, .8), col("9fd0f6")); for i in 6: box(c + Vector3(-.75 + i * .3, .55, .33), Vector3(.16, .13, .14), col("d8f0ff"))
	ice_tower(c + Vector3(0, 0, -.1), .36, 1.45, 1.2); ice_tower(c + Vector3(-.55, 0, -.2), .22, 1.15, .8); ice_tower(c + Vector3(.55, 0, -.2), .22, 1.05, .8); ice_tower(c + Vector3(-.92, 0, .25), .2, .75, .62); ice_tower(c + Vector3(.92, 0, .25), .2, .75, .62)
	# ice bridge from the forest
	for i in 7: box(Vector3(23.35 + i * .29, .47 + .05 * sin(i * PI / 6), .5), Vector3(.27, .13, .6), col("7fe2ff") if i % 2 else col("c9f6ff"))
	var pts = []
	for t in 2200:
		var x = R.randf_range(25.0, 35.4); var z = R.randf_range(-4.6, 4.3); var p = Vector2(x, z)
		if land6(x, z) < .1 or height6(x, z) > 1.5 or p.distance_to(Vector2(ICE.x, ICE.z)) < 1.35 or p.distance_to(Vector2(ICE.x, ICE.z + 1.0)) < 1.3 or p.distance_to(Vector2(29.0, -1.4)) < 1.55 or p.distance_to(Vector2(31.3, 1.9)) < 1.2 or road6(p) < .6 or road7(p) < .6: continue
		if N2.get_noise_2d(x * 14 + 40, z * 14) < -.1 or pts.any(func(q): return q.distance_to(p) < .48): continue
		pts.append(p); snow_pine(at6(x, z), R.randf_range(.75, 1.25))
	part("HavasErdo", ICE)
	box(c + Vector3(0, -.05, .42), Vector3(.3, .42, .05), col("2b6fd0")); for q in [[0, 1.0, .25], [-.55, .8, .02], [.55, .75, .02]]: box(c + Vector3(q[0], q[1], q[2]), Vector3(.12, .26, .05), col("fff2b0"))
	part("PalotaAblakok", ICE, "fenyes")
	for q in [[27.5, -.5, .7], [30.5, -.75, .6], [26.2, 2.2, .45], [32.6, 1.4, .55], [30.0, 3.0, .4]]: var p = at6(q[0], q[1]); crystal(p, q[2], q[2] * .2); crystal(p + Vector3(.17, 0, .04), q[2] * .65, q[2] * .15, Vector3(.35, 0, 0)); crystal(p + Vector3(-.16, 0, .06), q[2] * .55, q[2] * .14, Vector3(-.4, 0, .1))
	part("JegKristalyok", ICE, "kristaly")
	R.seed = 13
	for i in 120:
		var a = R.randf() * TAU; var x = 31.0 + cos(a) * R.randf_range(4, 14); var z = sin(a) * R.randf_range(3, 11); if land6(x, z) > -.13 or land5(x, z) > -.13 or x < 24.5: continue
		phase = R.randf(); var r = R.randf_range(.7, 1.7); lathe(Vector3(x, -1.55 - R.randf() * .3, z), [[0, r], [r * .22, r * .94], [r * .4, r * .7], [r * .48, r * .35]], 9, [col("40388a"), col("4c439b"), col("5a50ae")], a, .05)
	lathe(Vector3(25.2, -1.5, 3.9), [[0, 1.5], [.33, 1.41], [.6, 1.05], [.72, .52]], 9, [col("40388a"), col("4c439b"), col("5a50ae")], .4, .05)
	part("FelhoTenger3", Vector3.ZERO, "felho", false); phase = 0.0
# the burning depths: volcano after the ice, level 7
const LAVA = Vector3(40.2, .56, .6)
const ROUTE_LAVA = [Vector3(28.7, 0, .5), Vector3(30.3, 0, .55), Vector3(32.0, 0, .35), Vector3(33.6, 0, .6), Vector3(35.2, 0, .5), Vector3(36.9, 0, .45), Vector3(38.6, 0, 1.0), Vector3(40.2, 0, .6)]
const STREAM = [Vector2(43.0, -2.2), Vector2(43.1, -1.1), Vector2(42.6, -.1), Vector2(43.0, 1.0), Vector2(42.5, 2.1), Vector2(42.9, 3.2), Vector2(42.8, 5.4)]
const CRATER = Vector2(42.9, -2.5)
func near2(p: Vector2, pts) -> float:
	var d = 99.0; for i in pts.size() - 1: d = minf(d, Geometry2D.get_closest_point_to_segment(p, pts[i], pts[i + 1]).distance_to(p))
	return d
func road7(p: Vector2) -> float: return near2(p, ROUTE_LAVA.map(func(q): return Vector2(q.x, q.z)))
func land7(x, z) -> float: # >0 on land
	return maxf(1.0 - Vector2((x - 41.3) / 5.0, (z + .1) / 4.2).length(), 1.0 - Vector2((x - 43.0) / 3.9, (z + 1.6) / 3.5).length()) + N1.get_noise_2d(x * 9 + 900, z * 9) * .22
func height7(x, z) -> float:
	var m = land7(x, z); if m <= 0: return -4.0 + m * 6.0
	var p = Vector2(x, z); var h = .55 + .3 * N2.get_noise_2d(x * 8, z * 8); var r = p.distance_to(CRATER); var d = 1.0 - r / 3.1
	if d > 0: h += 4.3 * pow(d, 1.25) * (1.0 + .35 * N2.get_noise_2d(x * 21, z * 21))
	if r < .75: h = minf(h, 3.35) - (.75 - r) * .9
	h = lerpf(.58, h, smoothstep(.95, 1.5, p.distance_to(Vector2(LAVA.x, LAVA.z))))
	h -= .16 * (1.0 - smoothstep(.16, .42, near2(p, STREAM)))
	return lerpf(.58, h, smoothstep(.42, .95, road7(p)))
func at7(x, z) -> Vector3: return Vector3(x, height7(x, z), z)
func basalt(p, r, h, lean := Vector3.ZERO):
	box(p + Vector3(0, -.15, 0), Vector3(r * 1.5, h * .55, r * 1.5), col("3b2a48")); lathe(p - Vector3(0, .15, 0), [[0, r], [h, r], [h + .03, r * .82]], 6, [col("463356"), col("8d779c"), col("8d779c")], R.randf() * 2)
func lava_land():
	var st = .27; var nx = 52; var nz = 44; var gr = []; var hot = []; R.seed = 7
	for j in nz: gr.append([]); for i in nx: var x = 35.2 + i * st + (st * .5 if j % 2 else 0.0) + R.randf_range(-.06, .06); var z = -6.1 + j * st + R.randf_range(-.06, .06); gr[j].append(Vector3(x, height7(x, z), z))
	for j in nz - 1: for i in nx - 1:
		var a = gr[j][i]; var b = gr[j][i + 1]; var c = gr[j + 1][i]; var d = gr[j + 1][i + 1]
		for t in ([[a, b, c], [b, d, c]] if j % 2 == 0 else [[a, b, d], [a, d, c]]):
			if minf(t[0].y, minf(t[1].y, t[2].y)) < -8: continue
			var m = (t[0] + t[1] + t[2]) / 3; var p = Vector2(m.x, m.z); var up = absf((t[1] - t[0]).cross(t[2] - t[0]).normalized().y); var s = R.randf_range(-.02, .02); var k: Color; var ns = near2(p, STREAM)
			if (ns < .24 and m.y > -1.6) or p.distance_to(CRATER) < .52: hot.append([t, col("ffc13a") if R.randf() < .35 else col("ff8a1e")]); continue
			if minf(t[0].y, minf(t[1].y, t[2].y)) < .1: k = col("4a2c40") if m.y > -.9 else col("2e1a30")
			elif p.distance_to(CRATER) < .95: k = col("a84a30")
			elif ns < .42: k = col("7a3a38")
			elif up < .62: k = col("54405f")
			else: k = col("65506f").lerp(col("84708c"), clampf(N1.get_noise_2d(m.x * 20, m.z * 20) + .5, 0, 1))
			tri(t[0], t[1], t[2], k.lightened(s) if s > 0 else k.darkened(-s))
	# basalt stepping stones from the ice
	for i in 5: lathe(Vector3(34.95 + i * .42, -.5, .5 + .06 * (i % 2)), [[0, .2], [1.02, .25], [1.05, .22]], 6, [col("3b2a48"), col("8d779c"), col("a893b4")], i * .4)
	part("VulkanSziget", Vector3.ZERO)
	for q in hot: tri(q[0][0], q[0][1], q[0][2], q[1])
	part("LavaFolyam", Vector3.ZERO, "fenyes", false)
	# basalt columns, in groups
	R.seed = 71; var pts = []
	for t in 1600:
		var x = R.randf_range(36.4, 47.4); var z = R.randf_range(-4.6, 4.4); var p = Vector2(x, z)
		if land7(x, z) < .1 or p.distance_to(CRATER) < 1.7 or p.distance_to(Vector2(LAVA.x, LAVA.z)) < 1.3 or p.distance_to(Vector2(LAVA.x, LAVA.z + 1.0)) < 1.35 or road7(p) < .65 or near2(p, STREAM) < .55: continue
		if N2.get_noise_2d(x * 15 + 70, z * 15) < .02 or pts.any(func(q): return q.distance_to(p) < .31): continue
		pts.append(p); basalt(at7(x, z), R.randf_range(.13, .2), R.randf_range(.25, 1.15) * (1.25 if z < 0 else .7))
	part("BazaltOszlopok", LAVA)
	R.seed = 14
	for i in 120:
		var a = R.randf() * TAU; var x = 43.0 + cos(a) * R.randf_range(4, 14); var z = sin(a) * R.randf_range(3, 11); if land7(x, z) > -.13 or land6(x, z) > -.13 or x < 36.5: continue
		phase = R.randf(); var r = R.randf_range(.7, 1.7); lathe(Vector3(x, -1.55 - R.randf() * .3, z), [[0, r], [r * .22, r * .94], [r * .4, r * .7], [r * .48, r * .35]], 9, [col("40388a"), col("4c439b"), col("5a50ae")], a, .05)
	part("FelhoTenger4", Vector3.ZERO, "felho", false); phase = 0.0
func own(n, o):
	for c in n.get_children():
		c.owner = o
		if c.scene_file_path == "": own(c, o)
func save(n, path): own(n, n); var p = PackedScene.new(); p.pack(n); print(path, " ", ResourceSaver.save(p, path))
func group(name, parent) -> Node3D: var g = Node3D.new(); g.name = name; parent.add_child(g); return g
func make_spot() -> PackedScene:
	var s = Node3D.new(); s.name = "Hely"; s.set_script(load("res://scripts/terkep_pont.gd"))
	lathe(Vector3.ZERO, [[0, .5], [.1, .46]], 12, [col("373d74"), col("565fa8")]); node(s, "Talp", mesh("PontTalp"), "taj")
	for q in [["Open", "2ab2ee", "1d1530", "fenyes"], ["Selected", "ffc45a", "fff0c8", "fenyes"], ["ComingSoon", "474d84", "2a2e5a", "taj"]]:
		var g = group(q[0], s); lathe(Vector3(0, .1, 0), [[0, .37], [.045, .34]], 12, [col(q[1])]); node(g, "Gyuru", mesh("PontGyuru" + q[0]), q[3])
		lathe(Vector3(0, .14, 0), [[0, .24], [.03, .23]], 12, [col(q[2])]); node(g, "Kozep", mesh("PontKozep" + q[0]), "fenyes" if q[0] == "Selected" else "taj")
		if q[0] == "Selected": halo(Vector3(0, .2, 0), 1.25, col("ffc45a"), true, .5, g)
		if q[0] == "ComingSoon":
			for w in [Vector3(7.0, 1.0, -1.7), Vector3(7.8, .9, -1.1), Vector3(6.2, .95, -1.4), Vector3(7.4, .8, -2.5), Vector3(7.0, .75, -.75)]:
				var r = .75; lathe(w, [[0, r * .8], [r * .35, r], [r * .7, r * .8], [r * .95, r * .4]], 9, [col("6a5fbd"), col("8a7edb"), col("a99df0")], w.x, .05)
			node(g, "Felho", mesh("FelhoTakaro", Vector3(7.0, .56, -1.6)), "felho_kozel", Vector3.ZERO, false)
	save(s, "res://Scenes/terkep_pont.tscn"); return load("res://Scenes/terkep_pont.tscn")
func _initialize():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	mat("taj"); mat("fenyes", .5); mat("kristaly", .35, .5); mat("felho", 0.0, 0.0, .16); mat("felho_kozel", .1, 0.0, .12)
	N1.seed = 3; N1.frequency = .03; N2.seed = 8; N2.frequency = .03
	scene = Node3D.new(); scene.name = "Terkep"; scene.set_script(load("res://scripts/terkep.gd")); land_root = group("Taj", scene); glows = group("Fenyek", land_root)
	terrain(); part("Terep", Vector3.ZERO)
	land_parts(); ruins(); sky(); forest(); ice_land(); lava_land()
	var road = Path3D.new(); road.name = "Ut"; road.position.y = .58; road.curve = Curve3D.new(); scene.add_child(road)
	for i in ROUTE.size():
		var t = (ROUTE[mini(i + 1, ROUTE.size() - 1)] - ROUTE[maxi(i - 1, 0)]) / 7.0; road.curve.add_point(Vector3(ROUTE[i].x, 0, ROUTE[i].y), Vector3(-t.x, 0, -t.y), Vector3(t.x, 0, t.y))
	for i in ROUTE_SKY.size(): var t = (ROUTE_SKY[mini(i + 1, 3)] - (ROUTE_SKY[i - 1] if i > 0 else Vector3(7.0, 0, -1.6))) / 7.0; road.curve.add_point(ROUTE_SKY[i], -t, t)
	for i in ROUTE_FOREST.size(): var t = (ROUTE_FOREST[mini(i + 1, 4)] - (ROUTE_FOREST[i - 1] if i > 0 else ROUTE_SKY[3])) / 7.0; road.curve.add_point(ROUTE_FOREST[i], -t, t)
	for i in range(1, ROUTE_ICE.size()): var t = (ROUTE_ICE[mini(i + 1, ROUTE_ICE.size() - 1)] - ROUTE_ICE[i - 1]) / 7.0; road.curve.add_point(ROUTE_ICE[i], -t, t)
	for i in range(1, ROUTE_LAVA.size()): var t = (ROUTE_LAVA[mini(i + 1, ROUTE_LAVA.size() - 1)] - ROUTE_LAVA[i - 1]) / 7.0; road.curve.add_point(ROUTE_LAVA[i], -t, t)
	for q in [["KovekNyitva", "45dcfa", "fenyes", "open_stone"], ["KovekZarva", "a397ea", "taj", "closed_stone"]]:
		var i = MultiMeshInstance3D.new(); i.name = q[0]; i.material_override = mats[q[2]]; scene.add_child(i)
		lathe(Vector3.ZERO, [[0, .085], [.09, .075]], 6, [col(q[1])]); scene.set(q[3], mesh(q[3]))
	var ps = make_spot(); var hs = group("Helyek", scene)
	for q in [["Tutorial", "tut", "res://Scenes/tutorial.tscn", "TUTORIAL", "Learn the Basics", "tutorial"], ["Level1", "l1", "res://Scenes/level.tscn", "LEVEL 1", "Moonlit Ruins", "level_1"], ["Level2", "l2", "res://Scenes/level_2.tscn", "LEVEL 2", "Crystal Cave", "level_2"], ["Level3", "l3", "res://Scenes/level_3.tscn", "LEVEL 3", "Forgotten Ruins", "level_3"], ["Level4", "sky", "res://Scenes/level_4.tscn", "LEVEL 4", "Floating Islands", "level_4"], ["Level5", "forest", "res://Scenes/level_5.tscn", "LEVEL 5", "Glowing Forest", "level_5"], ["Level6", "ice", "res://Scenes/level_6.tscn", "LEVEL 6", "Frozen Empire", "level_6"], ["Level7", "lava", "res://Scenes/level_7.tscn", "LEVEL 7", "Burning Depths", "level_7"]]:
		var h = ps.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE); h.name = q[0]; hs.add_child(h); h.position = SKY if q[1] == "sky" else FOREST if q[1] == "forest" else ICE if q[1] == "ice" else LAVA if q[1] == "lava" else Vector3(SPOTS[q[1]].x, .56, SPOTS[q[1]].y); h.level = q[2]; h.title = q[3]; h.subtitle = q[4]; h.has_best_time = q[1] != "tut"
		if q[5] != "": h.picture = load(DIR + "kep_%s.png" % q[5])
		else: h.label_offset = -15.0
	var w = AnimatedSprite3D.new(); w.name = "Karakter"; w.sprite_frames = load("res://assets/karakter/karakter.tres"); w.animation = "idle"; w.pixel_size = .0088; w.offset = Vector2(0, 63 + 14); w.billboard = 1; w.texture_filter = 5; w.no_depth_test = true; w.render_priority = 8; w.position = hs.get_child(0).position; scene.add_child(w)
	var c = Camera3D.new(); c.name = "Kamera"; c.fov = 37; c.current = true; scene.add_child(c); c.transform = Transform3D(Basis.IDENTITY, Vector3(1.9, 16.2, 12.6)).looking_at(Vector3(1.9, 0, .9))
	var im = ShaderMaterial.new(); im.shader = load("res://scripts/terkep_korvonal.gdshader"); im.render_priority = -10; var qm = QuadMesh.new(); qm.size = Vector2(2, 2); var ink = node(c, "Korvonal", qm, im, Vector3(0, 0, -1), false); ink.extra_cull_margin = 16000
	var sun = DirectionalLight3D.new(); sun.name = "Hold"; sun.rotation_degrees = Vector3(-48, -38, 0); sun.shadow_enabled = true; sun.directional_shadow_mode = 0; sun.directional_shadow_max_distance = 45; sun.shadow_blur = .6; scene.add_child(sun)
	var we = WorldEnvironment.new(); we.name = "Egbolt"; var e = Environment.new(); e.background_mode = 1; e.background_color = Color("2c2566"); we.environment = e; scene.add_child(we)
	save(scene, "res://Scenes/terkep.tscn"); quit()
