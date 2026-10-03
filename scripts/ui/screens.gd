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
var _board: Control
var _confirm: Control
var info_tip := ""
var board_offset: float = 0.0
var board_content: Control
var board_window: Control
var summary_offset: float = 0.0
var summary_content: Control
var summary_window: Control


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
	_board = _full()
	_confirm = _full()
	for layer in [_shop, _summary, _rank, _fail, _info, _slot, _radial, _board, _confirm]:
		layer.visible = false
		add_child(layer)


func control_at(point: Vector2) -> Control:
	for i in range(hotspots.size() - 1, -1, -1):
		var node: Control = hotspots[i]
		if not is_instance_valid(node) or not node.is_visible_in_tree():
			continue
		if node.get_global_rect().has_point(point):
			return node
	return null


func hit(point: Vector2) -> String:
	for layer in [_confirm, _radial, _slot, _info, _board, _fail, _rank, _summary, _shop]:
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
	if shop_content.get_child_count() == 0:
		shop_content.add_child(_label("Nothing is for sale.", 18, Color("b3a394")))
	_show(_shop)
	call_deferred("_fit_shop")


func hide_shop() -> void:
	_hide(_shop)


func show_summary(state: GameState) -> void:
	_clear_layer(_summary)
	var dim := _dim(_summary)
	var panel := _panel(dim, 36)
	panel.position = Vector2(28, 72)
	panel.size = Vector2(664, 1120)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	var night: Dictionary = state.night
	box.add_child(_title("Day %d summary" % maxi(1, state.day - 1)))
	var lines: PackedStringArray = []
	if state.tips_enabled:
		var happy := 0
		var fled_n := 0
		var dead := 0
		for report in night.get("reports", []):
			var entry: Dictionary = report
			var outcome := str(entry.get("outcome", ""))
			if outcome == "happy":
				happy += 1
			elif outcome == "dead":
				dead += 1
			else:
				fled_n += 1
		lines.append(Economy.companion_recap(int(night.get("mana_earned", 0)), int(night.get("xp_earned", 0)), happy, fled_n, dead, int(night.get("kills", 0)), int(night.get("danger_delta", 0)), state.danger, state.interest, state.guild_grade))
	lines.append("Mana this night  +%d" % int(night.get("mana_earned", 0)))
	lines.append("Mana spent building  -%d" % int(night.get("spent", 0)))
	lines.append("Core XP  +%d   (total %d)" % [int(night.get("xp_earned", 0)), state.core_xp])
	lines.append("Reputation  %+d    now %d" % [int(night.get("rep_delta", 0)), state.reputation])
	lines.append("Danger  %+d    now %d" % [int(night.get("danger_delta", 0)), state.danger])
	lines.append("Guild grade  %s" % Economy.grade_name(state.guild_grade))
	lines.append("Interest  %d" % state.interest)
	lines.append("Difficulty %d paid +%d mana, +%d XP, +%d Danger before any Interest cut." % [int(night.get("difficulty", 0)), int(night.get("bonus_mana", 0)), int(night.get("bonus_xp", 0)), int(night.get("bonus_danger", 0))])
	var upkeep := Economy.total_upkeep(state.floors, int(state.upgrades.get("lean_upkeep", 0)))
	lines.append("Dawn upkeep %d, then +%d trickle." % [upkeep, int(Catalog.econ("daily_trickle"))])
	var quiet := Economy.starvation_warning(state.starvation_days)
	var after_upkeep := maxi(0, state.mana - upkeep)
	if int(night.get("visitors", 0)) == 0 and after_upkeep == 0:
		quiet = Economy.starvation_warning(state.starvation_days + 1)
	if quiet != "":
		lines.append(quiet)
	var watch := Economy.grade_warning(state.guild_grade)
	if watch != "":
		lines.append(watch)
	var hype := Economy.interest_warning(state.interest)
	if hype != "":
		lines.append(hype)
	lines.append("Parties")
	var reports: Array = night.get("reports", [])
	if reports.is_empty():
		lines.append("Nobody came.")
	for report in reports:
		var entry: Dictionary = report
		var outcome := str(entry.get("outcome", ""))
		var word := "left happy" if outcome == "happy" else ("died" if outcome == "dead" else "fled")
		lines.append("%s — %s" % [entry.get("label", "A party"), word])
		if entry.has("sheet"):
			var sheet: Dictionary = entry["sheet"]
			lines.append(Economy.party_block(sheet))
	summary_window = Control.new()
	summary_window.size_flags_vertical = Control.SIZE_EXPAND_FILL
	summary_window.clip_contents = true
	summary_window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(summary_window)
	summary_content = VBoxContainer.new()
	summary_content.add_theme_constant_override("separation", 6)
	summary_window.add_child(summary_content)
	summary_offset = 0.0
	for line in lines:
		summary_content.add_child(_label(line, 18, Color("f4ecdc")))
	var next := _button("Continue", "summary_continue")
	box.add_child(next)
	_hot(next, "summary_continue")
	_show(_summary)
	call_deferred("_fit_summary")


