extends Control

const HUD_H := 122
const FORE_H := 36
const TRAY_H := 188

var grid: GridView
var screens_ui: Control
var vignette: Control
var hud_day: Label
var hud_rank: Label
var hud_mana: Label
var hud_core: Label
var hud_xp: Label
var hud_rep: Label
var hud_danger: Label
var hud_grade: Label
var village_button: Button
var mote_button: Button
var xp_bar: ProgressBar
var forecast_label: Label
var stats_button: Button
var toast: Label
var hint: Label
var card_window: Control
var card_row: HBoxContainer
var card_offset := 0.0
var gates_button: Button
var shop_button: Button
var rest_button: Button
var build_tray: Control
var visit_tray: Control
var log_label: RichTextLabel
var floor_row: HBoxContainer
var speed_buttons: Dictionary = {}
var pause_button: Button
var selected_id := ""
var move_from := Vector3i(-1, -1, -1)
var radial_at := Vector3i(-1, -1, -1)
var press_pos := Vector2.ZERO
var press_last := Vector2.ZERO
var press_ms := 0
var pressing := false
var long_fired := false
var shown_phase := ""
var play_index := 0
var play_wait := 0.0
var play_speed := 1.0
var play_paused := false
var tray_hot: Array = []


func _ready() -> void:
	ArtBank.setup()
	theme = ArtBank.theme
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_ui()
	if OS.get_cmdline_user_args().has("--selftest"):
		return
	_sync(true)
	if OS.get_cmdline_user_args().has("--touch-check"):
		_touch_check()
	elif OS.get_cmdline_user_args().has("--screenshots"):
		_screenshots()


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color("120c18")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	vignette = Vignette.new()
	vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(vignette)

	var root := VBoxContainer.new()
	root.name = "Root"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	var hud := PanelContainer.new()
	hud.custom_minimum_size = Vector2(0, HUD_H)
	hud.add_theme_stylebox_override("panel", ArtBank.flat(Color("1c1424"), 0))
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hud)
	var hud_box := VBoxContainer.new()
	hud_box.add_theme_constant_override("separation", 0)
	hud.add_child(hud_box)
	var row1 := HBoxContainer.new()
	hud_box.add_child(row1)
	hud_day = _metric(row1, "Day 1", 20, Color("f4ecdc"))
	hud_rank = _metric(row1, "Rank G", 20, Color("c9a6ff"))
	hud_rank.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud_rank.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var row2 := HBoxContainer.new()
	hud_box.add_child(row2)
	hud_mana = _metric(row2, "Mana 0", 18, Color("f0c14a"))
	hud_core = _metric(row2, "Core 0", 18, Color("e07070"))
	hud_core.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud_core.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var row3 := HBoxContainer.new()
	hud_box.add_child(row3)
	hud_xp = _metric(row3, "XP 0", 16, Color("c9a6ff"))
	xp_bar = ProgressBar.new()
	xp_bar.custom_minimum_size = Vector2(180, 14)
	xp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	xp_bar.show_percentage = false
	xp_bar.max_value = 100
	row3.add_child(xp_bar)
	var row4 := HBoxContainer.new()
	hud_box.add_child(row4)
	hud_rep = _metric(row4, "Rep 0", 16, Color("7dcea0"))
	hud_danger = _metric(row4, "Danger 0", 16, Color("e07070"))
	hud_danger.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud_danger.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var row5 := HBoxContainer.new()
	row5.add_theme_constant_override("separation", 8)
	hud_box.add_child(row5)
	hud_grade = _metric(row5, "Hearth", 16, Color("f0c14a"))
	hud_grade.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	village_button = _gold_button("Camp · 6")
	village_button.custom_minimum_size = Vector2(168, 30)
	village_button.add_theme_font_size_override("font_size", 14)
	row5.add_child(village_button)
	mote_button = _gold_button("Mote")
	mote_button.custom_minimum_size = Vector2(96, 30)
	mote_button.add_theme_font_size_override("font_size", 14)
	row5.add_child(mote_button)

	var fore := PanelContainer.new()
	fore.custom_minimum_size = Vector2(0, FORE_H)
	fore.add_theme_stylebox_override("panel", ArtBank.flat(Color("241a2c"), 0))
	fore.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fore)
	var fore_row := HBoxContainer.new()
	fore.add_child(fore_row)
	forecast_label = _metric(fore_row, "Tonight", 14, Color("f4ecdc"))
	forecast_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	forecast_label.clip_text = true
	floor_row = HBoxContainer.new()
	floor_row.add_theme_constant_override("separation", 6)
	fore_row.add_child(floor_row)
	stats_button = _gold_button("Stats")
	stats_button.custom_minimum_size = Vector2(96, 30)
	stats_button.add_theme_font_size_override("font_size", 14)
	fore_row.add_child(stats_button)

	var host := Control.new()
	host.name = "GridHost"
	host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.resized.connect(_layout_grid)
	root.add_child(host)
	grid = preload("res://scripts/ui/grid_view.gd").new()
	grid.size = Vector2(Pathing.COLS * 96, Pathing.ROWS * 96)
	host.add_child(grid)

	build_tray = _make_build_tray()
	root.add_child(build_tray)
	visit_tray = _make_visit_tray()
	visit_tray.visible = false
	root.add_child(visit_tray)

	screens_ui = preload("res://scripts/ui/screens.gd").new()
	screens_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(screens_ui)
	var toast_panel := PanelContainer.new()
	toast_panel.name = "Toast"
	toast_panel.visible = false
	toast_panel.position = Vector2(70, 1160)
	toast_panel.size = Vector2(580, 48)
	toast_panel.add_theme_stylebox_override("panel", ArtBank.flat(Color("f0c14a"), 10))
	toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(toast_panel)
	toast = Label.new()
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	toast.add_theme_font_size_override("font_size", 16)
	toast.add_theme_color_override("font_color", Color("1a120c"))
	toast.set_anchors_preset(Control.PRESET_FULL_RECT)
	toast_panel.add_child(toast)
	_apply_safe_area()


