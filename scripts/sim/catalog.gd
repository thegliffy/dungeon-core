extends RefCounted
class_name Catalog

static var designs: Dictionary = {}
static var design_order: Array = []
static var ranks: Dictionary = {}
static var rank_order: Array = []
static var upgrades: Dictionary = {}
static var economy: Dictionary = {}
static var adventurers: Dictionary = {}
static var upgrade_of: Dictionary = {}
static var gear: Array = []
static var loaded: bool = false


static func load_all() -> void:
	if loaded:
		return
	var design_doc: Dictionary = _read("res://data/designs.json")
	designs.clear()
	design_order.clear()
	upgrade_of.clear()
	for entry in design_doc["designs"]:
		var design: Dictionary = entry
		designs[str(design["id"])] = design
		design_order.append(str(design["id"]))
		if design.has("upgrades_from"):
			upgrade_of[str(design["upgrades_from"])] = str(design["id"])
	var rank_doc: Dictionary = _read("res://data/ranks.json")
	rank_order = rank_doc["order"]
	ranks = rank_doc["ranks"]
	upgrades = rank_doc["upgrades"]
	economy = _read("res://data/economy.json")
	adventurers = _read("res://data/adventurers.json")
	var gear_doc: Dictionary = _read("res://data/gear.json")
	gear = gear_doc.get("items", [])
	loaded = true


static func design(id: String) -> Dictionary:
	load_all()
	if not designs.has(id):
		return {}
	return designs[id]


static func econ(key: String):
	load_all()
	return economy[key]


static func rank_index(rank: String) -> int:
	load_all()
	return rank_order.find(rank)


static func next_rank(rank: String) -> String:
	var index := rank_index(rank)
	if index < 0 or index + 1 >= rank_order.size():
		return ""
	var nxt: String = rank_order[index + 1]
	if not ranks.has(nxt):
		return ""
	return nxt


static func _read(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("Missing data file %s" % path)
		return {}
	var parsed = JSON.parse_string(file.get_as_text())
	file.close()
	return _ints(parsed)


static func _ints(value):
	if value is float:
		if is_equal_approx(value, round(value)):
			return int(round(value))
		return value
	if value is Array:
		var copied: Array = []
		for item in value:
			copied.append(_ints(item))
		return copied
	if value is Dictionary:
		var copied := {}
		for key in value.keys():
			copied[key] = _ints(value[key])
		return copied
	return value
