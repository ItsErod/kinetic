## This class defines a schema for game settings and provides methods to sanitize input values.
extends RefCounted

class_name SettingsSchema

## Holds the schema definition for various game settings with their types, ranges, and default values.
const SCHEMA := {
	"fov": { "type": "float", "min": 60.0, "max": 110.0, "default": 90.0 },
	"sensitivity": { "type": "float", "min": 0.1, "max": 10.0, "default": 2.0 },
	"master_volume": { "type": "float", "min": 0.0, "max": 1.0, "default": 0.8 },
	"hud_color": { "type": "string", "default": "#33CCFF" },
	"shadow_quality": { "type": "int", "min": 0, "max": 3, "default": 2 }
}

## Sanitizes input settings by ensuring they adhere to the defined schema constraints.
static func sanitize(values: Dictionary) -> Dictionary:
	var sanitized_values = {}
	for key in values.keys():
		if key in SCHEMA:
			var setting = SCHEMA[key]
			match setting.type:
				"float":
					sanitized_values[key] = clamp(values[key], setting.min, setting.max)
				"int":
					sanitized_values[key] = int(clamp(values[key], setting.min, setting.max))
				"string":
					sanitized_values[key] = str(values[key])
	
	for key in SCHEMA.keys():
		if not key in sanitized_values:
			sanitized_values[key] = SCHEMA[key].default
	
	return sanitized_values

## Returns a dictionary of default settings based on the schema.
static func defaults() -> Dictionary:
	var default_values = {}
	for key in SCHEMA.keys():
		default_values[key] = SCHEMA[key].default
	return default_values