func show_village(state: GameState) -> void:
	var info := Economy.village_info(state.village_days)
	var lines: PackedStringArray = []
	lines.append("%s · population %d" % [str(info.get("name", "Camp")), int(info.get("pop", 0))])
	lines.append(str(info.get("perk", "")))
	lines.append("High-Interest minutes: %d" % state.village_days)
	lines.append("It grows when Interest stays at %d or higher. It does not shrink." % int(Catalog.econ("village_interest")))
	show_board(str(Catalog.econ("village_name")), lines)


func show_grade(state: GameState) -> void:
	var lines: PackedStringArray = []
	lines.append("Public grade: %s" % Economy.grade_name(state.guild_grade))
	lines.append("This notice is separate from core rank %s." % state.rank)
	lines.append("Hearth, Murmur, Banner, Oath, March. Visitors follow the grade. March brings a raid.")
	var watch := Economy.grade_warning(state.guild_grade)
	if watch != "":
		lines.append(watch)
	else:
		lines.append("No raid is posted. The grade moves at most one band each minute.")
	show_board("Guild notice", lines)


func show_forecast(state: GameState) -> void:
	var lines: PackedStringArray = []
	if state.phase == "live":
		if state.paused:
			lines.append("The clock is paused.")
		elif not Pathing.gates_open(state.floors):
			lines.append("Parties wait until a path reaches the Boss Room.")
		else:
			lines.append("Next party in %ds." % int(ceil(state.party_countdown())))
		if state.active.is_empty():
			lines.append("Nobody is inside right now.")
		else:
			for item in state.active:
				var visit: Dictionary = item
				lines.append(Economy.party_block(visit["party"]))
				lines.append("")
		show_board("Arrivals", lines)
		return
	if state.forecast.is_empty():
		lines.append("Nobody is on the way.")
	for party in state.forecast:
		var group: Dictionary = party
		lines.append(Economy.party_block(group))
		lines.append("")
	show_board("Arrivals", lines)


func show_dungeon(state: GameState) -> void:
	var lines := state.dungeon_lines()
	var difficulty := Economy.dungeon_difficulty(state.floors, state.boss_tier, str(state.promoted.get("design", "")))
	lines.append("Difficulty %d. %s" % [difficulty, Economy.fit_note(difficulty, state.forecast)])
	show_board("Dungeon Stats", lines)


func show_treasury(state: GameState) -> void:
	var lines: PackedStringArray = []
	if state.treasury.is_empty():
		lines.append("The Treasury is empty. Gear drops here when an adventurer dies.")
	else:
		lines.append("Value %d. Absorb turns one item into a little mana." % Economy.treasury_value(state.treasury))
	show_board("Treasury", lines)
	if board_content == null:
		return
	var index := 0
	for entry in state.treasury:
		var item: Dictionary = entry
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var label := _label("%s · %s · %d" % [str(item.get("name", "Item")), str(item.get("rarity", "")), int(item.get("value", 0))], 18, Color("f4ecdc"))
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		var button := _button("Absorb %d" % int(item.get("value", 0)), "absorb:%d" % index)
		button.custom_minimum_size = Vector2(180, 88)
		row.add_child(button)
		_hot(button, "absorb:%d" % index)
		board_content.add_child(row)
		index += 1
	var chest := _button("Boss Chest", "open_chest")
	board_content.add_child(chest)
	_hot(chest, "open_chest")


