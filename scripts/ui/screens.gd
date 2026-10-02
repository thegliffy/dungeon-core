extends Control

var hotspots: Array = []
var shop_offset: float = 0.0
var shop_content: Control
var shop_window: Control
var log_box: VBoxContainer
var log_scroll: ScrollContainer

var _shop: Control
var _summary: Control
var _rank: Control
var _fail: Control
var _info: Control
var _slot: Control
var _radial: Control


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_shop = _full()
	_summary = _full()
	_rank = _full()
	_fail = _full()
	_info = _full()
	_slot = _full()
	_radial = _full()
	for layer in [_shop, _summary, _rank, _fail, _info, _slot, _radial]:
		layer.visible = false
		add_child(layer)


func hit(point: Vector2) -> String:
	for layer in [_radial, _slot, _info, _fail, _rank, _summary, _shop]:
		if not layer.visible:
			continue
		for i in range(hotspots.size() - 1, -1, -1):
			var node: Control = hotspots[i]
			if not is_instance_valid(node) or not node.is_visible_in_tree():
				continue
			if not layer.is_ancestor_of(node) and node != layer:
				continue
			if node.get_global_rect().has_point(point):
				return str(node.get_meta("act", ""))
		if layer.get_global_rect().has_point(point):
			return "block"
	return ""


func scroll_shop(delta_y: float) -> void:
	if shop_content == null or shop_window == null:
		return
	shop_offset = clampf(shop_offset + delta_y, -maxf(0.0, shop_content.size.y - shop_window.size.y), 0.0)
	shop_content.position.y = shop_offset


func show_shop(state: GameState) -> void:
	_clear_layer(_shop)
	hotspots = hotspots.filter(func(node): return is_instance_valid(node) and not _shop.is_ancestor_of(node))
	var dim := _dim(_shop)
	var panel := _panel(dim, 28)
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 16
	panel.offset_top = 48
	panel.offset_right = -16
	panel.offset_bottom = -24
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	var title := _label("Design Shop", 28, Color("f0c14a"))
	title.add_theme_font_override("font", ArtBank.bold)
	box.add_child(title)
	box.add_child(_label("A rank only unlocks the right to buy. Each design is purchased once.", 15, Color("b3a394")))
	var close := _button("Close", "shop_close")
	box.add_child(close)
	_hot(close, "shop_close")
	shop_window = Control.new()
	shop_window.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shop_window.clip_contents = true
	box.add_child(shop_window)
	shop_content = VBoxContainer.new()
	shop_content.add_theme_constant_override("separation", 8)
	shop_window.add_child(shop_content)
	shop_offset = 0.0
	for id in Catalog.design_order:
		shop_content.add_child(_shop_row(state, str(id)))
	_shop.visible = true
	call_deferred("_fit_shop")


func hide_shop() -> void:
	_shop.visible = false


func show_summary(state: GameState) -> void:
	_clear_layer(_summary)
	var dim := _dim(_summary)
	var panel := _panel(dim, 36)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(640, 860)
	panel.position = Vector2(40, 160)
	panel.size = Vector2(640, 900)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	var night: Dictionary = state.night
	box.add_child(_title("Day %d summary" % maxi(1, state.day - 1)))
	box.add_child(_label("Mana from visitors  +%d" % int(night.get("mana_earned", 0)), 20, Color("f0c14a")))
	box.add_child(_label("Mana spent building  -%d" % int(night.get("spent", 0)), 20, Color("f4ecdc")))
	box.add_child(_label("Core XP  +%d   (total %d)" % [int(night.get("xp_earned", 0)), state.core_xp], 20, Color("c9a6ff")))
	box.add_child(_label("Reputation  %+d    now %d" % [int(night.get("rep_delta", 0)), state.reputation], 20, Color("7dcea0")))
	box.add_child(_label("Danger  %+d    now %d %s" % [int(night.get("danger_delta", 0)), state.danger, Economy.danger_band(state.danger)], 20, Color("e07070")))
	var upkeep := Economy.total_upkeep(state.floors, int(state.upgrades.get("lean_upkeep", 0)))
	box.add_child(_label("Dawn upkeep %d, then +%d trickle." % [upkeep, int(Catalog.econ("daily_trickle"))], 16, Color("b3a394")))
	var quiet := Economy.starvation_warning(state.starvation_days)
	var after_upkeep := maxi(0, state.mana - upkeep)
	if int(night.get("visitors", 0)) == 0 and after_upkeep == 0:
		var next_days := state.starvation_days + 1
		quiet = Economy.starvation_warning(next_days)
	if quiet != "":
		box.add_child(_label(quiet, 16, Color("f0c14a")))
	var watch := Economy.danger_warning(state.danger)
	if watch != "":
		box.add_child(_label(watch, 16, Color("e07070")))
	box.add_child(_label("Parties", 18, Color("f0c14a")))
	var reports: Array = night.get("reports", [])
	if reports.is_empty():
		box.add_child(_label("Nobody came.", 18, Color("f4ecdc")))
	for report in reports:
		var outcome := str(report.get("outcome", ""))
		var word := "left happy" if outcome == "happy" else ("died" if outcome == "dead" else "fled")
		var line := "%s %s" % [report.get("label", "A party"), word]
		if bool(report.get("raid", false)):
			line = "Guild raid · " + line
		box.add_child(_label(line, 18, Color("f4ecdc")))
	var next := _button("Continue", "summary_continue")
	box.add_child(next)
	_hot(next, "summary_continue")
	_summary.visible = true


