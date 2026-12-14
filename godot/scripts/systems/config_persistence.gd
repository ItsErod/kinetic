## Autoload: add ConfigPersistence as an autoload singleton named ConfigPersistence.
class_name ConfigPersistence
extends Node

signal value_changed(section: String, key: String, value: Variant)
signal saved

const CONFIG_PATH := "user://m5_config.cfg"
const SCHEMA_VERSION := 1
const SAVE_DEBOUNCE := 0.5

var _config: ConfigFile
var _dirty := false
var _save_timer: Timer
var _migrations: Array[Callable] = []

func _ready() -> void:
	add_to_group("config_persistence")
	_config = ConfigFile.new()
	_save_timer = Timer.new()
	_save_timer.wait_time = SAVE_DEBOUNCE
	_save_timer.one_shot = true
	_save_timer.timeout.connect(_on_save_timer_timeout)
	add_child(_save_timer)
	_load()
	_apply_migrations()

func get_value(section: String, key: String, default: Variant) -> Variant:
	if _config == null:
		return default
	return _config.get_value(section, key, default)

func set_value(section: String, key: String, value: Variant) -> void:
	if _config == null:
		return
	_config.set_value(section, key, value)
	_dirty = true
	_save_timer.start()
	value_changed.emit(section, key, value)

func has_value(section: String, key: String) -> bool:
	if _config == null:
		return false
	return _config.has_section_key(section, key)

func remove_value(section: String, key: String) -> void:
	if _config == null:
		return
	if _config.has_section_key(section, key):
		_config.erase_section_key(section, key)
		_dirty = true
		_save_timer.start()
		value_changed.emit(section, key, null)

func save_now() -> void:
	if _config == null:
		return
	_dirty = false
	_save_timer.stop()
	var err := _config.save(CONFIG_PATH)
	if err == OK:
		saved.emit()

func reload() -> void:
	_load()
	_apply_migrations()

func reset_section(section: String) -> void:
	if _config == null:
		return
	if _config.has_section(section):
		_config.erase_section(section)
		_dirty = true
		_save_timer.start()

func register_migration(callable: Callable) -> void:
	_migrations.append(callable)

func _load() -> void:
	var err := _config.load(CONFIG_PATH)
	if err != OK:
		_config = ConfigFile.new()
		_config.set_value("meta", "schema_version", SCHEMA_VERSION)
		_dirty = true
		_save_timer.start()
		return
	var ver := int(_config.get_value("meta", "schema_version", 0))
	if ver < SCHEMA_VERSION:
		_config.set_value("meta", "schema_version", SCHEMA_VERSION)
		_dirty = true
		_save_timer.start()

func _apply_migrations() -> void:
	for m in _migrations:
		if m.is_valid():
			m.call(self)

func _on_save_timer_timeout() -> void:
	if _dirty:
		save_now()
