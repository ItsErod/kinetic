class_name ScoreboardSort
extends RefCounted


static func sort_rows(rows: Array[Dictionary]) -> Array[Dictionary]:
	var sorted: Array[Dictionary] = rows.duplicate()
	sorted.sort_custom(_comes_before)
	return sorted


## Sum player scores for each recognized team.
static func team_totals(rows: Array[Dictionary]) -> Dictionary:
	var totals: Dictionary = {"red": 0, "blue": 0}
	for row in rows:
		var team: String = _text(row, "team")
		if totals.has(team):
			totals[team] += _number(row, "score")
	return totals


## Highest score wins; ties use the scoreboard ordering.
static func mvp(rows: Array[Dictionary]) -> String:
	if rows.is_empty():
		return ""
	var best: Dictionary = rows[0]
	for index in range(1, rows.size()):
		var row: Dictionary = rows[index]
		var score: int = _number(row, "score")
		var best_score: int = _number(best, "score")
		if score > best_score or (score == best_score and _comes_before(row, best)):
			best = row
	return _text(best, "name")


static func _comes_before(a: Dictionary, b: Dictionary) -> bool:
	var a_kills: int = _number(a, "kills")
	var b_kills: int = _number(b, "kills")
	if a_kills != b_kills:
		return a_kills > b_kills
	var a_deaths: int = _number(a, "deaths")
	var b_deaths: int = _number(b, "deaths")
	if a_deaths != b_deaths:
		return a_deaths < b_deaths
	return _text(a, "name") < _text(b, "name")


static func _number(row: Dictionary, key: String) -> int:
	var value: Variant = row.get(key, 0)
	if value == null:
		return 0
	return int(value)


static func _text(row: Dictionary, key: String) -> String:
	var value: Variant = row.get(key, "")
	if value == null:
		return ""
	return str(value)