func show_rank(state: GameState) -> void:
	_clear_layer(_rank)
	var dim := _dim(_rank)
	var panel := _panel(dim, 40)
	panel.position = Vector2(36, 180)
	panel.size = Vector2(648, 820)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	box.add_child(_title("Rank %s" % state.pending_rank))
	if state.pending_rank == "D":
		box.add_child(_label("Rank D reached. v0 is complete. The dungeon can keep running.", 18, Color("f0c14a")))
	elif state.pending_rank == "E":
		box.add_child(_label("Floor 2 is yours. The core and the Boss Room move down.", 18, Color("f4ecdc")))
	box.add_child(_label("Pick one core upgrade. Core XP is not spent.", 18, Color("b3a394")))
	for id in state.pending_offers:
		var spec: Dictionary = Catalog.upgrades[str(id)]
		var button := _button("%s\n%s" % [spec.get("name", id), spec.get("desc", "")], "upgrade:%s" % id)
		button.custom_minimum_size = Vector2(0, 110)
		box.add_child(button)
		_hot(button, "upgrade:%s" % id)
	_rank.visible = true


func show_fail(state: GameState) -> void:
	_clear_layer(_fail)
	var dim := _dim(_fail)
	var panel := _panel(dim, 48)
	panel.position = Vector2(40, 280)
	panel.size = Vector2(640, 520)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	if state.fail_reason == "core":
		box.add_child(_title("The core is destroyed"))
		box.add_child(_label("A party beat the Warden and broke the core. The run is over.", 20, Color("f4ecdc")))
	else:
		box.add_child(_title("The dungeon starves"))
		box.add_child(_label("%d quiet dawns with no mana and no visitors. The halls go dark." % int(Catalog.econ("starvation_days")), 20, Color("f4ecdc")))
	box.add_child(_label("Owned designs reset with the run. You begin again at rank G.", 18, Color("b3a394")))
	var button := _button("Begin again at rank G", "fail_restart")
	box.add_child(button)
	_hot(button, "fail_restart")
	_fail.visible = true


func show_info(title: String, body: String) -> void:
	_clear_layer(_info)
	var dim := _dim(_info)
	var panel := _panel(dim, 48)
	panel.position = Vector2(48, 360)
	panel.size = Vector2(624, 420)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	box.add_child(_title(title))
	var body_label := _label(body, 18, Color("f4ecdc"))
	body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(body_label)
	var button := _button("Close", "info_close")
	box.add_child(button)
	_hot(button, "info_close")
	_info.visible = true


func hide_info() -> void:
	_info.visible = false


func show_slot(options: Array) -> void:
	_clear_layer(_slot)
	var dim := _dim(_slot)
	var panel := _panel(dim, 36)
	panel.position = Vector2(40, 240)
	panel.size = Vector2(640, 760)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	box.add_child(_title("Change slot"))
	for option in options:
		var button := _button(str(option["label"]), "slot:%s" % option["id"])
		box.add_child(button)
		_hot(button, "slot:%s" % option["id"])
	var cancel := _button("Cancel", "slot_cancel")
	box.add_child(cancel)
	_hot(cancel, "slot_cancel")
	_slot.visible = true


func hide_slot() -> void:
	_slot.visible = false


