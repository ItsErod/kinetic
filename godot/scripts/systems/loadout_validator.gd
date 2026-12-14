extends RefCounted

const SLOTS := ["primary", "sidearm", "blade", "tactical"]

static func validate(loadout: Dictionary, catalog: Dictionary) -> Dictionary:
	var result = {
		"ok": true,
		"errors": []
	}

	for slot in SLOTS:
		if not loadout.has(slot):
			result.errors.append("Missing slot: " + slot)
			result.ok = false
			continue
		
		var item_id = loadout[slot]
		
		if not catalog.has(slot) or not catalog[slot].has(item_id):
			result.errors.append("Invalid item ID '" + item_id + "' for slot: " + slot)
			result.ok = false
			continue
	
	var seen_items = {}
	for slot in SLOTS:
		var item_id = loadout[slot]
		if seen_items.has(item_id):
			result.errors.append("Duplicate item ID '" + item_id + "' across slots")
			result.ok = false
		else:
			seen_items[item_id] = true
	
	return result

static func default_loadout() -> Dictionary:
	return {
		"primary": "default_primary",
		"sidearm": "default_sidearm",
		"blade": "default_blade",
		"tactical": "default_tactical"
	}
