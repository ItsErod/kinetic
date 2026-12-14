extends RefCounted
## Crumble platform state machine, stepped by hand: a body entering the sensor runs
## PRIMED -> FALLING -> GONE -> REBUILDING -> IDLE within delay + fall + respawn + rebuild time,
## with collision off while GONE and back on at IDLE.

const Tuning = preload("res://scripts/tuning.gd")
const CrumblePlatformScript = preload("res://scripts/props/crumble_platform.gd")
const HubCrumbleScript = preload("res://scripts/hub/hub_crumble_platforms.gd")

const DT := 1.0 / 60.0


func test_six_placements() -> bool:
	if HubCrumbleScript.PLATFORMS.size() != 6:
		print("test_six_placements: expected 6 placements, got %d" % HubCrumbleScript.PLATFORMS.size())
		return false
	return true


func test_crumble_cycle() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		print("test_crumble_cycle: no SceneTree")
		return false
	var p = CrumblePlatformScript.new()
	p.set_physics_process(false)  # stepped by hand below
	tree.root.add_child(p)
	var ok := _run_cycle(p)
	p.queue_free()
	return ok


func _run_cycle(p) -> bool:
	if not p.is_in_group("crumble_platforms"):
		print("test_crumble_cycle: not in group crumble_platforms")
		return false
	if p.state != p.State.IDLE or not p.is_solid():
		print("test_crumble_cycle: should start IDLE and solid")
		return false
	var body := CharacterBody3D.new()
	p._on_sensor_body_entered(body)
	body.free()
	if p.state != p.State.PRIMED:
		print("test_crumble_cycle: body entering sensor should prime, got " + p.state_name())
		return false
	var budget := Tuning.CRUMBLE_DELAY + Tuning.CRUMBLE_FALL_TIME + Tuning.CRUMBLE_RESPAWN + Tuning.CRUMBLE_REBUILD_TIME
	var seen := {}
	var t := 0.0
	while t < budget + 0.25:
		p._advance(DT)
		t += DT
		seen[p.state_name()] = true
		if p.state == p.State.GONE and (p.is_solid() or p._body.collision_layer != 0):
			print("test_crumble_cycle: collision still on while GONE")
			return false
		if p.state == p.State.IDLE:
			break
	for s in ["FALLING", "GONE", "REBUILDING", "IDLE"]:
		if not seen.has(s):
			print("test_crumble_cycle: never reached " + s)
			return false
	if p.state != p.State.IDLE:
		print("test_crumble_cycle: not IDLE after %.2f s, got %s" % [t, p.state_name()])
		return false
	if not p.is_solid() or p._body.collision_layer == 0:
		print("test_crumble_cycle: collision not restored at IDLE")
		return false
	p.trigger()
	p.reset()
	if p.state != p.State.IDLE or not p.is_solid():
		print("test_crumble_cycle: reset() should restore IDLE and solid")
		return false
	return true