func show_chest(state: GameState) -> void:
	var lines: PackedStringArray = []
	lines.append("Slots %d/%d. Gold %d. A rich chest raises Interest. An empty one drops it." % [state.chest_items.size(), int(Catalog.econ("chest_slots")), state.chest_gold])
	if state.chest_items.is_empty() and state.chest_gold == 0:
		lines.append("The chest is empty. A party that beats the boss takes nothing, and Interest drops.")
	show_board("Boss Chest", lines)
	if board_content == null:
		return
	var slot := 0
	for entry in state.chest_items:
		var item: Dictionary = entry
		var button := _button("%s · take back" % str(item.get("name", "Item")), "chest_back:%d" % slot)
		board_content.add_child(button)
		_hot(button, "chest_back:%d" % slot)
		slot += 1
	var gold := _button("Add %d gold" % int(Catalog.econ("chest_gold_step")), "chest_gold")
	board_content.add_child(gold)
	_hot(gold, "chest_gold")
	var ungold := _button("Take gold back", "chest_ungold")
	board_content.add_child(ungold)
	_hot(ungold, "chest_ungold")
	if state.treasury.is_empty():
		board_content.add_child(_label("Treasury is empty.", 18, Color("b3a394")))
	var index := 0
	for entry in state.treasury:
		var item: Dictionary = entry
		var button := _button("Put in %s" % str(item.get("name", "Item")), "chest_add:%d" % index)
		board_content.add_child(button)
		_hot(button, "chest_add:%d" % index)
		index += 1


func show_loot(claim: Dictionary) -> void:
	var lines: PackedStringArray = []
	if bool(claim.get("empty", false)):
		lines.append("The chest was empty. Interest %d." % int(claim.get("interest_delta", 0)))
	else:
		var names: PackedStringArray = PackedStringArray()
		var stored: PackedStringArray = claim.get("names", PackedStringArray())
		for name in stored:
			names.append(str(name))
		if int(claim.get("gold", 0)) > 0:
			names.append("%d gold" % int(claim.get("gold", 0)))
		if names.is_empty():
			lines.append("The party takes the chest.")
		else:
			lines.append("They take: %s." % ", ".join(names))
		lines.append("Interest %+d." % int(claim.get("interest_delta", 0)))
	show_board("The chest opens", lines)


func show_sheet(sheet: Dictionary) -> void:
	show_board(str(sheet.get("label", "Party")), PackedStringArray([Economy.party_block(sheet)]))


func show_log(state: GameState, filter: String = "all") -> void:
	_clear_layer(_board)
	var dim := _dim(_board)
	var panel := _panel(dim, 24)
	panel.position = Vector2(20, 36)
	panel.size = Vector2(680, 1180)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	box.add_child(_title("Log"))
	var chips := ["all", "combat", "mana", "build", "loot", "reputation"]
	for row_index in 2:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		box.add_child(row)
		for offset in 3:
			var id: String = chips[row_index * 3 + offset]
			var chip := _button(id.capitalize(), "log_filter:%s" % id)
			chip.custom_minimum_size = Vector2(0, 88)
			chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			chip.add_theme_font_size_override("font_size", 18)
			if id != filter:
				chip.modulate = Color(0.82, 0.82, 0.82, 1)
			row.add_child(chip)
			_hot(chip, "log_filter:%s" % id)
	var close := _button("Close", "board_close")
	close.custom_minimum_size = Vector2(0, 88)
	box.add_child(close)
	_hot(close, "board_close")
	board_window = Control.new()
	board_window.size_flags_vertical = Control.SIZE_EXPAND_FILL
	board_window.clip_contents = true
	board_window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(board_window)
	board_content = VBoxContainer.new()
	board_content.add_theme_constant_override("separation", 6)
	board_window.add_child(board_content)
	board_offset = 0.0
	var shown := 0
	for entry in state.event_log:
		var row: Dictionary = entry
		var kind := str(row.get("kind", "combat"))
		if filter != "all" and kind != filter:
			continue
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 8)
		var stamp := _label(GameState.log_stamp(int(row.get("t", 0))), 15, Color("8a8074"))
		stamp.custom_minimum_size = Vector2(64, 0)
		line.add_child(stamp)
		var body := _label(str(row.get("text", "")), 16, GameState.log_color(kind))
		body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.add_child(body)
		var rows := maxi(1, int((str(row.get("text", "")).length() + 34) / 35))
		line.custom_minimum_size = Vector2(620, rows * 22 + 4)
		board_content.add_child(line)
		shown += 1
	if shown == 0:
		board_content.add_child(_label("Nothing in this list yet.", 16, Color("b3a394")))
	_show(_board)
	call_deferred("_fit_board")


