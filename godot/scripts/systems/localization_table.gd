## Autoload or child of root; group "localization".

class_name LocalizationTable
extends Node

signal locale_changed(code: String)

var _locales: Dictionary = {
	"en": {
		"play": "Play",
		"resume": "Resume",
		"settings": "Settings",
		"quit": "Quit",
		"warmup": "Warmup",
		"overtime": "Overtime",
		"victory": "Victory",
		"defeat": "Defeat",
		"red_team": "Red Team",
		"blue_team": "Blue Team",
		"reload": "Reload",
		"interact": "Interact",
	},
	"fr": {
		"play": "Jouer",
		"resume": "Reprendre",
		"settings": "Paramètres",
		"quit": "Quitter",
		"warmup": "Échauffement",
		"overtime": "Prolongation",
		"victory": "Victoire",
		"defeat": "Défaite",
		"red_team": "Équipe rouge",
		"blue_team": "Équipe bleue",
		"reload": "Recharger",
		"interact": "Interagir",
	},
}

var _current: String = "en"


func _ready() -> void:
	add_to_group("localization")
	_current = "en"
	locale_changed.emit(_current)


func set_locale(code: String) -> void:
	if code == _current:
		return
	if not _locales.has(code):
		code = "en"
	_current = code
	locale_changed.emit(_current)


func get_locale() -> String:
	return _current


func available_locales() -> Array:
	return _locales.keys()


func add_strings(locale: String, dict: Dictionary) -> void:
	if not _locales.has(locale):
		_locales[locale] = {}
	_locales[locale].merge(dict)


func tr_key(key: String, args: Array = []) -> String:
	var text: String = _lookup(key)
	if args.is_empty():
		return text
	var result := text
	for i in range(args.size()):
		result = result.replace("{%d}" % i, str(args[i]))
	return result


func _lookup(key: String) -> String:
	if _locales.has(_current) and _locales[_current].has(key):
		return str(_locales[_current][key])
	if _locales.has("en") and _locales["en"].has(key):
		return str(_locales["en"][key])
	return key
