extends Node

const REFRESH_SECONDS := 0.5
const TAG_HEIGHT := 2.1
const TEAM_RANGE := 25.0
const ENEMY_RANGE := 15.0
const FONT_SIZE := 32
const OUTLINE_SIZE := 6
const TEAM_COLORS := {
	"red": Color(0.93, 0.33, 0.32),
	"blue": Color(0.38, 0.62, 1.0),
}

var _remaining := 0.0
var _tags: Array[Label3D] = []


func _process(delta: float) -> void:
	_remaining -= delta
	if _remaining > 0.0:
		return
	_remaining = REFRESH_SECONDS
	_refresh()


func _refresh() -> void:
	var tree := get_tree()
	if tree == null:
		return
	var player: Node3D = null
	for member in tree.get_nodes_in_group("player"):
		if member is Node3D:
			player = member
			break
	var viewport := get_viewport()
	var camera := viewport.get_camera_3d() if viewport != null else null
	var player_team := _team_of(player)
	var current: Array[Label3D] = []
	var bots := tree.get_nodes_in_group("bot")
	for member in tree.get_nodes_in_group("bots"):
		if not member.is_in_group("bot"):
			bots.append(member)
	for bot in bots:
		if not bot is Node3D or bot.is_in_group("player") or bot.is_queued_for_deletion():
			continue
		var tag := _tag_for(bot)
		if tag == null:
			continue
		current.append(tag)
		var callsign := str(bot.get_meta("callsign", "")).strip_edges()
		tag.text = callsign if not callsign.is_empty() else str(bot.name)
		var team := _team_of(bot)
		tag.modulate = TEAM_COLORS.get(team, Color.WHITE)
		var friendly := TEAM_COLORS.has(team) and team == player_team
		tag.no_depth_test = friendly
		tag.visible = _in_range_and_view(bot, player, camera, friendly)

	for tag in _tags:
		if is_instance_valid(tag) and not current.has(tag):
			tag.hide()
			tag.queue_free()
	_tags = current


func _tag_for(bot: Node3D) -> Label3D:
	var existing := bot.get_node_or_null("RfNameTag")
	if existing != null:
		return existing as Label3D
	var tag := Label3D.new()
	tag.name = "RfNameTag"
	tag.position = Vector3.UP * TAG_HEIGHT
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.font_size = FONT_SIZE
	tag.outline_size = OUTLINE_SIZE
	tag.outline_modulate = Color.BLACK
	bot.add_child(tag)
	return tag


func _team_of(member: Node) -> String:
	if member == null:
		return ""
	if member.has_meta("team"):
		return str(member.get_meta("team")).to_lower()
	if "team" in member:
		return str(member.get("team")).to_lower()
	var manager := get_tree().get_first_node_in_group("team_manager")
	if manager != null and manager.has_method("team_of"):
		return str(manager.call("team_of", member)).to_lower()
	return ""


func _in_range_and_view(bot: Node3D, player: Node3D, camera: Camera3D, friendly: bool) -> bool:
	if player == null:
		return false
	var distance := player.global_position.distance_to(bot.global_position)
	if friendly:
		return distance <= TEAM_RANGE
	if camera == null or distance >= ENEMY_RANGE:
		return false
	return camera.is_position_in_frustum(bot.global_position + Vector3.UP * TAG_HEIGHT)


func _exit_tree() -> void:
	for tag in _tags:
		if is_instance_valid(tag):
			tag.queue_free()
	_tags.clear()