func show_more(state: GameState) -> void:
	var stage := Economy.village_info(state.village_days)
	var lines: PackedStringArray = []
	lines.append("Village, treasury, guild notice, tips, and settings.")
	show_board("More", lines)
	if board_content == null:
		return
	_board_button("Briar Rest · %s" % str(stage.get("name", "Camp")), "more_village")
	_board_button("Treasury", "more_treasury")
	_board_button("Guild · %s" % Economy.grade_name(state.guild_grade), "more_grade")
	_board_button("Tips %s" % ("on" if state.tips_enabled else "off"), "more_tips")
	_board_button("Settings", "more_settings")


func show_settings(state: GameState) -> void:
	var lines: PackedStringArray = []
	lines.append("Sound stays with this save. Reset starts a new run and keeps the volumes.")
	show_board("Settings", lines)
	if board_content == null:
		return
	_board_button("Sound %s" % ("muted" if state.muted else "on"), "settings_mute")
	_board_button("Effects %d" % state.sfx_volume, "settings_sfx_up")
	_board_button("Effects quieter", "settings_sfx_down")
	_board_button("Ambient %d" % state.music_volume, "settings_music_up")
	_board_button("Ambient quieter", "settings_music_down")
	_board_button("Tips %s" % ("on" if state.tips_enabled else "off"), "settings_tips")
	_board_button("Reset save", "settings_reset")


func show_quit() -> void:
	_clear_layer(_confirm)
	var dim := _dim(_confirm)
	var panel := _panel(dim, 36)
	panel.position = Vector2(56, 420)
	panel.size = Vector2(608, 360)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	box.add_child(_title("Leave the dungeon?"))
	box.add_child(_label("The save is already written.", 18, Color("f4ecdc")))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	var yes := _button("Quit", "quit_yes")
	yes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(yes)
	_hot(yes, "quit_yes")
	var no := _button("Stay", "quit_no")
	no.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(no)
	_hot(no, "quit_no")
	_show(_confirm)


func show_reset_confirm() -> void:
	_clear_layer(_confirm)
	var dim := _dim(_confirm)
	var panel := _panel(dim, 36)
	panel.position = Vector2(56, 400)
	panel.size = Vector2(608, 400)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	box.add_child(_title("Reset this save?"))
	box.add_child(_label("The run starts over at rank G. Sound settings stay.", 18, Color("f4ecdc")))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	var yes := _button("Reset", "reset_yes")
	yes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(yes)
	_hot(yes, "reset_yes")
	var no := _button("Cancel", "reset_no")
	no.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(no)
	_hot(no, "reset_no")
	_show(_confirm)


func _board_button(text: String, act: String) -> void:
	var button := _button(text, act)
	board_content.add_child(button)
	_hot(button, act)


func show_board(title: String, lines: PackedStringArray) -> void:
	_clear_layer(_board)
	var dim := _dim(_board)
	var panel := _panel(dim, 36)
	panel.position = Vector2(28, 80)
	panel.size = Vector2(664, 1080)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	box.add_child(_title(title))
	var close := _button("Close", "board_close")
	box.add_child(close)
	_hot(close, "board_close")
	board_window = Control.new()
	board_window.size_flags_vertical = Control.SIZE_EXPAND_FILL
	board_window.clip_contents = true
	board_window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(board_window)
	board_content = VBoxContainer.new()
	board_content.add_theme_constant_override("separation", 8)
	board_window.add_child(board_content)
	board_offset = 0.0
	for line in lines:
		if line == "":
			continue
		board_content.add_child(_label(line, 18, Color("f4ecdc")))
	_show(_board)
	call_deferred("_fit_board")


func hide_board() -> void:
	_hide(_board)


func scroll_board(delta_y: float) -> void:
	_scroll_pane(board_content, board_window, board_offset, delta_y)
	board_offset = board_content.position.y if board_content != null else 0.0


func scroll_summary(delta_y: float) -> void:
	_scroll_pane(summary_content, summary_window, summary_offset, delta_y)
	summary_offset = summary_content.position.y if summary_content != null else 0.0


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
	_show(_rank)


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
		box.add_child(_label("%d quiet minutes with no mana and no visitors. The halls go dark." % int(Catalog.econ("starvation_days")), 20, Color("f4ecdc")))
	box.add_child(_label("Owned designs reset with the run. You begin again at rank G.", 18, Color("b3a394")))
	var button := _button("Begin again at rank G", "fail_restart")
	box.add_child(button)
	_hot(button, "fail_restart")
	_show(_fail)