func _make_build_tray() -> Control:
	var tray := PanelContainer.new()
	tray.custom_minimum_size = Vector2(0, TRAY_H)
	tray.add_theme_stylebox_override("panel", ArtBank.flat(Color("1c1424"), 0))
	tray.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	tray.add_child(box)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 8)
	box.add_child(buttons)
	shop_button = _gold_button("Design Shop")
	shop_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buttons.add_child(shop_button)
	gates_button = _gold_button("Open the Gates")
	gates_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buttons.add_child(gates_button)
	rest_button = _gold_button("Rest the halls")
	rest_button.visible = false
	rest_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buttons.add_child(rest_button)
	hint = Label.new()
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", Color("b3a394"))
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.text = "Tap a card, then a cell."
	box.add_child(hint)
	card_window = Control.new()
	card_window.custom_minimum_size = Vector2(0, 112)
	card_window.clip_contents = true
	card_window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(card_window)
	card_row = HBoxContainer.new()
	card_row.add_theme_constant_override("separation", 8)
	card_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_window.add_child(card_row)
	return tray


func _make_visit_tray() -> Control:
	var tray := PanelContainer.new()
	tray.custom_minimum_size = Vector2(0, TRAY_H)
	tray.add_theme_stylebox_override("panel", ArtBank.flat(Color("1c1424"), 0))
	tray.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	tray.add_child(box)
	var speeds := HBoxContainer.new()
	speeds.add_theme_constant_override("separation", 8)
	box.add_child(speeds)
	for label in ["1×", "2×", "4×", "Skip"]:
		var button := _gold_button(label)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		speeds.add_child(button)
		speed_buttons[label] = button
	pause_button = _gold_button("Pause")
	pause_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	speeds.add_child(pause_button)
	log_label = RichTextLabel.new()
	log_label.bbcode_enabled = false
	log_label.scroll_following = true
	log_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	log_label.custom_minimum_size = Vector2(0, 90)
	log_label.add_theme_font_size_override("normal_font_size", 15)
	log_label.add_theme_color_override("default_color", Color("f4ecdc"))
	log_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(log_label)
	return tray


