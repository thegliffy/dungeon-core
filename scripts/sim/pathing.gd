extends RefCounted
class_name Pathing

const COLS := 5
const ROWS := 10
const DIRS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]


static func key(col: int, row: int) -> String:
	return "%d,%d" % [col, row]


static func cell_of(floors: Array, floor: int, col: int, row: int) -> Dictionary:
	if floor < 0 or floor >= floors.size():
		return {}
	var cells: Dictionary = floors[floor]["cells"]
	var id := key(col, row)
	if not cells.has(id):
		return {}
	return cells[id]


static func is_walkable(kind: String) -> bool:
	return kind in ["entrance", "hallway", "room", "boss", "stairs", "landing"]


static func is_network(kind: String) -> bool:
	return is_walkable(kind)


static func neighbors(floors: Array, floor: int, col: int, row: int) -> Array:
	var found: Array = []
	var here := cell_of(floors, floor, col, row)
	if here.is_empty():
		return found
	for dir in DIRS:
		var nc: int = col + int(dir.x)
		var nr: int = row + int(dir.y)
		if nc < 0 or nr < 0 or nc >= COLS or nr >= ROWS:
			continue
		var nxt := cell_of(floors, floor, nc, nr)
		if nxt.is_empty() or not is_walkable(str(nxt.get("kind", ""))):
			continue
		found.append(Vector3i(floor, nc, nr))
	if str(here.get("kind", "")) == "stairs" and floor + 1 < floors.size():
		var landing := cell_of(floors, floor + 1, 2, 0)
		if str(landing.get("kind", "")) == "landing":
			found.append(Vector3i(floor + 1, 2, 0))
	if str(here.get("kind", "")) == "landing" and floor > 0:
		var stairs := cell_of(floors, floor - 1, 2, 8)
		if str(stairs.get("kind", "")) == "stairs":
			found.append(Vector3i(floor - 1, 2, 8))
	return found


static func boss_cell(floors: Array) -> Vector3i:
	for floor in range(floors.size() - 1, -1, -1):
		var cells: Dictionary = floors[floor]["cells"]
		for id in cells.keys():
			if str(cells[id].get("kind", "")) == "boss":
				var bits: PackedStringArray = str(id).split(",")
				return Vector3i(floor, int(bits[0]), int(bits[1]))
	return Vector3i(-1, -1, -1)


static func entrance_cell(floors: Array) -> Vector3i:
	return Vector3i(0, 2, 0)


static func path_exists(floors: Array, start: Vector3i, goal: Vector3i) -> bool:
	return not find_path(floors, start, goal).is_empty()


static func gates_open(floors: Array) -> bool:
	var boss := boss_cell(floors)
	if boss.x < 0:
		return false
	return path_exists(floors, entrance_cell(floors), boss)


static func find_path(floors: Array, start: Vector3i, goal: Vector3i, weight := Callable()) -> Array:
	if start == goal:
		return [start]
	var start_id := _id(start)
	var goal_id := _id(goal)
	var dist := {start_id: 0}
	var prev := {}
	var open: Array = [start]
	while not open.is_empty():
		var best_i := 0
		var best_d: int = dist[_id(open[0])]
		for i in range(1, open.size()):
			var d: int = dist[_id(open[i])]
			if d < best_d:
				best_d = d
				best_i = i
		var current: Vector3i = open[best_i]
		open.remove_at(best_i)
		if _id(current) == goal_id:
			break
		for nxt in neighbors(floors, current.x, current.y, current.z):
			var step: Vector3i = nxt
			var extra := 10
			if weight.is_valid():
				extra = int(weight.call(step))
			var nd: int = dist[_id(current)] + extra
			var nid := _id(step)
			if not dist.has(nid) or nd < int(dist[nid]):
				dist[nid] = nd
				prev[nid] = current
				if not open.has(step):
					open.append(step)
	if not dist.has(goal_id):
		return []
	var path: Array = [goal]
	var cursor := goal_id
	while cursor != start_id:
		var before: Vector3i = prev[cursor]
		path.push_front(before)
		cursor = _id(before)
	return path


static func adjacent_to_network(floors: Array, floor: int, col: int, row: int, ignore: Vector3i = Vector3i(-99, -99, -99)) -> bool:
	for dir in DIRS:
		var nc: int = col + int(dir.x)
		var nr: int = row + int(dir.y)
		if Vector3i(floor, nc, nr) == ignore:
			continue
		var cell := cell_of(floors, floor, nc, nr)
		if not cell.is_empty() and is_network(str(cell.get("kind", ""))):
			return true
	if floor > 0 and col == 2 and row == 0:
		var stairs := cell_of(floors, floor - 1, 2, 8)
		if str(stairs.get("kind", "")) == "stairs" and ignore != Vector3i(floor - 1, 2, 8):
			return true
	return false


static func _id(cell: Vector3i) -> String:
	return "%d:%d,%d" % [cell.x, cell.y, cell.z]
