extends Control

const HUD_H := 170
const FORE_H := 88
const TICKER_H := 56
const TRAY_H := 268
const TIPS: Array = [
	"Mote: Tap a card, then a tile, to build.",
	"Mote: Open a path to the Boss Room. Parties arrive on the countdown.",
	"Mote: Traps and rooms finish after a few seconds.",
	"Mote: Log, up top, keeps what just happened.",
	"Mote: Fill the Boss Chest if you want a happy exit.",
	"Mote: Pause anytime. Rest the halls if mana runs dry.",
]

var grid: GridView
var screens_ui: Control
var vignette: Control
var hud_day: Label
var hud_rank: Label
var hud_mana: Label
var hud_core: Label
var hud_rep: Label
var hud_grade: Label
var interest_meter: MeterBar
var danger_meter: MeterBar
var xp_meter: MeterBar
var village_button: Button
var mote_button: Button
var forecast_label: Label
var stats_button: Button
var log_button: Button
var more_button: Button
var hoard_button: Button
var ticker: Control
var ticker_labels: Array = []
var toast: Label
var hint: Label
var card_window: Control
var card_row: HBoxContainer
var card_offset := 0.0
var gates_button: Button
var shop_button: Button
var remove_button: Button
var rest_button: Button
var build_tray: Control
var visit_tray: Control
var log_label: RichTextLabel
var floor_row: HBoxContainer
var speed_buttons: Dictionary = {}
var pause_button: Button
var selected_id := ""
var remove_armed := false
var pending_remove := Vector3i(-1, -1, -1)
var info_at := Vector3i(-1, -1, -1)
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
var map_zoom := -1.0
var pan_origin := Vector2.ZERO
var pan_anchor := Vector2.ZERO
var gesture_grid := false
var map_dragging := false
var pinch := false
var pinch_dist := 1.0
var pinch_zoom := 1.0
var pinch_world := Vector2.ZERO
var fingers: Dictionary = {}


func _ready() -> void:
	ArtBank.setup()
	theme = ArtBank.theme
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_ui()
	AudioBank.setup(self)
	if Game.state != null:
		AudioBank.bind(Game.state)
	if OS.get_cmdline_user_args().has("--selftest"):
		return
	_sync(true)
	if Game.state != null and Game.state.save_notice != "":
		_toast(Game.state.save_notice)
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
	var meters := HBoxContainer.new()
	meters.add_theme_constant_override("separation", 6)
	meters.custom_minimum_size = Vector2(0, 56)
	hud_box.add_child(meters)
	var side := VBoxContainer.new()
	side.custom_minimum_size = Vector2(118, 56)
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	meters.add_child(side)
	hud_day = _metric(side, "0:00", 16, Color("f4ecdc"))
	hud_mana = _metric(side, "Mana 0", 16, Color("f0c14a"))
	interest_meter = MeterBar.new()
	interest_meter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meters.add_child(interest_meter)
	danger_meter = MeterBar.new()
	danger_meter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meters.add_child(danger_meter)
	xp_meter = MeterBar.new()
	xp_meter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meters.add_child(xp_meter)
	var meta := HBoxContainer.new()
	meta.add_theme_constant_override("separation", 8)
	meta.custom_minimum_size = Vector2(0, 22)
	hud_box.add_child(meta)
	hud_rank = _metric(meta, "Rank G", 15, Color("c9a6ff"))
	hud_core = _metric(meta, "Core 0", 15, Color("e07070"))
	hud_core.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud_core.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud_rep = _metric(meta, "Rep 0", 15, Color("7dcea0"))
	hud_grade = _metric(meta, "Hearth", 15, Color("f0c14a"))
	hud_grade.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud_grade.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	village_button = _gold_button("Camp")
	mote_button = _gold_button("Mote")
	var stats_row := HBoxContainer.new()
	stats_row.add_theme_constant_override("separation", 8)
	hud_box.add_child(stats_row)
	log_button = _gold_button("Log")
	log_button.icon = _log_icon()
	log_button.expand_icon = true
	log_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	log_button.add_theme_constant_override("icon_max_width", 22)
	log_button.add_theme_font_size_override("font_size", 16)
	log_button.custom_minimum_size = Vector2(0, 88)
	log_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats_row.add_child(log_button)
	stats_button = _gold_button("Stats")
	stats_button.icon = _stats_icon()
	stats_button.expand_icon = true
	stats_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats_button.add_theme_constant_override("icon_max_width", 28)
	stats_button.add_theme_font_size_override("font_size", 18)
	stats_button.custom_minimum_size = Vector2(0, 88)
	stats_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats_row.add_child(stats_button)
	more_button = _gold_button("More")
	more_button.custom_minimum_size = Vector2(0, 88)
	more_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats_row.add_child(more_button)

	var fore := PanelContainer.new()
	fore.custom_minimum_size = Vector2(0, FORE_H)
	fore.add_theme_stylebox_override("panel", ArtBank.flat(Color("241a2c"), 0))
	fore.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fore)
	var fore_row := HBoxContainer.new()
	fore.add_child(fore_row)
	forecast_label = _metric(fore_row, "Next party", 20, Color("f4ecdc"))
	forecast_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	forecast_label.clip_text = true
	floor_row = HBoxContainer.new()
	floor_row.add_theme_constant_override("separation", 6)
	fore_row.add_child(floor_row)
	hoard_button = _gold_button("Hoard")

	var host := Control.new()
	host.name = "GridHost"
	host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.clip_contents = true
	host.resized.connect(_layout_grid)
	root.add_child(host)
	grid = preload("res://scripts/ui/grid_view.gd").new()
	grid.size = Vector2(Pathing.COLS * 96, Pathing.ROWS * 96)
	host.add_child(grid)

	ticker = _make_ticker()
	root.add_child(ticker)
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


func _make_ticker() -> Control:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(0, TICKER_H)
	panel.add_theme_stylebox_override("panel", ArtBank.flat(Color("1a1422"), 0))
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(box)
	ticker_labels = []
	for _i in 3:
		var label := Label.new()
		label.add_theme_font_size_override("font_size", 14)
		label.clip_text = true
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.custom_minimum_size = Vector2(0, 20)
		box.add_child(label)
		ticker_labels.append(label)
	return panel


func _hit_ticker(point: Vector2) -> bool:
	return ticker != null and ticker.visible and ticker.get_global_rect().has_point(point)


