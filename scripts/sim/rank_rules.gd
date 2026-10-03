extends RefCounted
class_name RankRules


static func trial_done(state: Dictionary, trial: String, needed: int) -> bool:
	if trial == "" or trial == null:
		return true
	if trial == "happy_exits":
		return int(state.get("happy_exits", 0)) >= needed
	if trial == "survive_veteran":
		return bool(state.get("veteran_survived", false))
	return false


static func evaluate(state: Dictionary) -> Dictionary:
	var current := str(state.get("rank", "G"))
	var nxt := Catalog.next_rank(current)
	if nxt == "" or not Catalog.ranks.has(nxt):
		return {"ready": false, "next": "", "xp_ok": false, "rep_ok": false, "trial_ok": false, "missing": "v0 ends at D"}
	var spec: Dictionary = Catalog.ranks[nxt]
	var xp_ok := int(state.get("core_xp", 0)) >= int(spec["xp"])
	var rep_ok := int(state.get("reputation", 0)) >= int(spec["rep"])
	var trial_ok := trial_done(state, str(spec.get("trial", "")), int(spec.get("trial_count", 0)))
	var missing := ""
	if not xp_ok:
		missing = "Core XP %d/%d" % [int(state.get("core_xp", 0)), int(spec["xp"])]
	elif not rep_ok:
		missing = "Reputation %d/%d" % [int(state.get("reputation", 0)), int(spec["rep"])]
	elif not trial_ok:
		missing = trial_text(state, nxt)
	return {
		"ready": xp_ok and rep_ok and trial_ok,
		"next": nxt,
		"xp_ok": xp_ok,
		"rep_ok": rep_ok,
		"trial_ok": trial_ok,
		"missing": missing,
		"xp_need": int(spec["xp"]),
		"rep_need": int(spec["rep"]),
	}


static func offers_for(rank: String, _owned_upgrades: Dictionary) -> Array:
	if not Catalog.ranks.has(rank):
		return []
	var spec: Dictionary = Catalog.ranks[rank]
	var picked: Array = []
	for id in spec.get("offers", []):
		picked.append(str(id))
	return picked


static func trial_text(state: Dictionary, rank: String) -> String:
	if not Catalog.ranks.has(rank):
		return ""
	var spec: Dictionary = Catalog.ranks[rank]
	var trial := str(spec.get("trial", ""))
	if trial == "happy_exits":
		return "Trial: happy exits %d/%d" % [int(state.get("happy_exits", 0)), int(spec["trial_count"])]
	if trial == "survive_veteran":
		if bool(state.get("veteran_survived", false)):
			return "Trial: survived a Veteran party"
		return "Trial: survive a Veteran party"
	return ""


static func shop_status(state: Dictionary, design_id: String) -> String:
	var design := Catalog.design(design_id)
	if design.is_empty():
		return "locked"
	var owned: Dictionary = state.get("owned", {})
	if owned.has(design_id) or (design_id == "floor_2" and int(state.get("floor_count", 1)) >= 2):
		return "owned"
	if Catalog.rank_index(str(state.get("rank", "G"))) < Catalog.rank_index(str(design.get("rank", "G"))):
		return "locked"
	var absorb: Dictionary = state.get("absorb", {})
	if not Economy.absorb_ready(design, absorb):
		return "locked"
	return "buyable"