func _metric(parent: Node, text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


func _gold_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.custom_minimum_size = Vector2(0, 52)
	button.add_theme_font_size_override("font_size", 16)
	button.add_theme_color_override("font_color", Color("1a120c"))
	button.add_theme_stylebox_override("normal", ArtBank.flat(Color("f0c14a"), 10))
	button.add_theme_stylebox_override("hover", ArtBank.flat(Color("ffd56a"), 10))
	button.add_theme_stylebox_override("pressed", ArtBank.flat(Color("c8962e"), 10))
	return button


func _apply_safe_area() -> void:
	var safe := DisplayServer.get_display_safe_area()
	var win := Vector2(DisplayServer.window_get_size())
	var vp := get_viewport().get_visible_rect().size
	if win.x < 2.0 or win.y < 2.0:
		return
	var scale := vp / win
	var left := maxf(4.0, safe.position.x * scale.x)
	var top := maxf(4.0, safe.position.y * scale.y)
	var right := maxf(4.0, (win.x - safe.end.x) * scale.x)
	var bottom := maxf(4.0, (win.y - safe.end.y) * scale.y)
	var root := get_node("Root")
	root.offset_left = left
	root.offset_top = top
	root.offset_right = -right
	root.offset_bottom = -bottom


func _layout_grid() -> void:
	var host := grid.get_parent() as Control
	if host == null:
		return
	var avail := host.size
	if avail.x < 10 or avail.y < 10:
		return
	var fit := minf(avail.x / (Pathing.COLS * 96.0), avail.y / (Pathing.ROWS * 96.0))
	fit = minf(fit, 1.0)
	grid.scale = Vector2(fit, fit)
	var drawn := Vector2(Pathing.COLS * 96.0, Pathing.ROWS * 96.0) * fit
	grid.position = (avail - drawn) * 0.5


func _process(delta: float) -> void:
	if pressing and not long_fired and Time.get_ticks_msec() - press_ms >= 450:
		if press_pos.distance_to(press_last) < 18.0:
			long_fired = true
			_long_press(press_pos)
	if Game.state == null or Game.state.phase != "visit" or play_paused:
		return
	play_wait -= delta * play_speed
	if play_wait > 0.0:
		return
	var events: Array = Game.state.night.get("events", [])
	if play_index >= events.size():
		_finish_playback()
		return
	var event: Dictionary = events[play_index]
	play_index += 1
	_present(event)
	play_wait = float(event.get("pause", 0.3))


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			pressing = true
			long_fired = false
			press_pos = touch.position
			press_last = touch.position
			press_ms = Time.get_ticks_msec()
		else:
			var moved := press_pos.distance_to(touch.position)
			var was_pressing := pressing
			pressing = false
			if was_pressing and not long_fired and moved < 22.0:
				_tap(touch.position)
			elif was_pressing and not long_fired and moved >= 48.0:
				_swipe(press_pos, touch.position)
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		press_last = drag.position
		if screens_ui._shop.visible:
			screens_ui.scroll_shop(drag.relative.y)
		elif screens_ui._board.visible:
			screens_ui.scroll_board(drag.relative.y)
		elif screens_ui._summary.visible:
			screens_ui.scroll_summary(drag.relative.y)
		elif _over_cards(drag.position) and Game.state.phase == "build":
			_scroll_cards(drag.relative.x)
		get_viewport().set_input_as_handled()


func _tap(point: Vector2) -> void:
	var act := str(screens_ui.hit(point))
	if act != "" and act != "block":
		_dispatch(act)
		return
	if act == "block" or screens_ui.any_modal():
		if screens_ui._radial.visible and act == "block":
			screens_ui.hide_radial()
		return
	if _hit_button(stats_button, point):
		screens_ui.show_dungeon(Game.state)
		return
	if _hit_button(village_button, point):
		screens_ui.show_village(Game.state)
		return
	if _hit_button(mote_button, point):
		Game.state.tips_enabled = not Game.state.tips_enabled
		Game.save()
		_sync(false)
		return
	if hud_grade.get_global_rect().has_point(point):
		screens_ui.show_grade(Game.state)
		return
	if forecast_label.get_global_rect().has_point(point):
		screens_ui.show_forecast(Game.state)
		return
	if Game.state.phase == "visit":
		_tap_visit(point)
		return
	if Game.state.phase != "build":
		return
	if _hit_button(shop_button, point):
		screens_ui.show_shop(Game.state)
		return
	if _hit_button(gates_button, point):
		_press_gates()
		return
	if rest_button.visible and _hit_button(rest_button, point):
		_apply(Game.state.rest_halls())
		return
	var floor_hit := _floor_tap(point)
	if floor_hit >= 0:
		grid.floor_index = floor_hit
		_sync(false)
		return
	var card := _card_at(point)
	if card != "":
		selected_id = "" if selected_id == card else card
		move_from = Vector3i(-1, -1, -1)
		_sync(false)
		return
	var cell: Vector2i = grid.cell_at_global(point)
	if cell.x >= 0:
		_tap_cell(cell)


func _tap_visit(point: Vector2) -> void:
	if _hit_button(pause_button, point):
		play_paused = not play_paused
		pause_button.text = "Play" if play_paused else "Pause"
		return
	if _hit_button(speed_buttons["Skip"], point):
		_finish_playback()
		return
	if _hit_button(speed_buttons["1×"], point):
		play_speed = 1.0
		return
	if _hit_button(speed_buttons["2×"], point):
		play_speed = 2.0
		return
	if _hit_button(speed_buttons["4×"], point):
		play_speed = 4.0
		return
	if grid.token_at_global(point) >= 0:
		_show_live_sheet()


func _dispatch(act: String) -> void:
	if act == "shop_close":
		screens_ui.hide_shop()
	elif act.begins_with("buy:"):
		if _apply(Game.state.buy_design(act.trim_prefix("buy:"))):
			screens_ui.show_shop(Game.state)
	elif act == "summary_continue":
		screens_ui._summary.visible = false
		_apply(Game.state.continue_from_summary())
	elif act.begins_with("upgrade:"):
		_apply(Game.state.choose_upgrade(act.trim_prefix("upgrade:")))
	elif act == "fail_restart":
		Game.state.restart_after_fail()
		Game.save()
		shown_phase = ""
		grid.floor_index = 0
		_sync(true)
	elif act == "info_close":
		screens_ui.hide_info()
	elif act == "board_close":
		screens_ui.hide_board()
	elif act == "slot_cancel":
		screens_ui.hide_slot()
	elif act.begins_with("slot:"):
		var picked := act.trim_prefix("slot:")
		screens_ui.hide_slot()
		if picked == "empty":
			_apply(Game.state.set_content(radial_at.x, radial_at.y, radial_at.z, ""))
		else:
			_apply(Game.state.set_content(radial_at.x, radial_at.y, radial_at.z, picked))
	elif act.begins_with("radial:"):
		_radial(act.trim_prefix("radial:"))


func _press_gates() -> void:
	if Pathing.gates_open(Game.state.floors):
		if _apply(Game.state.open_gates()):
			_begin_playback()
	else:
		if _apply(Game.state.end_day_without_visitors()):
			_begin_playback()


func _tap_cell(cell: Vector2i) -> void:
	var floor: int = grid.floor_index
	if move_from.x >= 0:
		_apply(Game.state.move_tile(move_from.x, move_from.y, move_from.z, cell.x, cell.y))
		move_from = Vector3i(-1, -1, -1)
		grid.marks.clear()
		return
	if selected_id != "":
		var design := Catalog.design(selected_id)
		var kind := str(design.get("kind", ""))
		var placed := Pathing.cell_of(Game.state.floors, floor, cell.x, cell.y)
		if kind == "tile":
			_apply(Game.state.place_tile(floor, cell.x, cell.y, selected_id))
		elif placed.is_empty():
			_toast("Place a hallway or room first.")
		elif kind == "trap" or kind == "monster":
			_apply(Game.state.set_content(floor, cell.x, cell.y, selected_id))
		return
	var placed2 := Pathing.cell_of(Game.state.floors, floor, cell.x, cell.y)
	if placed2.is_empty():
		return
	if str(placed2.get("kind", "")) in ["hallway", "room", "boss"]:
		_open_radial(floor, cell.x, cell.y)


func _open_radial(floor: int, col: int, row: int) -> void:
	radial_at = Vector3i(floor, col, row)
	grid.selected = Vector2i(col, row)
	var cell := Pathing.cell_of(Game.state.floors, floor, col, row)
	var content := str(cell.get("content", ""))
	var can_upgrade := false
	var upgrade_label := "Upgrade"
	if str(cell.get("kind", "")) == "boss":
		upgrade_label = "Warden II" if Game.state.boss_tier < 2 else "Warden II owned"
		can_upgrade = false
	elif content != "" and Catalog.upgrade_of.has(content):
		var nxt: String = Catalog.upgrade_of[content]
		can_upgrade = Game.state.owned.has(nxt)
		upgrade_label = "Upgrade %d" % Economy.upgrade_cost(content, nxt)
	var player_tile := str(cell.get("kind", "")) in ["hallway", "room"]
	var actions: Array = [
		{"id": "upgrade", "label": upgrade_label, "enabled": can_upgrade},
		{"id": "move", "label": "Move", "enabled": player_tile},
		{"id": "slot", "label": "Slot", "enabled": player_tile},
		{"id": "remove", "label": "Remove", "enabled": player_tile},
	]
	if str(cell.get("kind", "")) == "room" and int(cell.get("stars", 0)) >= 2:
		actions.append({"id": "promote", "label": "Promote", "enabled": true})
	var origin: Vector2 = grid.cell_center_global(col, row)
	screens_ui.show_radial(origin - screens_ui.global_position, actions)
	grid.queue_redraw()


func _radial(action: String) -> void:
	screens_ui.hide_radial()
	if action == "cancel":
		grid.selected = Vector2i(-1, -1)
		return
	if action == "upgrade":
		_apply(Game.state.upgrade_content(radial_at.x, radial_at.y, radial_at.z))
	elif action == "remove":
		_apply(Game.state.remove_tile(radial_at.x, radial_at.y, radial_at.z))
		grid.selected = Vector2i(-1, -1)
	elif action == "move":
		move_from = radial_at
		selected_id = ""
		_mark_move_targets()
		_toast("Tap a connected empty cell.")
	elif action == "slot":
		_open_slot()
	elif action == "promote":
		_apply(Game.state.promote_monster(radial_at.x, radial_at.y, radial_at.z))
		grid.selected = Vector2i(-1, -1)
	grid.queue_redraw()


func _open_slot() -> void:
	var cell := Pathing.cell_of(Game.state.floors, radial_at.x, radial_at.y, radial_at.z)
	var want := "trap" if str(cell.get("kind", "")) == "hallway" else "monster"
	var options: Array = [{"id": "empty", "label": "Empty the slot"}]
	for id in Game.state.tray_ids():
		var design := Catalog.design(id)
		if str(design.get("kind", "")) != want:
			continue
		options.append({
			"id": id,
			"label": "%s · %d mana" % [design.get("name", id), int(design.get("placement_cost", 0))],
		})
	screens_ui.show_slot(options)


func _mark_move_targets() -> void:
	grid.marks.clear()
	for row in Pathing.ROWS:
		for col in Pathing.COLS:
			if not Pathing.cell_of(Game.state.floors, move_from.x, col, row).is_empty():
				continue
			if Pathing.adjacent_to_network(Game.state.floors, move_from.x, col, row, Vector3i(move_from.x, move_from.y, move_from.z)):
				grid.marks.append(Vector2i(col, row))
	grid.queue_redraw()


func _long_press(point: Vector2) -> void:
	if screens_ui.any_modal():
		return
	if Game.state.phase == "visit":
		if grid.token_at_global(point) >= 0:
			_show_live_sheet()
		return
	if Game.state.phase != "build":
		return
	var cell: Vector2i = grid.cell_at_global(point)
	if cell.x < 0:
		return
	var info := _info_for(grid.floor_index, cell.x, cell.y)
	if info == "":
		return
	var bits := info.split("|", false, 1)
	screens_ui.show_info(bits[0], bits[1] if bits.size() > 1 else "")


func _info_for(floor: int, col: int, row: int) -> String:
	var cell := Pathing.cell_of(Game.state.floors, floor, col, row)
	if cell.is_empty():
		return "Empty cell|Tiles must touch the entrance's network. The core only opens toward the Boss Room."
	var kind := str(cell.get("kind", ""))
	var content := str(cell.get("content", ""))
	var title := kind.capitalize()
	var body := ""
	match kind:
		"entrance":
			body = "Parties enter here. This tile is fixed."
		"landing":
			body = "The stair from the floor above. Fixed."
		"stairs":
			body = "Down to the next floor. Fixed. Parties that reach it continue below."
		"boss":
			var stats := Economy.boss_stats(Game.state.boss_tier, Game.state.promoted)
			title = str(stats["title"])
			body = "HP %d · damage %d.\nEvery party must beat the boss room to touch the core." % [int(stats["hp"]), int(stats["dmg"])]
			if str(Game.state.promoted.get("name", "")) != "":
				body += "\n%s leads here, added onto the Warden." % str(Game.state.promoted.get("name", ""))
		"core":
			title = "Dungeon Core"
			body = "HP %d/%d. A party that beats the Warden attacks it. It fully regenerates each dawn. If it hits 0, the run ends." % [Game.state.core_hp, Game.state.core_hp_max]
		"hallway", "room":
			var tile_id := "hallway" if kind == "hallway" else "room"
			var tile := Catalog.design(tile_id)
			body = str(tile.get("blurb", ""))
			body += "\nPlacement %d · remove refunds %d." % [int(tile.get("placement_cost", 0)), Economy.refund(int(tile.get("placement_cost", 0)))]
			if content != "":
				var spec := Catalog.design(content)
				title = str(spec.get("name", content))
				body += "\n\n%s\nUpkeep %d / day." % [spec.get("blurb", ""), Economy.content_upkeep(content, int(Game.state.upgrades.get("lean_upkeep", 0)))]
				if kind == "room":
					body += " Group of %d." % int(cell.get("count", 1))
					body += "\nStars %d · monster XP %d." % [int(cell.get("stars", 0)), int(cell.get("mxp", 0))]
					if int(cell.get("stars", 0)) >= 2:
						body += "\nTwo stars. Promote sends them to lead the boss room."
			else:
				body += "\nSlot is empty."
		_:
			body = kind
	return "%s|%s" % [title, body]


func _sync(force_phase: bool) -> void:
	var state := Game.state
	if state == null:
		return
	hud_day.text = "Day %d" % state.day
	hud_rank.text = "Rank %s%s" % [state.rank, " · v0 done" if state.v0_complete else ""]
	hud_mana.text = "Mana %d" % state.mana
	hud_core.text = "Core %d/%d" % [state.core_hp, state.core_hp_max]
	var ev := RankRules.evaluate(state.view())
	var need := int(ev.get("xp_need", state.core_xp if state.core_xp > 0 else 1))
	if str(ev.get("next", "")) == "":
		hud_xp.text = "XP %d · D" % state.core_xp
		xp_bar.max_value = 1
		xp_bar.value = 1
	else:
		var trial := RankRules.trial_text(state.view(), str(ev["next"]))
		hud_xp.text = "XP %d/%d%s" % [state.core_xp, need, "" if trial == "" else "  " + trial]
		xp_bar.max_value = maxi(1, need)
		xp_bar.value = mini(state.core_xp, need)
	hud_rep.text = "Rep %d" % state.reputation
	hud_danger.text = "Danger %d" % state.danger
	hud_grade.text = Economy.grade_name(state.guild_grade)
	var stage := Economy.village_info(state.village_days)
	village_button.text = "%s · %d" % [str(stage.get("name", "Camp")), int(stage.get("pop", 0))]
	mote_button.text = "Mote" if state.tips_enabled else "Mote off"
	grid.boss_name = str(state.promoted.get("name", ""))
	forecast_label.text = _forecast_text(state)
	vignette.level = clampf(float(state.danger) / 100.0, 0.0, 1.0) * 0.72
	vignette.queue_redraw()
	grid.floors = state.floors
	grid.boss_tier = state.boss_tier
	if state.phase != "visit":
		grid.core_hp = state.core_hp
	grid.queue_redraw()
	_rebuild_floors(state)
	_rebuild_cards(state)
	var gates := state.can_open_gates()
	var quiet := Economy.starvation_warning(state.starvation_days)
	var watch := Economy.grade_warning(state.guild_grade)
	var hype := Economy.interest_warning(state.interest)
	var mote := Economy.companion_tip(state.floors, state.rival) if state.tips_enabled else ""
	rest_button.visible = state.phase == "build" and state.starvation_days > 0
	var base := str(gates.reason)
	if gates.ok:
		gates_button.text = "Open the Gates"
		base = "No timer. Upkeep %d, dawn +%d." % [Economy.total_upkeep(state.floors, int(state.upgrades.get("lean_upkeep", 0))), int(Catalog.econ("daily_trickle"))]
	else:
		gates_button.text = "End the day"
	if selected_id != "":
		hint.text = "Selected %s. Tap a cell, or the card again to cancel." % Catalog.design(selected_id).get("name", selected_id)
	elif quiet != "":
		hint.text = quiet
	elif watch != "":
		hint.text = watch
	elif hype != "":
		hint.text = hype
	elif mote != "":
		hint.text = mote
	else:
		hint.text = base
	build_tray.visible = state.phase == "build"
	visit_tray.visible = state.phase == "visit"
	if force_phase or state.phase != shown_phase:
		_enter_phase(state.phase)
		shown_phase = state.phase
	_layout_grid()


func _enter_phase(phase: String) -> void:
	screens_ui.hide_shop()
	screens_ui.hide_info()
	screens_ui.hide_slot()
	screens_ui.hide_radial()
	screens_ui.hide_board()
	screens_ui._summary.visible = false
	screens_ui._rank.visible = false
	screens_ui._fail.visible = false
	if phase == "summary":
		screens_ui.show_summary(Game.state)
	elif phase == "rankup":
		screens_ui.show_rank(Game.state)
	elif phase == "fail":
		screens_ui.show_fail(Game.state)
	elif phase == "build":
		grid.clear_tokens()
		grid.floor_index = mini(grid.floor_index, Game.state.floors.size() - 1)


func _begin_playback() -> void:
	play_index = 0
	play_wait = 0.15
	play_speed = 1.0
	play_paused = false
	pause_button.text = "Pause"
	log_label.clear()
	grid.clear_tokens()
	grid.core_hp = int(Game.state.night.get("core_hp_before", Game.state.core_hp))
	var events: Array = Game.state.night.get("events", [])
	if events.is_empty():
		_log("The gates open onto an empty night.")
		play_wait = 0.4


func _present(event: Dictionary) -> void:
	grid.floor_index = int(event.get("floor", grid.floor_index))
	if event.has("core_hp"):
		grid.core_hp = int(event["core_hp"])
	var tokens: Array = event.get("tokens", [])
	if not tokens.is_empty():
		var placed: Array = []
		for token in tokens:
			placed.append({
				"col": int(event.get("col", 2)),
				"row": int(event.get("row", 0)),
				"cls": str(token.get("cls", "warrior")),
				"hp": float(token.get("hp", 1.0)),
				"floor": int(event.get("floor", 0)),
			})
		grid.sync_tokens(placed)
	var text := str(event.get("text", ""))
	if text != "":
		_log(text)
	grid.queue_redraw()


func _finish_playback() -> void:
	if Game.state.phase != "visit":
		return
	play_paused = true
	_apply(Game.state.finish_playback())


func _log(line: String) -> void:
	log_label.add_text(line + "\n")


func _forecast_text(state: GameState) -> String:
	var prefix := ""
	if state.guild_grade == "oath":
		prefix = "Guild oath. "
	elif state.guild_grade == "march":
		prefix = "Guild march. "
	if str(state.rival.get("kind", "")) == "draw" and int(state.rival.get("days", 0)) > 0:
		prefix += "%s draws visitors. " % str(state.rival.get("name", "A rival"))
	elif str(state.rival.get("kind", "")) == "challenge" and not bool(state.rival.get("resolved", false)):
		prefix += "%s's mark %d. " % [str(state.rival.get("name", "A rival")), int(state.rival.get("goal", 0))]
	if state.forecast.is_empty():
		return prefix + "Tonight: no visitors."
	var bits: PackedStringArray = []
	for party in state.forecast:
		var members: Array = party.get("members", [])
		if members.is_empty():
			continue
		var lead: Dictionary = members[0]
		var group: Dictionary = party
		var level := int(group.get("level", Economy.band_level(str(group.get("band", "novice")))))
		var tag := "RAID " if bool(group.get("raid", false)) else ""
		bits.append("%sLv%d %s %s ×%d" % [tag, level, str(group.get("band", "")), str(lead.get("cls", "")), members.size()])
	return prefix + "Tonight: " + ", ".join(bits)


func _show_live_sheet() -> void:
	var events: Array = Game.state.night.get("events", [])
	var index := play_index - 1
	if index < 0 or index >= events.size():
		return
	var event: Dictionary = events[index]
	if not event.has("sheet"):
		return
	var sheet: Dictionary = event["sheet"]
	screens_ui.show_sheet(sheet)


func _rebuild_cards(state: GameState) -> void:
	if state.phase != "build":
		return
	for child in card_row.get_children():
		child.queue_free()
	for id in state.tray_ids():
		var design := Catalog.design(id)
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(104, 104)
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var selected: bool = str(id) == selected_id
		card.add_theme_stylebox_override("panel", ArtBank.flat(Color("4a3a22") if selected else Color("2a2233"), 10, Color("f0c14a") if selected else Color(0, 0, 0, 0), 3 if selected else 0))
		var box := VBoxContainer.new()
		card.add_child(box)
		var icon := TextureRect.new()
		icon.custom_minimum_size = Vector2(52, 52)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture = ArtBank.tex("icons", str(design.get("icon", "")))
		if icon.texture == null:
			icon.texture = ArtBank.tex("tiles", str(design.get("icon", "")))
		box.add_child(icon)
		var name := Label.new()
		name.text = str(design.get("name", id))
		name.add_theme_font_size_override("font_size", 12)
		name.add_theme_color_override("font_color", Color("f4ecdc"))
		name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(name)
		var cost := Label.new()
		cost.text = "%d" % int(design.get("placement_cost", 0))
		cost.add_theme_font_size_override("font_size", 12)
		cost.add_theme_color_override("font_color", Color("f0c14a"))
		cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(cost)
		card.set_meta("design", id)
		card_row.add_child(card)
	card_row.position.x = card_offset


func _rebuild_floors(state: GameState) -> void:
	for child in floor_row.get_children():
		child.queue_free()
	if state.floors.size() < 2:
		return
	for index in state.floors.size():
		var button := _gold_button("F%d" % (index + 1))
		button.custom_minimum_size = Vector2(64, 32)
		if index == grid.floor_index:
			button.modulate = Color("ffffff")
		else:
			button.modulate = Color(1, 1, 1, 0.55)
		button.set_meta("floor", index)
		floor_row.add_child(button)


func _card_at(point: Vector2) -> String:
	for card in card_row.get_children():
		if card.get_global_rect().has_point(point):
			return str(card.get_meta("design", ""))
	return ""


func _floor_tap(point: Vector2) -> int:
	for button in floor_row.get_children():
		if button.get_global_rect().has_point(point):
			return int(button.get_meta("floor", -1))
	return -1


func _over_cards(point: Vector2) -> bool:
	return card_window.get_global_rect().has_point(point)


func _scroll_cards(dx: float) -> void:
	var width := 0.0
	for card in card_row.get_children():
		width += 112.0
	var limit := maxf(0.0, width - card_window.size.x)
	card_offset = clampf(card_offset + dx, -limit, 0.0)
	card_row.position.x = card_offset


func _hit_button(button: Button, point: Vector2) -> bool:
	return button != null and button.visible and button.get_global_rect().has_point(point)


func _swipe(start: Vector2, end: Vector2) -> void:
	if Game.state.phase != "build" or Game.state.floors.size() < 2:
		return
	if screens_ui.any_modal():
		return
	var delta := end - start
	if absf(delta.y) < 56.0 or absf(delta.y) < absf(delta.x):
		return
	if not Rect2(grid.global_position, grid.size * grid.scale).has_point(start):
		return
	if delta.y > 0:
		grid.floor_index = maxi(0, grid.floor_index - 1)
	else:
		grid.floor_index = mini(Game.state.floors.size() - 1, grid.floor_index + 1)
	_sync(false)


func _apply(result: Dictionary) -> bool:
	if not bool(result.get("ok", false)):
		_toast(str(result.get("reason", "Can't do that.")))
		return false
	Game.save()
	_sync(false)
	return true


func _toast(text: String) -> void:
	if text == "":
		return
	toast.text = text
	toast.get_parent().visible = true
	var tween := create_tween()
	tween.tween_interval(1.4)
	tween.tween_callback(func(): toast.get_parent().visible = false)


class Vignette extends Control:
	var level := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if level <= 0.01:
			return
		var edge := Color(0.55, 0.02, 0.05, level)
		draw_rect(Rect2(0, 0, size.x, 36), edge)
		draw_rect(Rect2(0, size.y - 36, size.x, 36), edge)
		draw_rect(Rect2(0, 0, 28, size.y), edge)
		draw_rect(Rect2(size.x - 28, 0, 28, size.y), edge)


func _touch_check() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	_layout_grid()
	await get_tree().process_frame
	var card := _card_node("hallway")
	if card == null:
		_touch_fail("hallway card missing")
		return
	var before: int = Game.state.mana
	var card_at: Vector2 = card.get_global_rect().get_center()
	var cell_at: Vector2 = grid.cell_center_global(2, 1)
	await _fake_tap(card_at)
	await _fake_tap(cell_at)
	await get_tree().process_frame
	var placed := Pathing.cell_of(Game.state.floors, 0, 2, 1)
	if str(placed.get("kind", "")) != "hallway" or Game.state.mana != before - 5:
		_touch_fail("tap-place failed kind=%s mana=%s" % [placed.get("kind", ""), Game.state.mana])
		return
	pressing = true
	long_fired = false
	press_pos = grid.cell_center_global(2, 1)
	press_last = press_pos
	press_ms = Time.get_ticks_msec() - 500
	await get_tree().process_frame
	if not screens_ui._info.visible:
		_touch_fail("long-press info did not open")
		return
	print("TOUCH_CHECK_OK")
	get_tree().quit(0)


func _card_node(id: String) -> Control:
	for card in card_row.get_children():
		if str(card.get_meta("design", "")) == id:
			return card
	return null


func _fake_tap(point: Vector2) -> void:
	var screen_xform := get_viewport().get_screen_transform()
	var injected: Vector2 = screen_xform * point
	var down := InputEventScreenTouch.new()
	down.position = injected
	down.pressed = true
	down.index = 0
	get_viewport().push_input(down)
	await get_tree().process_frame
	var up := InputEventScreenTouch.new()
	up.position = injected
	up.pressed = false
	up.index = 0
	get_viewport().push_input(up)
	await get_tree().process_frame
	await get_tree().process_frame


func _touch_fail(reason: String) -> void:
	print("TOUCH_CHECK_FAIL ", reason)
	get_tree().quit(1)


func _screenshots() -> void:
	var dir := "/opt/cursor/artifacts/screenshots"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--screenshots="):
			dir = arg.trim_prefix("--screenshots=")
	DirAccess.make_dir_recursive_absolute(dir)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(720, 1280))
	await get_tree().process_frame
	await get_tree().process_frame
	_layout_grid()
	Game.state.note_absorb("rogue", 1)
	Game.state.note_absorb("warrior", 1)
	_sync(true)
	screens_ui.show_shop(Game.state)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	if screens_ui.shop_content != null:
		screens_ui.shop_content.position.y = -416.0
	await get_tree().process_frame
	await _capture(dir.path_join("08-absorb.png"))
	screens_ui.hide_shop()
	_dress_for_shot()
	_sync(true)
	_layout_grid()
	await _capture(dir.path_join("01-build.png"))
	await _capture(dir.path_join("09-evolved.png"))
	screens_ui.show_village(Game.state)
	await get_tree().process_frame
	await get_tree().process_frame
	await _capture(dir.path_join("10-village.png"))
	screens_ui.hide_board()
	screens_ui.show_dungeon(Game.state)
	await get_tree().process_frame
	await get_tree().process_frame
	await _capture(dir.path_join("04-stats.png"))
	screens_ui.hide_board()
	screens_ui.show_forecast(Game.state)
	await get_tree().process_frame
	await get_tree().process_frame
	await _capture(dir.path_join("05-party.png"))
	screens_ui.hide_board()
	await get_tree().process_frame
	if _apply(Game.state.open_gates()):
		_begin_playback()
		for _i in 8:
			if play_index >= 6:
				break
			await get_tree().process_frame
			play_wait = 0.0
		await get_tree().process_frame
		await _capture(dir.path_join("02-night.png"))
		_show_live_sheet()
		await get_tree().process_frame
		await get_tree().process_frame
		await _capture(dir.path_join("06-night-party.png"))
		screens_ui.hide_board()
		_finish_playback()
		await get_tree().process_frame
		await get_tree().process_frame
		await _capture(dir.path_join("07-summary.png"))
		await _capture(dir.path_join("11-recap.png"))
	screens_ui._summary.visible = false
	shown_phase = Game.state.phase
	screens_ui.show_shop(Game.state)
	await get_tree().process_frame
	await get_tree().process_frame
	await _capture(dir.path_join("03-shop.png"))
	print("SCREENSHOTS_OK ", dir)
	get_tree().quit(0)


func _dress_for_shot() -> void:
	Game.state.mana += 260
	for row in range(1, 8):
		Game.state.place_tile(0, 2, row, "hallway")
	Game.state.set_content(0, 2, 3, "spike")
	Game.state.place_tile(0, 1, 4, "room")
	Game.state.set_content(0, 1, 4, "slime")
	Game.state.place_tile(0, 3, 5, "room")
	Game.state.set_content(0, 3, 5, "slime")
	Game.state.note_absorb("rogue", 2)
	Game.state.buy_design("net")
	Game.state.set_content(0, 2, 5, "net")
	Game.state.grant_monster_xp(0, 1, 4, 50)
	Game.state.grant_monster_xp(0, 3, 5, 50)
	Game.state.promote_monster(0, 3, 5)
	Game.state.village_days = 7


func _capture(path: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var err := image.save_png(path)
	print("shot ", path, " ", err, " ", image.get_width(), "x", image.get_height())