func _paint_ticker() -> void:
	if ticker_labels.is_empty() or Game.state == null:
		return
	var fade := [1.0, 0.86, 0.7]
	var shown := 0
	for entry in Game.state.event_log:
		if shown >= ticker_labels.size():
			break
		var row: Dictionary = entry
		var label: Label = ticker_labels[shown]
		label.visible = true
		label.text = "%s  %s" % [GameState.log_stamp(int(row.get("t", 0))), str(row.get("text", ""))]
		label.add_theme_color_override("font_color", GameState.log_color(str(row.get("kind", "combat"))))
		label.modulate = Color(1, 1, 1, fade[shown])
		shown += 1
	if shown == 0:
		var quiet: Label = ticker_labels[0]
		quiet.visible = true
		quiet.text = "The halls are quiet."
		quiet.add_theme_color_override("font_color", Color("b3a394"))
		quiet.modulate = Color(1, 1, 1, 0.55)
		shown = 1
	for index in range(shown, ticker_labels.size()):
		var extra: Label = ticker_labels[index]
		extra.visible = false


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
	shop_button = _gold_button("Shop")
	shop_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buttons.add_child(shop_button)
	for label in ["1×", "2×", "4×"]:
		var speed := _gold_button(label)
		speed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		buttons.add_child(speed)
		speed_buttons[label] = speed
	pause_button = _gold_button("Pause")
	pause_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buttons.add_child(pause_button)
	remove_button = _gold_button("Remove")
	remove_button.icon = _trash_icon(Color("1a120c"))
	remove_button.expand_icon = true
	remove_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	remove_button.add_theme_constant_override("icon_max_width", 22)
	remove_button.add_theme_font_size_override("font_size", 15)
	remove_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	remove_button.tooltip_text = "Tap a placed tile to remove it."
	buttons.add_child(remove_button)
	rest_button = _gold_button("Rest")
	rest_button.visible = false
	rest_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buttons.add_child(rest_button)
	hint = Label.new()
	hint.add_theme_font_size_override("font_size", 16)
	hint.add_theme_color_override("font_color", Color("b3a394"))
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.text = "Tap a card, then a cell."
	box.add_child(hint)
	card_window = Control.new()
	card_window.custom_minimum_size = Vector2(0, 128)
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
	for label in ["1×", "2×", "4×"]:
		var button := _gold_button(label)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		speeds.add_child(button)
		if not speed_buttons.has(label):
			speed_buttons[label] = button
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
	button.custom_minimum_size = Vector2(0, 88)
	button.add_theme_font_size_override("font_size", 18)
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
	host.clip_contents = true
	var avail := host.size
	if avail.x < 10 or avail.y < 10:
		return
	var fit := _min_zoom(avail)
	if map_zoom < 0.0:
		map_zoom = fit
	else:
		map_zoom = clampf(map_zoom, fit, 1.0)
	grid.scale = Vector2(map_zoom, map_zoom)
	_clamp_map()


func _min_zoom(avail: Vector2) -> float:
	var native := Vector2(Pathing.COLS * 96.0, Pathing.ROWS * 96.0)
	if avail.x < 10.0 or avail.y < 10.0:
		return 1.0
	return minf(1.0, minf(avail.x / native.x, avail.y / native.y))


func _host_point(point: Vector2) -> Vector2:
	var host := grid.get_parent() as Control
	if host == null:
		return point
	return host.get_global_transform().affine_inverse() * point


func _clamp_map() -> void:
	var host := grid.get_parent() as Control
	if host == null:
		return
	var avail := host.size
	var drawn := Vector2(Pathing.COLS * 96.0, Pathing.ROWS * 96.0) * grid.scale
	var pos := grid.position
	if drawn.x <= avail.x:
		pos.x = (avail.x - drawn.x) * 0.5
	else:
		pos.x = clampf(pos.x, avail.x - drawn.x, 0.0)
	if drawn.y <= avail.y:
		pos.y = (avail.y - drawn.y) * 0.5
	else:
		pos.y = clampf(pos.y, avail.y - drawn.y, 0.0)
	grid.position = pos


func _gesture_pans(point: Vector2) -> bool:
	if Game.state == null or screens_ui.any_modal():
		return false
	if _over_cards(point):
		return false
	var host := grid.get_parent() as Control
	return host != null and host.get_global_rect().has_point(point)


func _pinch_pair() -> Array:
	var pts: Array = []
	for key in fingers.keys():
		pts.append(fingers[key])
		if pts.size() == 2:
			break
	return pts


func _begin_pinch() -> void:
	var pts := _pinch_pair()
	if pts.size() < 2:
		return
	var a: Vector2 = pts[0]
	var b: Vector2 = pts[1]
	pinch_dist = maxf(a.distance_to(b), 8.0)
	pinch_zoom = grid.scale.x
	var mid := _host_point((a + b) * 0.5)
	pinch_world = (mid - grid.position) / maxf(grid.scale.x, 0.01)


func _apply_pinch() -> void:
	var pts := _pinch_pair()
	if pts.size() < 2:
		return
	var host := grid.get_parent() as Control
	if host == null:
		return
	var a: Vector2 = pts[0]
	var b: Vector2 = pts[1]
	var dist := maxf(a.distance_to(b), 8.0)
	var zoom := clampf(pinch_zoom * dist / pinch_dist, _min_zoom(host.size), 1.0)
	grid.scale = Vector2(zoom, zoom)
	map_zoom = zoom
	var mid := _host_point((a + b) * 0.5)
	grid.position = mid - pinch_world * zoom
	_clamp_map()


func _drag_map(point: Vector2) -> void:
	var delta := _host_point(point) - pan_anchor
	if not map_dragging and delta.length() < 22.0:
		return
	map_dragging = true
	grid.position = pan_origin + delta
	map_zoom = grid.scale.x
	_clamp_map()


func _process(delta: float) -> void:
	if pressing and not long_fired and Time.get_ticks_msec() - press_ms >= 450:
		if press_pos.distance_to(press_last) < 18.0:
			long_fired = true
			_long_press(press_pos)
	_sync_preview()
	_tick_live(delta)
	if Game.state != null and not Game.state.loot_popup.is_empty() and Game.state.phase == "live" and not screens_ui.any_modal():
		var claim: Dictionary = Game.state.loot_popup.duplicate(true)
		Game.state.loot_popup = {}
		screens_ui.show_loot(claim)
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
			fingers[touch.index] = touch.position
			if fingers.size() == 1:
				pressing = true
				long_fired = false
				map_dragging = false
				pinch = false
				press_pos = touch.position
				press_last = touch.position
				press_ms = Time.get_ticks_msec()
				pan_origin = grid.position
				pan_anchor = _host_point(touch.position)
				gesture_grid = _gesture_pans(touch.position)
			elif fingers.size() >= 2 and gesture_grid:
				pinch = true
				map_dragging = true
				long_fired = true
				_begin_pinch()
		else:
			fingers.erase(touch.index)
			if pinch:
				if fingers.size() >= 2:
					_begin_pinch()
				else:
					pinch = false
					map_dragging = true
					long_fired = true
					if fingers.size() == 1:
						var remain: Vector2 = fingers[fingers.keys()[0]]
						pan_origin = grid.position
						pan_anchor = _host_point(remain)
						press_last = remain
					else:
						pressing = false
			elif fingers.is_empty():
				var moved := press_pos.distance_to(touch.position)
				var was_pressing := pressing
				pressing = false
				if was_pressing and not long_fired and not map_dragging and moved < 22.0:
					_tap(touch.position)
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		fingers[drag.index] = drag.position
		press_last = drag.position
		if pinch and fingers.size() >= 2:
			_apply_pinch()
		elif gesture_grid and not pinch:
			_drag_map(drag.position)
		elif screens_ui._shop.visible:
			screens_ui.scroll_shop(drag.relative.y)
		elif screens_ui._board.visible:
			screens_ui.scroll_board(drag.relative.y)
		elif screens_ui._summary.visible:
			screens_ui.scroll_summary(drag.relative.y)
		elif _over_cards(press_pos) and (Game.state.phase == "build" or Game.state.phase == "live"):
			_scroll_cards(drag.relative.x)
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT or what == NOTIFICATION_WM_CLOSE_REQUEST:
		if Game != null:
			Game.save()
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_back()