func show_info(title: String, body: String, remove_mode: String = "", remove_tip: String = "") -> void:
	_clear_layer(_info)
	info_tip = remove_tip
	var dim := _dim(_info)
	var panel := _panel(dim, 48)
	panel.position = Vector2(48, 280)
	panel.size = Vector2(624, 560)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	box.add_child(_title(title))
	var body_label := _label(body, 18, Color("f4ecdc"))
	body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(body_label)
	if remove_mode != "":
		var remove := _button("Remove", "info_remove" if remove_mode == "ok" else "info_remove_locked")
		if remove_mode != "ok":
			remove.disabled = true
			remove.tooltip_text = remove_tip
			remove.add_theme_color_override("font_disabled_color", Color("8a8074"))
			remove.add_theme_color_override("font_color", Color("8a8074"))
		box.add_child(remove)
		_hot(remove, "info_remove" if remove_mode == "ok" else "info_remove_locked")
		if remove_mode != "ok" and remove_tip != "":
			box.add_child(_label(remove_tip, 16, Color("b3a394")))
	var button := _button("Close", "info_close")
	box.add_child(button)
	_hot(button, "info_close")
	_show(_info)


func show_remove_confirm(quote: Dictionary) -> void:
	_clear_layer(_confirm)
	var dim := _dim(_confirm)
	var panel := _panel(dim, 36)
	panel.position = Vector2(56, 360)
	panel.size = Vector2(608, 460)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	box.add_child(_title("Remove %s?" % str(quote.get("name", "tile"))))
	var detail := ""
	if bool(quote.get("building", false)):
		detail = "Cancels the build. Full refund: %d mana." % int(quote.get("refund", 0))
	else:
		detail = "Refund %d mana." % int(quote.get("refund", 0))
	var content_name := str(quote.get("content_name", ""))
	if content_name != "":
		detail += "\n%s comes with it." % content_name
	if int(quote.get("span", 1)) >= 2:
		detail += "\nAll 4 cells are freed."
	box.add_child(_label(detail, 20, Color("f4ecdc")))
	var warning := str(quote.get("warning", ""))
	if warning != "":
		box.add_child(_label(warning, 18, Color("e07070")))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	var yes := _button("Remove", "remove_yes")
	yes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	yes.add_theme_stylebox_override("normal", ArtBank.flat(Color("c45a4a"), 10))
	yes.add_theme_stylebox_override("hover", ArtBank.flat(Color("d46b5c"), 10))
	yes.add_theme_stylebox_override("pressed", ArtBank.flat(Color("8d3a32"), 10))
	yes.add_theme_color_override("font_color", Color("f4ecdc"))
	row.add_child(yes)
	_hot(yes, "remove_yes")
	var no := _button("Cancel", "remove_no")
	no.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(no)
	_hot(no, "remove_no")
	_show(_confirm)


func hide_confirm() -> void:
	_hide(_confirm)


func hide_info() -> void:
	_hide(_info)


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
	_show(_slot)


func hide_slot() -> void:
	_hide(_slot)


func show_radial(origin: Vector2, actions: Array) -> void:
	_clear_layer(_radial)
	_show(_radial)
	var spots := [Vector2(-170, -96), Vector2(170, -96), Vector2(-170, 96), Vector2(170, 96), Vector2(0, -200)]
	for i in actions.size():
		var action: Dictionary = actions[i]
		var button := _button(str(action["label"]), str(action["id"]))
		button.position = origin + spots[i] - Vector2(84, 44)
		button.size = Vector2(168, 88)
		button.custom_minimum_size = Vector2(168, 88)
		if not bool(action.get("enabled", true)):
			button.modulate = Color(1, 1, 1, 0.45)
		_radial.add_child(button)
		_hot(button, "radial:%s" % action["id"])
	var cancel := _button("Cancel", "radial_cancel")
	cancel.position = origin + Vector2(-84, 168)
	cancel.size = Vector2(168, 88)
	cancel.custom_minimum_size = Vector2(168, 88)
	_radial.add_child(cancel)
	_hot(cancel, "radial:cancel")


func hide_radial() -> void:
	_hide(_radial)


func top_layer() -> String:
	if _confirm.visible:
		return "confirm"
	if _radial.visible:
		return "radial"
	if _slot.visible:
		return "slot"
	if _info.visible:
		return "info"
	if _board.visible:
		return "board"
	if _fail.visible:
		return "fail"
	if _rank.visible:
		return "rank"
	if _summary.visible:
		return "summary"
	if _shop.visible:
		return "shop"
	return ""


func any_modal() -> bool:
	return _shop.visible or _summary.visible or _rank.visible or _fail.visible or _info.visible or _slot.visible or _radial.visible or _board.visible or _confirm.visible


