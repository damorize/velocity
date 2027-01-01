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
	phase = 0.0; lathe(Vector3(0, -1.6, 0), [[0, 40], [.01, 40]], 24, [col("332b73")]); part("FelhoAlap", Vector3.ZERO, "taj", false)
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
	land_parts(); ruins()
	var road = Path3D.new(); road.name = "Ut"; road.position.y = .58; road.curve = Curve3D.new(); scene.add_child(road)
	for i in ROUTE.size():
		var t = (ROUTE[mini(i + 1, ROUTE.size() - 1)] - ROUTE[maxi(i - 1, 0)]) / 7.0; road.curve.add_point(Vector3(ROUTE[i].x, 0, ROUTE[i].y), Vector3(-t.x, 0, -t.y), Vector3(t.x, 0, t.y))
	for q in [["KovekNyitva", "45dcfa", "fenyes", "open_stone"], ["KovekZarva", "a397ea", "taj", "closed_stone"]]:
		var i = MultiMeshInstance3D.new(); i.name = q[0]; i.material_override = mats[q[2]]; scene.add_child(i)
		lathe(Vector3.ZERO, [[0, .085], [.09, .075]], 6, [col(q[1])]); scene.set(q[3], mesh(q[3]))
	var ps = make_spot(); var hs = group("Helyek", scene)
	for q in [["Tutorial", "tut", "res://Scenes/tutorial.tscn", "TUTORIAL", "Learn the Basics", "tutorial"], ["Level1", "l1", "res://Scenes/level.tscn", "LEVEL 1", "Moonlit Ruins", "level_1"], ["Level2", "l2", "res://Scenes/level_2.tscn", "LEVEL 2", "Crystal Cave", "level_2"], ["Level3", "l3", "res://Scenes/level_3.tscn", "LEVEL 3", "Forgotten Ruins", "level_3"]]:
		var h = ps.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE); h.name = q[0]; hs.add_child(h); h.position = Vector3(SPOTS[q[1]].x, .56, SPOTS[q[1]].y); h.level = q[2]; h.title = q[3]; h.subtitle = q[4]; h.has_best_time = q[1] != "tut"
		if q[5] != "": h.picture = load(DIR + "kep_%s.png" % q[5])
		else: h.label_offset = -15.0
	var w = AnimatedSprite3D.new(); w.name = "Karakter"; w.sprite_frames = load("res://assets/karakter/karakter.tres"); w.animation = "idle"; w.pixel_size = .0088; w.offset = Vector2(0, 63 + 14); w.billboard = 1; w.texture_filter = 5; w.no_depth_test = true; w.render_priority = 8; w.position = hs.get_child(0).position; scene.add_child(w)
	var c = Camera3D.new(); c.name = "Kamera"; c.fov = 37; c.current = true; scene.add_child(c); c.transform = Transform3D(Basis.IDENTITY, Vector3(1.9, 16.2, 12.6)).looking_at(Vector3(1.9, 0, .9))
	var im = ShaderMaterial.new(); im.shader = load("res://scripts/terkep_korvonal.gdshader"); im.render_priority = -10; var qm = QuadMesh.new(); qm.size = Vector2(2, 2); var ink = node(c, "Korvonal", qm, im, Vector3(0, 0, -1), false); ink.extra_cull_margin = 16000
	var sun = DirectionalLight3D.new(); sun.name = "Hold"; sun.rotation_degrees = Vector3(-48, -38, 0); sun.shadow_enabled = true; sun.directional_shadow_mode = 0; sun.directional_shadow_max_distance = 45; sun.shadow_blur = .6; scene.add_child(sun)
	var we = WorldEnvironment.new(); we.name = "Egbolt"; var e = Environment.new(); e.background_mode = 1; e.background_color = Color("2c2566"); we.environment = e; scene.add_child(we)
	save(scene, "res://Scenes/terkep.tscn"); quit()