func _tap(point: Vector2) -> void:
	var pressed: Control = screens_ui.control_at(point)
	if pressed is Button:
		_pulse(pressed)
	var act := str(screens_ui.hit(point))
	if act != "" and act != "block":
		AudioBank.play("tap")
		_dispatch(act)
		return
	if act == "block" or screens_ui.any_modal():
		if screens_ui._radial.visible and act == "block":
			screens_ui.hide_radial()
		return
	if _hit_button(log_button, point) or _hit_ticker(point):
		_pulse(log_button if _hit_button(log_button, point) else null)
		AudioBank.play("tap")
		screens_ui.show_log(Game.state, "all")
		return
	if _hit_button(stats_button, point):
		_pulse(stats_button)
		AudioBank.play("tap")
		screens_ui.show_dungeon(Game.state)
		return
	if _hit_button(more_button, point):
		_pulse(more_button)
		AudioBank.play("tap")
		screens_ui.show_more(Game.state)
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
	if Game.state.phase == "live" and grid.token_at_global(point) >= 0:
		_show_live_party()
		return
	if Game.state.phase != "build" and Game.state.phase != "live":
		return
	if _hit_button(remove_button, point):
		_pulse(remove_button)
		AudioBank.play("tap")
		remove_armed = not remove_armed
		if remove_armed:
			selected_id = ""
			move_from = Vector3i(-1, -1, -1)
			grid.marks.clear()
		_sync(false)
		return
	if _hit_button(shop_button, point):
		_pulse(shop_button)
		AudioBank.play("tap")
		screens_ui.show_shop(Game.state)
		return
	if _hit_speed(point):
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
		remove_armed = false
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
	if speed_buttons.has("1×") and _hit_button(speed_buttons["1×"], point):
		play_speed = 1.0
		return
	if speed_buttons.has("2×") and _hit_button(speed_buttons["2×"], point):
		play_speed = 2.0
		return
	if speed_buttons.has("4×") and _hit_button(speed_buttons["4×"], point):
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
	elif act == "info_remove":
		screens_ui.hide_info()
		_ask_remove(info_at.x, info_at.y, info_at.z)
	elif act == "info_remove_locked":
		_toast(screens_ui.info_tip if screens_ui.info_tip != "" else "That tile cannot be removed.")
	elif act == "remove_no":
		screens_ui.hide_confirm()
	elif act == "remove_yes":
		screens_ui.hide_confirm()
		var warning_at := pending_remove
		var removed := Game.state.remove_tile(warning_at.x, warning_at.y, warning_at.z)
		var note := str(removed.get("warning", ""))
		if note == "" and bool(removed.get("ok", false)):
			note = "Removed. Refund %d." % int(removed.get("refund", 0))
		if note != "":
			Game.state.last_event = note
		if _apply(removed) and str(removed.get("warning", "")) != "":
			_toast(str(removed.get("warning", "")))
	elif act == "board_close" or act == "loot_close":
		screens_ui.hide_board()
		Game.state.loot_popup = {}
	elif act == "more_village":
		screens_ui.show_village(Game.state)
	elif act == "more_treasury":
		screens_ui.show_treasury(Game.state)
	elif act == "more_grade":
		screens_ui.show_grade(Game.state)
	elif act == "more_tips":
		Game.state.tips_enabled = not Game.state.tips_enabled
		Game.save()
		screens_ui.show_more(Game.state)
		_sync(false)
	elif act == "settings_tips":
		Game.state.tips_enabled = not Game.state.tips_enabled
		Game.save()
		screens_ui.show_settings(Game.state)
		_sync(false)
	elif act == "more_settings":
		screens_ui.show_settings(Game.state)
	elif act == "settings_mute":
		Game.state.muted = not Game.state.muted
		AudioBank.bind(Game.state)
		Game.save()
		screens_ui.show_settings(Game.state)
	elif act == "settings_sfx_up":
		Game.state.sfx_volume = mini(100, Game.state.sfx_volume + 10)
		AudioBank.bind(Game.state)
		AudioBank.play("tap")
		Game.save()
		screens_ui.show_settings(Game.state)
	elif act == "settings_sfx_down":
		Game.state.sfx_volume = maxi(0, Game.state.sfx_volume - 10)
		AudioBank.bind(Game.state)
		Game.save()
		screens_ui.show_settings(Game.state)
	elif act == "settings_music_up":
		Game.state.music_volume = mini(100, Game.state.music_volume + 5)
		AudioBank.bind(Game.state)
		Game.save()
		screens_ui.show_settings(Game.state)
	elif act == "settings_music_down":
		Game.state.music_volume = maxi(0, Game.state.music_volume - 5)
		AudioBank.bind(Game.state)
		Game.save()
		screens_ui.show_settings(Game.state)
	elif act == "settings_reset":
		screens_ui.show_reset_confirm()
	elif act == "reset_no" or act == "quit_no":
		screens_ui.hide_confirm()
	elif act == "reset_yes":
		screens_ui.hide_confirm()
		var sfx := Game.state.sfx_volume
		var music := Game.state.music_volume
		var quiet := Game.state.muted
		Game.state.new_run(int(Time.get_unix_time_from_system()))
		Game.state.sfx_volume = sfx
		Game.state.music_volume = music
		Game.state.muted = quiet
		AudioBank.bind(Game.state)
		Game.save()
		shown_phase = ""
		grid.floor_index = 0
		_sync(true)
	elif act == "quit_yes":
		Game.save()
		get_tree().quit()
	elif act.begins_with("log_filter:"):
		screens_ui.show_log(Game.state, act.trim_prefix("log_filter:"))
	elif act == "open_chest":
		screens_ui.show_chest(Game.state)
	elif act.begins_with("absorb:"):
		if _apply(Game.state.absorb_item(int(act.trim_prefix("absorb:")))):
			screens_ui.show_treasury(Game.state)
	elif act.begins_with("chest_add:"):
		if _apply(Game.state.place_in_chest(int(act.trim_prefix("chest_add:")))):
			screens_ui.show_chest(Game.state)
	elif act.begins_with("chest_back:"):
		if _apply(Game.state.return_from_chest(int(act.trim_prefix("chest_back:")))):
			screens_ui.show_chest(Game.state)
	elif act == "chest_gold":
		if _apply(Game.state.add_chest_gold()):
			screens_ui.show_chest(Game.state)
	elif act == "chest_ungold":
		if _apply(Game.state.take_chest_gold()):
			screens_ui.show_chest(Game.state)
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
	if remove_armed:
		_ask_remove(floor, cell.x, cell.y)
		return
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
	if str(cell.get("kind", "")) == "boss":
		actions.append({"id": "chest", "label": "Boss Chest", "enabled": true})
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
		_ask_remove(radial_at.x, radial_at.y, radial_at.z)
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
	elif action == "chest":
		screens_ui.show_chest(Game.state)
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
	var anchor := Pathing.anchor_of(Game.state.floors, move_from.x, move_from.y, move_from.z)
	move_from = anchor
	var cell := Pathing.cell_of(Game.state.floors, anchor.x, anchor.y, anchor.z)
	var span := maxi(1, int(cell.get("span", 1)))
	for row in Pathing.ROWS:
		for col in Pathing.COLS:
			if span >= 2:
				if Pathing.footprint_problem(Game.state.floors, anchor.x, col, row, span, anchor) == "":
					grid.marks.append(Vector2i(col, row))
				continue
			if not Pathing.cell_of(Game.state.floors, move_from.x, col, row).is_empty():
				continue
			if Pathing.adjacent_to_network(Game.state.floors, move_from.x, col, row, Vector3i(move_from.x, move_from.y, move_from.z)):
				grid.marks.append(Vector2i(col, row))
	grid.queue_redraw()


