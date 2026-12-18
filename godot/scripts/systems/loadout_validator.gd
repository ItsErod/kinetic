## This script validates a player's loadout against an item catalog and checks for duplicates.
extends RefCounted

## Holds the valid weapon slots for a character.
const SLOTS := ["primary", "sidearm", "blade", "tactical"]

## Validates if the given loadout is compatible with the provided catalog.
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

## Provides a default loadout configuration with predefined items for each slot.
static func default_loadout() -> Dictionary:
	return {
		"primary": "default_primary",
		"sidearm": "default_sidearm",
		"blade": "default_blade",
		"tactical": "default_tactical"
	}
