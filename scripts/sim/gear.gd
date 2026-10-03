extends RefCounted
class_name Gear


static func drop_for(cls: String, band: String) -> Dictionary:
	Catalog.load_all()
	var fallback: Dictionary = {}
	for entry in Catalog.gear:
		var item: Dictionary = entry
		if str(item.get("cls", "")) == cls and str(item.get("band", "")) == band:
			return item.duplicate(true)
		if str(item.get("cls", "")) == cls and fallback.is_empty():
			fallback = item
	if fallback.is_empty() and not Catalog.gear.is_empty():
		var first: Dictionary = Catalog.gear[0]
		return first.duplicate(true)
	return fallback.duplicate(true)