func _sync_preview() -> void:
	if grid == null or Game.state == null or grid.preview_pinned:
		return
	grid.preview_span = 0
	if selected_id == "" or not pressing:
		return
	var design := Catalog.design(selected_id)
	var span := int(design.get("span", 1))
	if span < 2:
		return
	var cell := grid.cell_at_global(press_last)
	if cell.x < 0:
		return
	grid.preview_col = cell.x
	grid.preview_row = cell.y
	grid.preview_span = span
	grid.preview_ok = Game.state.can_place_tile(grid.floor_index, cell.x, cell.y, selected_id)


func _ask_remove(floor: int, col: int, row: int) -> void:
	var quote := Game.state.removal_preview(floor, col, row)
	if not bool(quote.get("ok", false)):
		_toast(str(quote.get("reason", "Busy")))
		return
	pending_remove = Vector3i(int(quote["floor"]), int(quote["col"]), int(quote["row"]))
	screens_ui.show_remove_confirm(quote)


func _remove_offer(floor: int, col: int, row: int) -> Dictionary:
	var cell := Pathing.cell_of(Game.state.floors, floor, col, row)
	var kind := str(cell.get("kind", ""))
	if kind == "hallway" or kind == "room":
		return {"mode": "ok", "tip": ""}
	if kind == "boss":
		return {"mode": "locked", "tip": "The Boss Room cannot be removed."}
	if kind == "core":
		return {"mode": "locked", "tip": "The core cannot be removed."}
	if kind == "entrance" or kind == "stairs" or kind == "landing":
		return {"mode": "locked", "tip": "That tile cannot be removed."}
	return {"mode": "", "tip": ""}


func _style_remove_button() -> void:
	if remove_button == null:
		return
	if remove_armed:
		remove_button.icon = _trash_icon(Color("f4ecdc"))
		remove_button.add_theme_color_override("font_color", Color("f4ecdc"))
		remove_button.add_theme_stylebox_override("normal", ArtBank.flat(Color("c45a4a"), 10))
		remove_button.add_theme_stylebox_override("hover", ArtBank.flat(Color("d46b5c"), 10))
		remove_button.add_theme_stylebox_override("pressed", ArtBank.flat(Color("8d3a32"), 10))
	else:
		remove_button.icon = _trash_icon(Color("1a120c"))
		remove_button.add_theme_color_override("font_color", Color("1a120c"))
		remove_button.add_theme_stylebox_override("normal", ArtBank.flat(Color("f0c14a"), 10))
		remove_button.add_theme_stylebox_override("hover", ArtBank.flat(Color("ffd56a"), 10))
		remove_button.add_theme_stylebox_override("pressed", ArtBank.flat(Color("c8962e"), 10))


func _trash_icon(ink: Color) -> Texture2D:
	var image := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	image.fill_rect(Rect2i(12, 3, 8, 3), ink)
	image.fill_rect(Rect2i(7, 7, 18, 3), ink)
	image.fill_rect(Rect2i(9, 12, 3, 14), ink)
	image.fill_rect(Rect2i(15, 12, 3, 14), ink)
	image.fill_rect(Rect2i(21, 12, 3, 14), ink)
	image.fill_rect(Rect2i(8, 26, 16, 3), ink)
	return ImageTexture.create_from_image(image)


func _log_icon() -> Texture2D:
	var image := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	var ink := Color("1a120c")
	image.fill_rect(Rect2i(6, 6, 20, 3), ink)
	image.fill_rect(Rect2i(6, 14, 16, 3), ink)
	image.fill_rect(Rect2i(6, 22, 12, 3), ink)
	return ImageTexture.create_from_image(image)


func _stats_icon() -> Texture2D:
	var image := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	image.fill_rect(Rect2i(4, 18, 6, 10), Color("1a120c"))
	image.fill_rect(Rect2i(13, 10, 6, 18), Color("1a120c"))
	image.fill_rect(Rect2i(22, 4, 6, 24), Color("1a120c"))
	return ImageTexture.create_from_image(image)


func _long_press(point: Vector2) -> void:
	if screens_ui.any_modal():
		return
	if Game.state.phase == "visit":
		if grid.token_at_global(point) >= 0:
			_show_live_sheet()
		return
	if Game.state.phase == "live" and grid.token_at_global(point) >= 0:
		_show_live_party()
		return
	if Game.state.phase != "build" and Game.state.phase != "live":
		return
	var cell: Vector2i = grid.cell_at_global(point)
	if cell.x < 0:
		return
	var info := _info_for(grid.floor_index, cell.x, cell.y)
	if info == "":
		return
	var bits := info.split("|", false, 1)
	info_at = Vector3i(grid.floor_index, cell.x, cell.y)
	var offer := _remove_offer(grid.floor_index, cell.x, cell.y)
	screens_ui.show_info(bits[0], bits[1] if bits.size() > 1 else "", str(offer["mode"]), str(offer["tip"]))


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
			body = "A fixed 2×2 room directly above the core. It cannot be moved or removed.\nHP %d · damage %d.\nEvery party must beat the Warden to touch the core." % [int(stats["hp"]), int(stats["dmg"])]
			if str(Game.state.promoted.get("name", "")) != "":
				body += "\n%s leads here, added onto the Warden." % str(Game.state.promoted.get("name", ""))
		"core":
			title = "Dungeon Core"
			body = "HP %d/%d. A party that beats the Warden attacks it. It refills each minute. If it hits 0, the run ends." % [Game.state.core_hp, Game.state.core_hp_max]
		"hallway", "room":
			var tile_id := str(cell.get("design", "hallway" if kind == "hallway" else "room"))
			var tile := Catalog.design(tile_id)
			body = str(tile.get("blurb", ""))
			var back := Economy.refund(int(tile.get("placement_cost", 0)))
			if float(cell.get("build", 0.0)) > 0.0:
				back = int(tile.get("placement_cost", 0))
			body += "\nPlacement %d · remove refunds %d." % [int(tile.get("placement_cost", 0)), back]
			if float(cell.get("build", 0.0)) > 0.0:
				body += "\nBuilding. %0.1fs left. It cannot host a fight or a trap yet." % float(cell.get("build", 0.0))
			if content != "":
				var spec := Catalog.design(content)
				title = str(spec.get("name", content))
				body += "\n\n%s\nUpkeep %d / minute." % [spec.get("blurb", ""), Economy.content_upkeep(content, int(Game.state.upgrades.get("lean_upkeep", 0)))]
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


