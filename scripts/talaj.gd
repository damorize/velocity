@tool
extends TileMapLayer

# A pálya talaja. A lerakott csempék adják az ütközést, a kinézetet viszont
# ez a szkript rakja rájuk: minden csempéhez a szomszédai alapján választ
# élt és sarkot. Szerkesztéskor elég bármelyik földcsempét használni, a
# fűcsomó pedig ott látszik, ahova az üres részre fűcsempét teszel.
# A réteg maga átlátszó (self_modulate), a rajz egy belső, nem mentett réteg.

const Tema := preload("res://scripts/palya_tema.gd")

# A régi csempeképen ez a fűcsomó, minden más csempe föld.
const TUFT := Vector2i(2, 0)
const EDITOR_CHECK_TIME := 0.4

# A szomszédok bitjei: melyik oldal és melyik belső sarok üres.
const SIDES := {
	1: Vector2i.UP, 2: Vector2i.RIGHT, 4: Vector2i.DOWN, 8: Vector2i.LEFT,
}
const CORNERS := {
	16: Vector2i(1, -1), 32: Vector2i(1, 1),
	64: Vector2i(-1, 1), 128: Vector2i(-1, -1),
}
# Szomszédság -> a csempe sorszáma a képen.
const CELLS := {
	0: 0, 1: 1, 2: 2, 3: 3, 4: 4, 5: 5, 6: 6, 7: 7,
	8: 8, 9: 9, 10: 10, 11: 11, 12: 12, 13: 13, 14: 14, 15: 15,
	16: 16, 20: 17, 24: 18, 28: 19, 32: 20, 33: 21, 40: 22, 41: 23,
	48: 24, 56: 25, 64: 26, 65: 27, 66: 28, 67: 29, 80: 30, 96: 31,
	97: 32, 112: 33, 128: 34, 130: 35, 132: 36, 134: 37, 144: 38, 148: 39,
	160: 40, 176: 41, 192: 42, 194: 43, 208: 44, 224: 45, 240: 46,
}
# Több rajz ugyanarra, hogy ne ismétlődjön feltűnően.
const VARIANTS := {
	1: [1, 48, 49, 50], 4: [4, 57, 58], 2: [2, 59, 60], 8: [8, 61, 62],
	0: [0, 0, 0, 0, 0, 0, 0, 51, 52, 53, 54, 55, 56],
}
const TUFTS := [63, 64, 65, 66]

## Milyen a pálya: füves, barlangos vagy romos. A tüskék, platformok, lejtők és a
## háttér is ehhez igazodik.
@export var look: Tema.Look = Tema.Look.GRASS:
	set(value):
		look = value

		if is_node_ready():
			rebuild()

# Témánként egy, mert a pályák újratöltésekor is ugyanaz kell.
static var tile_sets := {}

var picture: TileMapLayer
var check_timer := 0.0
var blocks_hash := 0


func _enter_tree() -> void:
	add_to_group("ground")


func _ready() -> void:
	picture = TileMapLayer.new()
	picture.scale = Vector2.ONE * Tema.TILE / Tema.SHEET_TILE
	picture.collision_enabled = false
	picture.navigation_enabled = false
	picture.occlusion_enabled = false
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(picture, false, Node.INTERNAL_MODE_BACK)
	rebuild()
	set_process(Engine.is_editor_hint())

	if Engine.is_editor_hint():
		changed.connect(rebuild)


# Csak a szerkesztőben: a talajba rakott blokkok mozgatását is követi.
func _process(delta: float) -> void:
	check_timer += delta

	if check_timer < EDITOR_CHECK_TIME:
		return

	check_timer = 0.0

	if hash(get_block_cells()) != blocks_hash:
		rebuild()


