## Autoload or instantiate as a plain RefCounted; no scene access.
class_name MatchResults
extends RefCounted

var winner: String = ""
var duration: float = 0.0
var team_scores: Dictionary = {"red": 0.0, "blue": 0.0}
var players: Array = []

func add_player(name: String, team: String) -> void:
	players.append({
		"name": name,
		"team": team,
		"kills": 0,
		"deaths": 0,
		"assists": 0,
		"damage": 0.0,
		"score": 0.0,
	})

func _find_player(name: String) -> Dictionary:
	for p in players:
		if p.get("name") == name:
			return p
	return {}

func record_kill(killer: String, victim: String) -> void:
	var k := _find_player(killer)
	if not k.is_empty():
		k["kills"] = int(k.get("kills", 0)) + 1
		k["score"] = float(k.get("score", 0.0)) + 100.0
	var v := _find_player(victim)
	if not v.is_empty():
		v["deaths"] = int(v.get("deaths", 0)) + 1
		v["score"] = float(v.get("score", 0.0)) - 50.0

func record_damage(name: String, amount: float) -> void:
	var p := _find_player(name)
	if p.is_empty():
		return
	p["damage"] = float(p.get("damage", 0.0)) + amount
	p["score"] = float(p.get("score", 0.0)) + amount * 0.1
	if "team" in p and p["team"] in team_scores:
		team_scores[p["team"]] = float(team_scores[p["team"]]) + amount * 0.1

func finalize(winner: String) -> void:
	self.winner = winner
	for p in players:
		if "team" in p and p["team"] == winner:
			p["score"] = float(p.get("score", 0.0)) + 500.0

func to_dict() -> Dictionary:
	var out := {
		"winner": winner,
		"duration": duration,
		"team_scores": team_scores.duplicate(),
		"players": [],
	}
	for p in players:
		out["players"].append(p.duplicate())
	return out

static func from_dict(d: Dictionary) -> MatchResults:
	var r := MatchResults.new()
	r.winner = str(d.get("winner", ""))
	r.duration = float(d.get("duration", 0.0))
	var ts: Dictionary = d.get("team_scores", {})
	r.team_scores = {"red": 0.0, "blue": 0.0}
	for key in ts:
		r.team_scores[key] = float(ts[key])
	var pl: Array = d.get("players", [])
	for p in pl:
		if typeof(p) == TYPE_DICTIONARY:
			r.players.append(p.duplicate())
	return r

func top_player() -> Dictionary:
	var best: Dictionary = {}
	var best_score := -1.0
	for p in players:
		var s := float(p.get("score", 0.0))
		if s > best_score:
			best_score = s
			best = p
	return best

func team_total(team: String, stat: String) -> float:
	var total := 0.0
	for p in players:
		if p.get("team") == team:
			total += float(p.get(stat, 0.0))
	return total