func _paint_meters(state: GameState) -> void:
	if interest_meter == null or danger_meter == null or xp_meter == null:
		return
	var ev := RankRules.evaluate(state.view())
	var header := ""
	var caption := "XP %d" % state.core_xp
	var shown := state.core_xp
	var need := 1
	if str(ev.get("next", "")) == "":
		shown = 1
		need = 1
	else:
		need = maxi(1, int(ev.get("xp_need", 1)))
		shown = mini(state.core_xp, need)
		caption = "XP %d/%d" % [state.core_xp, need]
		header = RankRules.trial_text(state.view(), str(ev["next"]))
	interest_meter.set_meter("Interest %d/100" % state.interest, state.interest, 100, Color("3d9a6a"))
	var marks: Array = [
		{"at": int(Catalog.econ("danger_watched")), "label": "Oath", "color": Color("f0c14a")},
		{"at": int(Catalog.econ("danger_raid")), "label": "March", "color": Color("fff4e4")},
	]
	danger_meter.set_meter("Danger %d/100" % state.danger, state.danger, 100, Color("c44848"), marks)
	xp_meter.set_meter(caption, shown, need, Color("8a64d6"), [], header)


func _sync(force_phase: bool) -> void:
	var state := Game.state
	if state == null:
		return
	hud_day.text = _clock_text(state.clock)
	hud_rank.text = "Rank %s%s" % [state.rank, " · v0 done" if state.v0_complete else ""]
	hud_mana.text = "Mana %d" % state.mana
	hud_core.text = "Core %d/%d" % [state.core_hp, state.core_hp_max]
	hud_rep.text = "Rep %d" % state.reputation
	hud_grade.text = Economy.grade_name(state.guild_grade)
	_paint_meters(state)
	var stage := Economy.village_info(state.village_days)
	village_button.text = "%s · %d" % [str(stage.get("name", "Camp")), int(stage.get("pop", 0))]
	mote_button.text = "Mote" if state.tips_enabled else "Mote off"
	grid.boss_name = str(state.promoted.get("name", ""))
	forecast_label.text = _countdown_text(state)
	vignette.level = clampf(float(state.danger) / 100.0, 0.0, 1.0) * 0.72
	vignette.queue_redraw()
	grid.floors = state.floors
	grid.boss_tier = state.boss_tier
	if state.phase != "visit":
		grid.core_hp = state.core_hp
	grid.queue_redraw()
	_rebuild_floors(state)
	_rebuild_cards(state)
	var quiet := Economy.starvation_warning(state.starvation_days)
	var watch := Economy.grade_warning(state.guild_grade)
	var hype := Economy.interest_warning(state.interest)
	var mote := state.mote_line if state.mote_line != "" else (Economy.companion_tip(state.floors, state.rival) if state.tips_enabled else "")
	rest_button.visible = (state.phase == "build" or state.phase == "live") and state.starvation_days > 0
	var base := "Builds take a few seconds. Upkeep and +%d mana settle each minute." % int(Catalog.econ("daily_trickle"))
	if not Pathing.gates_open(state.floors):
		base = "Build a path to the Boss Room. Parties wait until it connects."
	if remove_armed:
		hint.text = "Remove is on. Tap a hallway, trap, room, or big room."
	elif selected_id != "":
		hint.text = "Selected %s. Tap a cell, or the card again to cancel." % Catalog.design(selected_id).get("name", selected_id)
	elif state.save_notice != "":
		hint.text = state.save_notice
	elif state.tips_enabled and state.tutorial_step >= 0 and state.tutorial_step < TIPS.size():
		hint.text = TIPS[state.tutorial_step]
	elif state.last_event != "":
		hint.text = state.last_event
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
	if state.recap_life > 0.0 and state.recap_text != "":
		hint.text = state.recap_text
	build_tray.visible = state.phase == "build" or state.phase == "live"
	visit_tray.visible = state.phase == "visit"
	_paint_party_tokens(state)
	grid.banner_text = state.banner_text if state.banner_life > 0.0 else ""
	grid.banner_floor = state.banner_at.x
	grid.banner_col = state.banner_at.y
	grid.banner_row = state.banner_at.z
	grid.sparkle = state.sparkle_life > 0.0
	if force_phase or state.phase != shown_phase:
		_enter_phase(state.phase)
		shown_phase = state.phase
	_style_remove_button()
	_paint_ticker()
	_layout_grid()


func _enter_phase(phase: String) -> void:
	screens_ui.hide_shop()
	screens_ui.hide_info()
	screens_ui.hide_slot()
	screens_ui.hide_radial()
	screens_ui.hide_board()
	screens_ui.hide_confirm()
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


func _tick_live(delta: float) -> void:
	if Game.state == null or Game.state.phase != "live":
		return
	if screens_ui.any_modal():
		return
	var before := Game.state.phase
	Game.state.advance(delta * Game.state.speed)
	_drain_fx()
	if Game.state.tips_enabled and Game.state.tutorial_step < TIPS.size() and Game.state.clock >= float(Game.state.tutorial_step + 1) * 18.0:
		Game.state.tutorial_step += 1
	if Game.state.phase == "rankup" and before != "rankup":
		AudioBank.play("rank")
		grid.celebrate = 1.1
	if Game.state.phase != before:
		_sync(true)
		return
	hud_day.text = _clock_text(Game.state.clock)
	hud_mana.text = "Mana %d" % Game.state.mana
	hud_core.text = "Core %d/%d" % [Game.state.core_hp, Game.state.core_hp_max]
	hud_rep.text = "Rep %d" % Game.state.reputation
	hud_grade.text = Economy.grade_name(Game.state.guild_grade)
	_paint_meters(Game.state)
	forecast_label.text = _countdown_text(Game.state)
	if Game.state.save_notice != "" and Game.state.clock < 8.0:
		hint.text = Game.state.save_notice
	elif Game.state.recap_life > 0.0 and Game.state.recap_text != "":
		hint.text = Game.state.recap_text
	elif Game.state.last_event != "":
		hint.text = Game.state.last_event
	if Game.state.clock >= 8.0:
		Game.state.save_notice = ""
	grid.floors = Game.state.floors
	grid.core_hp = Game.state.core_hp
	grid.banner_text = Game.state.banner_text if Game.state.banner_life > 0.0 else ""
	grid.banner_floor = Game.state.banner_at.x
	grid.banner_col = Game.state.banner_at.y
	grid.banner_row = Game.state.banner_at.z
	grid.sparkle = Game.state.sparkle_life > 0.0
	_paint_ticker()
	_paint_party_tokens(Game.state)
	grid.queue_redraw()