func show_radial(origin: Vector2, actions: Array) -> void:
	_clear_layer(_radial)
	_radial.visible = true
	var spots := [Vector2(-120, -80), Vector2(120, -80), Vector2(-120, 80), Vector2(120, 80)]
	for i in actions.size():
		var action: Dictionary = actions[i]
		var button := _button(str(action["label"]), str(action["id"]))
		button.position = origin + spots[i] - Vector2(70, 28)
		button.size = Vector2(150, 64)
		button.custom_minimum_size = Vector2(150, 64)
		if not bool(action.get("enabled", true)):
			button.modulate = Color(1, 1, 1, 0.45)
		_radial.add_child(button)
		_hot(button, "radial:%s" % action["id"])
	var cancel := _button("Cancel", "radial_cancel")
	cancel.position = origin + Vector2(-70, 130)
	cancel.size = Vector2(140, 56)
	_radial.add_child(cancel)
	_hot(cancel, "radial:cancel")


func hide_radial() -> void:
	_radial.visible = false


func any_modal() -> bool:
	return _shop.visible or _summary.visible or _rank.visible or _fail.visible or _info.visible or _slot.visible or _radial.visible


func _fit_shop() -> void:
	if shop_content == null or shop_window == null:
		return
	var width: float = shop_window.size.x
	if width < 10:
		width = 640
	var height := 0.0
	for child in shop_content.get_children():
		child.size.x = width
		height += 86.0
	shop_content.size = Vector2(width, height)
	shop_content.custom_minimum_size = Vector2(width, height)


func _shop_row(state: GameState, id: String) -> Control:
	var design := Catalog.design(id)
	var status := RankRules.shop_status(state.view(), id)
	var row := PanelContainer.new()
	row.add_theme_stylebox_override("panel", ArtBank.flat(Color("2e2438"), 8))
	row.custom_minimum_size = Vector2(0, 78)
	var box := HBoxContainer.new()
	row.add_child(box)
	var icon_key := str(design.get("icon", ""))
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(56, 56)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var group := "icons"
	if not ArtBank.manifest.get("icons", {}).has(icon_key):
		group = "tiles"
	icon.texture = ArtBank.tex(group, icon_key)
	box.add_child(icon)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(text)
	text.add_child(_label(str(design.get("name", id)), 18, Color("f4ecdc")))
	var detail := "Rank %s" % design.get("rank", "")
	if status == "owned":
		if str(design.get("kind", "")) in ["tile", "trap", "monster"]:
			detail = "Owned · place for %d" % int(design.get("placement_cost", 0))
		else:
			detail = "Owned"
	elif status == "locked":
		detail = "Locked · rank %s" % design.get("rank", "")
	elif bool(design.get("granted_by_rank", false)):
		detail = "Free at rank %s" % design.get("rank", "")
	else:
		detail = "Buy for %d mana" % int(design.get("design_cost", 0))
	text.add_child(_label(detail, 15, Color("b3a394")))
	if status == "buyable" and not bool(design.get("granted_by_rank", false)):
		var button := _button("Buy", "buy:%s" % id)
		button.custom_minimum_size = Vector2(110, 56)
		box.add_child(button)
		_hot(button, "buy:%s" % id)
	return row


func _full() -> Control:
	var node := Control.new()
	node.set_anchors_preset(Control.PRESET_FULL_RECT)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


func _dim(parent: Control) -> Control:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.62)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(dim)
	return parent


func _panel(parent: Control, top: float) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", ArtBank.flat(Color("241a2c"), 16, Color("f0c14a"), 2))
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(panel)
	return panel


func _clear_layer(layer: Control) -> void:
	hotspots = hotspots.filter(func(node):
		return is_instance_valid(node) and node != layer and not layer.is_ancestor_of(node)
	)
	for child in layer.get_children():
		child.queue_free()
	layer.visible = false


func _hot(node: Control, act: String) -> void:
	node.set_meta("act", act)
	hotspots.append(node)


func _title(text: String) -> Label:
	var label := _label(text, 28, Color("f0c14a"))
	label.add_theme_font_override("font", ArtBank.bold)
	return label


func _label(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _button(text: String, _act: String) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.custom_minimum_size = Vector2(0, 64)
	button.add_theme_font_size_override("font_size", 18)
	button.add_theme_color_override("font_color", Color("1a120c"))
	button.add_theme_stylebox_override("normal", ArtBank.flat(Color("f0c14a"), 10))
	button.add_theme_stylebox_override("hover", ArtBank.flat(Color("ffd56a"), 10))
	button.add_theme_stylebox_override("pressed", ArtBank.flat(Color("c8962e"), 10))
	button.add_theme_stylebox_override("disabled", ArtBank.flat(Color("5c5346"), 10))
	return button