func rebuild() -> void:
	# A szerkesztőben a pálya bezárásakor is szól a csempék változása.
	if not is_inside_tree():
		return

	picture.tile_set = get_picture_set(look)
	picture.clear()

	var blocks := get_block_cells()
	blocks_hash = hash(blocks)

	# Ami tömör: a földcsempék, és a talajba süllyesztett blokkok.
	var solid := blocks.duplicate()
	var ground: Array[Vector2i] = []
	var tufts: Array[Vector2i] = []

	for cell in get_used_cells():
		if get_cell_atlas_coords(cell) == TUFT:
			tufts.append(cell)
		else:
			ground.append(cell)
			solid[cell] = true

	for cell in ground:
		put(cell, pick_tile(cell, solid))

	for cell: Vector2i in get_block_cells("ground_block_cut"):
		if is_sunken(cell, blocks):
			put(cell, CELLS[0])

	for cell in tufts:
		if can_grow(cell, solid, blocks):
			put(cell, TUFTS[pick(cell, TUFTS.size())])


func put(cell: Vector2i, index: int) -> void:
	picture.set_cell(cell, 0, Vector2i(
		index % Tema.SHEET_COLUMNS, index / Tema.SHEET_COLUMNS
	))


func pick_tile(cell: Vector2i, solid: Dictionary) -> int:
	var mask := 0

	for bit: int in SIDES:
		if not solid.has(cell + SIDES[bit]):
			mask |= bit

	# A sarok csak akkor számít, ha mellette mindkét oldal tömör.
	for bit: int in CORNERS:
		var offset: Vector2i = CORNERS[bit]

		if (
			solid.has(cell + Vector2i(offset.x, 0))
			and solid.has(cell + Vector2i(0, offset.y))
			and not solid.has(cell + offset)
		):
			mask |= bit

	if VARIANTS.has(mask):
		return VARIANTS[mask][pick(cell, VARIANTS[mask].size())]

	return CELLS[mask]


# Fűcsomó csak sík föld fölé kerül, a szélekről ne lógjon le.
func can_grow(cell: Vector2i, solid: Dictionary, blocks: Dictionary) -> bool:
	if solid.has(cell):
		return false

	for x in [-1, 0, 1]:
		var below := cell + Vector2i(x, 1)

		if not solid.has(below) or blocks.has(below):
			return false

	for start in get_tree().get_nodes_in_group("start"):
		var distance: Vector2 = to_local(start.global_position) - map_to_local(cell)

		if absf(distance.x) < 40.0 and absf(distance.y) < 32.0:
			return false

	return true


# Alatta és az egyik oldalán is föld van.
func is_sunken(cell: Vector2i, blocks: Dictionary) -> bool:
	return is_ground(cell + Vector2i.DOWN, blocks) and (
		is_ground(cell + Vector2i.LEFT, blocks)
		or is_ground(cell + Vector2i.RIGHT, blocks)
	)


func is_ground(cell: Vector2i, blocks: Dictionary) -> bool:
	return (
		get_cell_source_id(cell) != -1
		and get_cell_atlas_coords(cell) != TUFT
		and not blocks.has(cell)
	)


# Mindig ugyanaz a "véletlen" szám ugyanarra a csempére.
func pick(cell: Vector2i, count: int) -> int:
	return absi(hash(cell)) % count


# A jég, a futószalag és a lejtő cellái: ezek mellé nem kell szél.
func get_block_cells(group := "ground_block") -> Dictionary:
	var cells := {}

	for block: Node2D in get_tree().get_nodes_in_group(group):
		if not is_zero_approx(block.global_rotation):
			continue

		var origin := local_to_map(to_local(block.global_position + Vector2.ONE))

		for cell: Vector2i in block.get_ground_cells():
			cells[origin + cell] = true

	return cells


static func get_picture_set(for_look: int) -> TileSet:
	if tile_sets.has(for_look):
		return tile_sets[for_look]

	var source := TileSetAtlasSource.new()
	source.texture = Tema.SHEETS[for_look]
	source.texture_region_size = Vector2i.ONE * Tema.SHEET_TILE

	var used := CELLS.values() + TUFTS

	for list: Array in VARIANTS.values():
		used += list

	for index: int in used:
		var cell := Vector2i(
			index % Tema.SHEET_COLUMNS, index / Tema.SHEET_COLUMNS
		)

		if not source.has_tile(cell):
			source.create_tile(cell)

	var result := TileSet.new()
	result.tile_size = Vector2i.ONE * Tema.SHEET_TILE
	result.add_source(source, 0)
	tile_sets[for_look] = result
	return result