func _hit_speed(point: Vector2) -> bool:
	if Game.state == null:
		return false
	for label in ["1×", "2×", "4×"]:
		if not speed_buttons.has(label):
			continue
		var button: Button = speed_buttons[label]
		if _hit_button(button, point):
			_pulse(button)
			AudioBank.play("tap")
			Game.state.speed = 1.0 if label == "1×" else (2.0 if label == "2×" else 4.0)
			Game.state.paused = false
			if pause_button != null:
				pause_button.text = "Pause"
			return true
	if _hit_button(pause_button, point):
		_pulse(pause_button)
		AudioBank.play("tap")
		Game.state.paused = not Game.state.paused
		pause_button.text = "Play" if Game.state.paused else "Pause"
		return true
	return false


func _clock_text(clock: float) -> String:
	var total := int(clock)
	return "%d:%02d" % [int(total / 60.0), total % 60]


func _countdown_text(state: GameState) -> String:
	if state.paused:
		return "Paused."
	if not Pathing.gates_open(state.floors):
		return "Next party: build a path to the Boss Room."
	var secs := int(ceil(state.party_countdown()))
	var prefix := ""
	if str(state.rival.get("kind", "")) == "draw" and int(state.rival.get("days", 0)) > 0:
		prefix = "%s is drawing visitors. " % str(state.rival.get("name", "A rival"))
	elif str(state.rival.get("kind", "")) == "challenge" and not bool(state.rival.get("resolved", false)):
		prefix = "%s's mark %d. " % [str(state.rival.get("name", "A rival")), int(state.rival.get("goal", 0))]
	return "%sNext party in %ds" % [prefix, secs]


func _paint_party_tokens(state: GameState) -> void:
	var placed: Array = []
	for item in state.active:
		var visit: Dictionary = item
		var pos: Vector3i = visit["pos"]
		var tokens: Array = VisitSim._tokens(visit["party"])
		for token in tokens:
			var person: Dictionary = token
			placed.append({
				"col": pos.y,
				"row": pos.z,
				"cls": str(person.get("cls", "warrior")),
				"hp": float(person.get("hp", 1.0)),
				"floor": pos.x,
			})
	grid.sync_tokens(placed)


func _show_live_party() -> void:
	if Game.state.active.is_empty():
		return
	var visit: Dictionary = Game.state.active[0]
	screens_ui.show_sheet(Economy.party_sheet(visit["party"]))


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
	if state.phase != "build" and state.phase != "live":
		return
	for child in card_row.get_children():
		child.queue_free()
	for id in state.tray_ids():
		var design := Catalog.design(id)
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(112, 120)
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
		name.add_theme_font_size_override("font_size", 15)
		name.add_theme_color_override("font_color", Color("f4ecdc"))
		name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(name)
		var cost := Label.new()
		cost.text = "%d" % int(design.get("placement_cost", 0))
		cost.add_theme_font_size_override("font_size", 16)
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
		button.custom_minimum_size = Vector2(88, 88)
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


func _back() -> void:
	match screens_ui.top_layer():
		"confirm":
			screens_ui.hide_confirm()
		"radial":
			screens_ui.hide_radial()
		"slot":
			screens_ui.hide_slot()
		"info":
			screens_ui.hide_info()
		"board":
			screens_ui.hide_board()
			Game.state.loot_popup = {}
		"shop":
			screens_ui.hide_shop()
		"summary", "rank", "fail":
			pass
		_:
			if Game.state != null:
				Game.save()
			screens_ui.show_quit()


func _pulse(button: Button) -> void:
	if button == null:
		return
	button.scale = Vector2(0.94, 0.94)
	var tw := button.create_tween()
	tw.tween_property(button, "scale", Vector2.ONE, 0.12)


func _drain_fx() -> void:
	if Game.state == null:
		return
	for item in Game.state.pending_fx:
		var fx: Dictionary = item
		if int(fx.get("floor", grid.floor_index)) == grid.floor_index:
			grid.push_fx(fx)
		var kind := str(fx.get("type", ""))
		var text := str(fx.get("text", ""))
		if kind == "build":
			AudioBank.play("build")
		elif kind == "trap":
			AudioBank.play("trap")
		elif kind == "cast":
			AudioBank.play("coin")
		elif kind == "loot" or kind == "chest":
			AudioBank.play("chest")
		elif kind == "rank":
			AudioBank.play("rank")
		elif text.find("cuts") >= 0:
			AudioBank.play("death")
		elif text.find("hits") >= 0:
			AudioBank.play("hit")
	Game.state.pending_fx.clear()


func _hit_button(button: Button, point: Vector2) -> bool:
	return button != null and button.visible and button.get_global_rect().has_point(point)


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
	var cell_at: Vector2 = grid.cell_center_global(Pathing.ENTRANCE_COL, 1)
	await _fake_tap(card_at)
	await _fake_tap(cell_at)
	await get_tree().process_frame
	var placed := Pathing.cell_of(Game.state.floors, 0, Pathing.ENTRANCE_COL, 1)
	if str(placed.get("kind", "")) != "hallway" or Game.state.mana != before - 5:
		_touch_fail("tap-place failed kind=%s mana=%s" % [placed.get("kind", ""), Game.state.mana])
		return
	pressing = true
	long_fired = false
	press_pos = grid.cell_center_global(Pathing.ENTRANCE_COL, 1)
	press_last = press_pos
	press_ms = Time.get_ticks_msec() - 500
	await get_tree().process_frame
	if not screens_ui._info.visible:
		_touch_fail("long-press info did not open")
		return
	screens_ui.hide_info()
	_focus_cell(Pathing.ENTRANCE_COL, 2)
	await get_tree().process_frame
	var host := grid.get_parent() as Control
	var origin := host.get_global_rect().get_center()
	var before_pos := grid.position
	await _fake_drag(origin, origin + Vector2(70, -24))
	if grid.position.distance_to(before_pos) < 8.0:
		_touch_fail("pan did not move the map")
		return
	var drawn := Vector2(Pathing.COLS * 96.0, Pathing.ROWS * 96.0) * grid.scale
	if drawn.x > host.size.x + 1.0 and (grid.position.x > 0.5 or grid.position.x < host.size.x - drawn.x - 0.5):
		_touch_fail("pan left a gap x=%s" % grid.position.x)
		return
	var zoom_before := grid.scale.x
	await _fake_pinch(host.get_global_rect().get_center(), 220.0, 90.0)
	if grid.scale.x > zoom_before - 0.04:
		_touch_fail("pinch did not zoom scale=%s" % grid.scale.x)
		return
	if grid.scale.x < _min_zoom(host.size) - 0.01:
		_touch_fail("pinch zoomed past the fit scale=%s" % grid.scale.x)
		return
	var aim := grid.cell_center_global(Pathing.ENTRANCE_COL, 2)
	await _fake_tap(aim)
	await get_tree().process_frame
	var second := Pathing.cell_of(Game.state.floors, 0, Pathing.ENTRANCE_COL, 2)
	if str(second.get("kind", "")) != "hallway":
		_touch_fail("zoomed tap missed col=%s kind=%s" % [Pathing.ENTRANCE_COL, second.get("kind", "")])
		return
	print("TOUCH_CHECK_OK")
	get_tree().quit(0)


