extends RefCounted

# A pálya témái (füves, barlangos, romos, égi, erdei, fagyos, lávás) és a hozzájuk tartozó közös képek, színek.
# A témát a pálya TileMapLayere (talaj.gd) adja meg, minden más tőle kérdezi le.

enum Look { GRASS, CAVE, RUINS, SKY, FOREST, FROZEN, LAVA }

const TILE := 32
# A képek négyszer olyan részletesek, mint a pálya pixelei.
const SHEET_TILE := 128
const SHEET_COLUMNS := 12

const SHEETS: Array[Texture2D] = [
	preload("res://assets/palya/csempek_fuves.png"),
	preload("res://assets/palya/csempek_barlang.png"),
	preload("res://assets/palya/csempek_romok.png"),
	preload("res://assets/palya/csempek_eg.png"),
	preload("res://assets/palya/csempek_erdo.png"),
	preload("res://assets/palya/csempek_fagy.png"),
	preload("res://assets/palya/csempek_lava.png"),
]
# A föld belsejének színe, ugyanaz, mint a csempéken.
const DEEP_COLORS: Array[Color] = [
	Color("1d1530"), Color("10112a"), Color("211a33"), Color("543240"), Color("30264a"),
	Color("1c2750"),
	Color("22152c"),
]
const INK := Color("0a0b1a")
const OUTLINE_WIDTH := 2.0


# Melyik témájú pályán van a node. Pálya nélkül füves.
static func get_look(node: Node) -> int:
	if not node.is_inside_tree():
		return Look.GRASS

	var ground := node.get_tree().get_first_node_in_group("ground")
	return ground.look if ground != null else Look.GRASS


# A csempe helye a képen.
static func get_region(index: int) -> Rect2:
	var cell := Vector2(index % SHEET_COLUMNS, index / SHEET_COLUMNS)
	return Rect2(cell * SHEET_TILE, Vector2.ONE * SHEET_TILE)