func _fit_board() -> void:
	_fit_lines(board_content, board_window)


func _fit_summary() -> void:
	_fit_lines(summary_content, summary_window)


func _fit_lines(content: Control, window: Control) -> void:
	if content == null or window == null:
		return
	var width: float = window.size.x
	if width < 10.0:
		width = 600.0
	var height := 8.0
	for child in content.get_children():
		child.size.x = width
		if child is Label:
			var label := child as Label
			var rows := maxi(1, label.text.split("\n").size())
			var row_h := 26.0
			label.custom_minimum_size = Vector2(width, row_h * float(rows))
			height += row_h * float(rows) + 8.0
		else:
			var need := maxf(40.0, child.custom_minimum_size.y)
			height += need
	content.size = Vector2(width, height)
	content.custom_minimum_size = Vector2(width, height)
	content.position.y = 0.0


func _scroll_pane(content: Control, window: Control, offset: float, delta_y: float) -> void:
	if content == null or window == null:
		return
	var next := clampf(offset + delta_y, -maxf(0.0, content.size.y - window.size.y), 0.0)
	content.position.y = next


func _fit_shop() -> void:
	if shop_content == null or shop_window == null:
		return
	var width: float = shop_window.size.x
	if width < 10:
		width = 640
	var height := 0.0
	for child in shop_content.get_children():
		child.size.x = width
		height += maxf(156.0, child.custom_minimum_size.y) + 8.0
	shop_content.size = Vector2(width, height)
	shop_content.custom_minimum_size = Vector2(width, height)


func _shop_row(state: GameState, id: String) -> Control:
	var design := Catalog.design(id)
	var status := RankRules.shop_status(state.view(), id)
	var row := PanelContainer.new()
	row.add_theme_stylebox_override("panel", ArtBank.flat(Color("2e2438"), 8))
	row.custom_minimum_size = Vector2(0, 156)
	var box := HBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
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
	var facts := Economy.design_facts(design)
	if facts != "":
		text.add_child(_label(facts, 15, Color("f4ecdc")))
	var source := Economy.source_text(design, state.absorb)
	var rank_short := Catalog.rank_index(state.rank) < Catalog.rank_index(str(design.get("rank", "G")))
	var detail := source
	if status == "owned":
		if str(design.get("kind", "")) in ["tile", "trap", "monster"]:
			detail = "Owned · %s · place %d" % [source, int(design.get("placement_cost", 0))]
		else:
			detail = "Owned · %s" % source
	elif status == "locked":
		detail = "Rank %s" % design.get("rank", "") if rank_short else source
	elif bool(design.get("granted_by_rank", false)):
		detail = "Free at rank %s" % design.get("rank", "")
	else:
		detail = "%s · Buy for %d mana" % [source, int(design.get("design_cost", 0))]
	text.add_child(_label(detail, 15, Color("b3a394")))
	if status == "buyable" and not bool(design.get("granted_by_rank", false)):
		var button := _button("Buy", "buy:%s" % id)
		button.custom_minimum_size = Vector2(120, 88)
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


func _instant() -> bool:
	return OS.get_cmdline_user_args().has("--screenshots") or OS.get_cmdline_user_args().has("--touch-check")


func _show(layer: Control) -> void:
	layer.visible = true
	if _instant():
		layer.modulate.a = 1.0
		return
	layer.modulate.a = 0.0
	var tw := layer.create_tween()
	tw.tween_property(layer, "modulate:a", 1.0, 0.16)


func _hide(layer: Control) -> void:
	if _instant() or not layer.visible:
		layer.visible = false
		layer.modulate.a = 1.0
		return
	var tw := layer.create_tween()
	tw.tween_property(layer, "modulate:a", 0.0, 0.12)
	tw.tween_callback(func() -> void:
		layer.visible = false
		layer.modulate.a = 1.0
	)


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
	button.custom_minimum_size = Vector2(0, 88)
	button.add_theme_font_size_override("font_size", 20)
	button.add_theme_color_override("font_color", Color("1a120c"))
	button.add_theme_stylebox_override("normal", ArtBank.flat(Color("f0c14a"), 10))
	button.add_theme_stylebox_override("hover", ArtBank.flat(Color("ffd56a"), 10))
	button.add_theme_stylebox_override("pressed", ArtBank.flat(Color("c8962e"), 10))
	button.add_theme_stylebox_override("disabled", ArtBank.flat(Color("5c5346"), 10))
	return button