func _focus_cell(col: int, row: int) -> void:
	var host := grid.get_parent() as Control
	if host == null:
		return
	map_zoom = 1.0
	grid.scale = Vector2.ONE
	var local := Vector2(float(col * 96) + 48.0, float(row * 96) + 48.0)
	grid.position = host.size * 0.5 - local
	_clamp_map()


func _card_node(id: String) -> Control:
	for card in card_row.get_children():
		if str(card.get_meta("design", "")) == id:
			return card
	return null


func _fake_drag(start: Vector2, end: Vector2) -> void:
	var screen_xform := get_viewport().get_screen_transform()
	var down := InputEventScreenTouch.new()
	down.position = screen_xform * start
	down.pressed = true
	down.index = 0
	get_viewport().push_input(down)
	await get_tree().process_frame
	var prev := start
	for step in 4:
		var at := start.lerp(end, float(step + 1) / 4.0)
		var drag := InputEventScreenDrag.new()
		drag.position = screen_xform * at
		drag.relative = screen_xform.basis_xform(at - prev)
		drag.index = 0
		get_viewport().push_input(drag)
		prev = at
		await get_tree().process_frame
	var up := InputEventScreenTouch.new()
	up.position = screen_xform * end
	up.pressed = false
	up.index = 0
	get_viewport().push_input(up)
	await get_tree().process_frame
	await get_tree().process_frame


func _fake_pinch(center: Vector2, start_span: float, end_span: float) -> void:
	var screen_xform := get_viewport().get_screen_transform()
	var span := start_span
	var left := center + Vector2(-span * 0.5, 0.0)
	var right := center + Vector2(span * 0.5, 0.0)
	var down_a := InputEventScreenTouch.new()
	down_a.position = screen_xform * left
	down_a.pressed = true
	down_a.index = 0
	get_viewport().push_input(down_a)
	var down_b := InputEventScreenTouch.new()
	down_b.position = screen_xform * right
	down_b.pressed = true
	down_b.index = 1
	get_viewport().push_input(down_b)
	await get_tree().process_frame
	var prev_span := span
	for step in 4:
		span = lerpf(start_span, end_span, float(step + 1) / 4.0)
		left = center + Vector2(-span * 0.5, 0.0)
		right = center + Vector2(span * 0.5, 0.0)
		var drag_a := InputEventScreenDrag.new()
		drag_a.position = screen_xform * left
		drag_a.relative = screen_xform.basis_xform(Vector2((prev_span - span) * 0.5, 0.0))
		drag_a.index = 0
		get_viewport().push_input(drag_a)
		var drag_b := InputEventScreenDrag.new()
		drag_b.position = screen_xform * right
		drag_b.relative = screen_xform.basis_xform(Vector2((span - prev_span) * 0.5, 0.0))
		drag_b.index = 1
		get_viewport().push_input(drag_b)
		prev_span = span
		await get_tree().process_frame
	var up_a := InputEventScreenTouch.new()
	up_a.position = screen_xform * left
	up_a.pressed = false
	up_a.index = 0
	get_viewport().push_input(up_a)
	var up_b := InputEventScreenTouch.new()
	up_b.position = screen_xform * right
	up_b.pressed = false
	up_b.index = 1
	get_viewport().push_input(up_b)
	await get_tree().process_frame
	await get_tree().process_frame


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
	Game.state.speed = 0.0
	await get_tree().process_frame
	await get_tree().process_frame
	_layout_grid()
	var party := _shot_party()
	screens_ui.show_sheet(Economy.party_sheet(party))
	await get_tree().process_frame
	await get_tree().process_frame
	await _capture(dir.path_join("01-party-aura.png"))
	screens_ui.hide_board()
	_dress_for_shot()
	var visit := VisitSim.begin_visit(Game.state.floors, party, {"core_hp": Game.state.core_hp, "boss_tier": 1, "clock": 0.0})
	visit["pos"] = Vector3i(0, Pathing.ENTRANCE_COL, 3)
	Game.state.active = [visit]
	Game.state.banner_text = "Disarmed"
	Game.state.banner_life = 30.0
	Game.state.banner_at = Vector3i(0, Pathing.ENTRANCE_COL, 3)
	Game.state.sparkle_life = 30.0
	Game.state.last_event = "A rogue's aura disarms the Spike Hall."
	Game.state.speed = 0.0
	_sync(true)
	await get_tree().process_frame
	await _capture(dir.path_join("02-disarmed.png"))
	Game.state.active = []
	Game.state.banner_life = 0.0
	Game.state.sparkle_life = 0.0
	Game.state.banner_text = ""
	Game.state.last_event = ""
	var room := Pathing.cell_of(Game.state.floors, 0, Pathing.ENTRANCE_COL - 1, 4)
	room["build"] = 6.0
	room["build_total"] = 10.0
	Game.state.clock = 12.0
	Game.state.next_party_at = 30.0
	Game.state.paused = false
	_sync(true)
	await get_tree().process_frame
	await _capture(dir.path_join("03-build-countdown.png"))
	Game.state.owned["big_room"] = true
	Game.state.mana += 80
	Game.state.place_tile(0, Pathing.ENTRANCE_COL - 2, 1, "big_room")
	Game.state.complete_construction()
	grid.preview_pinned = true
	grid.preview_col = Pathing.ENTRANCE_COL + 1
	grid.preview_row = 4
	grid.preview_span = 2
	grid.preview_ok = Game.state.can_place_tile(0, Pathing.ENTRANCE_COL + 1, 4, "big_room")
	grid.queue_redraw()
	await get_tree().process_frame
	await _capture(dir.path_join("04-big-room.png"))
	grid.preview_pinned = false
	grid.preview_span = 0
	Game.state.treasury = [Gear.drop_for("warrior", "novice"), Gear.drop_for("warrior", "seasoned"), Gear.drop_for("mage", "seasoned")]
	Game.state.parties_seen = 4
	Game.state.parties_escaped = 1
	Game.state.kills_by_class = {"warrior": 1, "mage": 1, "rogue": 0}
	Game.state.traps_dodged = 2
	Game.state.traps_disarmed = 1
	Game.state.best_party_mana = 18
	screens_ui.show_treasury(Game.state)
	await get_tree().process_frame
	await get_tree().process_frame
	await _capture(dir.path_join("05-treasury.png"))
	screens_ui.hide_board()
	Game.state.place_in_chest(0)
	Game.state.add_chest_gold()
	screens_ui.show_chest(Game.state)
	await get_tree().process_frame
	await get_tree().process_frame
	await _capture(dir.path_join("06-chest.png"))
	screens_ui.hide_board()
	var claim := Game.state.claim_chest()
	screens_ui.show_loot(claim)
	await get_tree().process_frame
	await get_tree().process_frame
	await _capture(dir.path_join("07-chest-opened.png"))
	screens_ui.hide_board()
	screens_ui.show_dungeon(Game.state)
	await get_tree().process_frame
	await get_tree().process_frame
	await _capture(dir.path_join("08-dungeon-stats.png"))
	screens_ui.hide_board()
	Game.state.loot_popup = {}
	Game.state.last_event = ""
	Game.state.recap_life = 0.0
	Game.state.speed = 0.0
	remove_armed = true
	_sync(true)
	await get_tree().process_frame
	await _capture(dir.path_join("09-remove-tool.png"))
	var quote := Game.state.removal_preview(0, Pathing.ENTRANCE_COL, 3)
	pending_remove = Vector3i(int(quote.get("floor", 0)), int(quote.get("col", Pathing.ENTRANCE_COL)), int(quote.get("row", 3)))
	screens_ui.show_remove_confirm(quote)
	await get_tree().process_frame
	await get_tree().process_frame
	await _capture(dir.path_join("10-remove-confirm.png"))
	screens_ui.hide_confirm()
	Game.state.event_log.clear()
	Game.state.clock = 8
	Game.state.log_line("build", "Started Hallway. Cost 5. 5s to build.")
	Game.state.clock = 18
	Game.state.log_line("reputation", "A novice party arrives: Nia the rogue, Bram the warrior.")
	Game.state.clock = 24
	Game.state.log_line("combat", "Nia the rogue enters the Hallway (Spike).")
	Game.state.clock = 25
	Game.state.log_line("combat", "The Spike hits Bram the warrior for 8.")
	Game.state.log_line("mana", "Sera the mage casts, +6 mana.")
	Game.state.clock = 31
	Game.state.log_line("loot", "Bram the warrior drops a Rusty Sword.")
	Game.state.clock = 40
	Game.state.log_line("reputation", "Guild notice: Oath. A March, and a raid, waits if this grade climbs.")
	Game.state.speed = 0.0
	remove_armed = false
	_sync(true)
	await get_tree().process_frame
	await _capture(dir.path_join("11-log-ticker.png"))
	screens_ui.show_log(Game.state, "all")
	await get_tree().process_frame
	await get_tree().process_frame
	await _capture(dir.path_join("12-log-panel.png"))
	screens_ui.hide_board()
	Game.state.tutorial_step = 0
	Game.state.tips_enabled = true
	Game.state.last_event = ""
	remove_armed = false
	_sync(true)
	await get_tree().process_frame
	await _capture(dir.path_join("13-hud-tutorial.png"))
	screens_ui.show_settings(Game.state)
	await get_tree().process_frame
	await get_tree().process_frame
	await _capture(dir.path_join("14-settings.png"))
	screens_ui.hide_board()
	var five := PartyFactory.make_party(Game.state.rng, "seasoned", 5, false)
	screens_ui.show_sheet(Economy.party_sheet(five))
	await get_tree().process_frame
	await get_tree().process_frame
	await _capture(dir.path_join("15-party-five.png"))
	screens_ui.hide_board()
	var crowd: Array = []
	for member in five["members"]:
		var person: Dictionary = member
		crowd.append({"col": Pathing.ENTRANCE_COL, "row": 3, "cls": str(person["cls"]), "hp": 1.0, "floor": 0})
	grid.sync_tokens(crowd)
	grid.queue_redraw()
	await get_tree().process_frame
	await _capture(dir.path_join("16-five-tokens.png"))
	screens_ui.show_shop(Game.state)
	await get_tree().process_frame
	await get_tree().process_frame
	await _capture(dir.path_join("17-shop.png"))
	screens_ui.hide_shop()
	Game.state.treasury = []
	screens_ui.show_treasury(Game.state)
	await get_tree().process_frame
	await get_tree().process_frame
	await _capture(dir.path_join("18-treasury-empty.png"))
	screens_ui.hide_board()
	Game.state.interest = 78
	Game.state.danger = 74
	Game.state.core_xp = 90
	Game.state.clock = 125
	Game.state.mana = 86
	Game.state.guild_grade = "banner"
	_sync(true)
	await get_tree().process_frame
	await _capture(dir.path_join("19-hud-bars.png"))
	screens_ui.show_shop(Game.state)
	await get_tree().process_frame
	await get_tree().process_frame
	await _capture(dir.path_join("20-shop-descriptions.png"))
	screens_ui.hide_shop()
	Game.state.event_log.clear()
	Game.state.clock = 48
	Game.state.log_line("reputation", "Bram's party presses on (win est 62%).")
	Game.state.clock = 66
	Game.state.log_line("reputation", "Bram's party retreats (win est 28%).")
	Game.state.clock = 70
	Game.state.log_line("combat", "The party cleared the Slime room.")
	_sync(true)
	screens_ui.show_log(Game.state, "all")
	await get_tree().process_frame
	await get_tree().process_frame
	await _capture(dir.path_join("21-log-delve.png"))
	screens_ui.hide_board()
	map_zoom = -1.0
	_layout_grid()
	_sync(true)
	await get_tree().process_frame
	await get_tree().process_frame
	await _capture(dir.path_join("22-wide-map.png"))
	print("SCREENSHOTS_OK ", dir)
	get_tree().quit(0)


func _dress_for_shot() -> void:
	Game.state.speed = 0.0
	Game.state.mana += 400
	for row in range(1, 7):
		Game.state.place_tile(0, Pathing.ENTRANCE_COL, row, "hallway")
	Game.state.set_content(0, Pathing.ENTRANCE_COL, 3, "spike")
	Game.state.place_tile(0, Pathing.ENTRANCE_COL - 1, 4, "room")
	Game.state.complete_construction()
	var building := Pathing.cell_of(Game.state.floors, 0, Pathing.ENTRANCE_COL - 1, 4)
	building["build"] = 6.0
	building["build_total"] = 10.0


func _shot_party() -> Dictionary:
	return {
		"members": [_shot_member("rogue", "Nia"), _shot_member("warrior", "Bram")],
		"band": "novice",
		"level": 1,
		"raid": false,
		"courage": 34,
		"greed": 40,
		"satisfaction": 0,
		"fear": 0,
		"visit_xp": 4,
		"label": "Nia the rogue",
	}


func _shot_member(cls: String, member_name: String) -> Dictionary:
	var spec: Dictionary = Catalog.adventurers["classes"][cls]
	return {
		"name": member_name,
		"cls": cls,
		"band": "novice",
		"level": 1,
		"hp": int(spec["hp"][0]),
		"hp_max": int(spec["hp"][0]),
		"mp": int(spec["mp"][0]),
		"mp_max": int(spec["mp"][0]),
		"dmg": int(spec["dmg"][0]),
		"atk": int(spec["dmg"][0]),
		"def": int(spec["def"][0]),
		"spell": int(spec["spell"][0]),
		"greed": 40,
		"courage": 34,
		"satisfaction": 0,
		"fear": 0,
		"visit_xp": 0,
	}


func _capture(path: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var err := image.save_png(path)
	print("shot ", path, " ", err, " ", image.get_width(), "x", image.get_height())
