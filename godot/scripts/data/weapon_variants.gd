extends RefCounted
## i08n (hub demo): sight and skin variants for the code weapons of game/weapon_models.gd, plus the armory display
## layout that shows them. Few options by design (Ethan): 3 sights and 3 skins. The pistol keeps its stock RMR red
## dot (no sight variants) and adds one worn grey finish for the display only. Knives take the skin on the handle.
## Read by weapons/weapon_display.gd. Later the gunsmith page of the wrist tablet can read the same tables.

const SIGHTS: Array[String] = ["iron", "holo", "reflex"]
const SIGHT_NAMES := {"iron": "IRON", "holo": "HOLO", "reflex": "REFLEX"}
const SKINS: Array[String] = ["black", "olive", "sand"]
const WORN := "worn_grey"
## Muted paint tints (no saturated colour: team red and blue are the only saturated hues in the hub).
const SKIN_TINTS := {
	"black": Color(0.1, 0.1, 0.105),
	"olive": Color(0.3, 0.31, 0.24),
	"sand": Color(0.55, 0.49, 0.37),
	"worn_grey": Color(0.36, 0.36, 0.35),
}
const SKIN_ROUGH := {"black": -1.0, "olive": 0.62, "sand": 0.68, "worn_grey": 0.74}
const SKIN_NAMES := {"black": "BLACK", "olive": "OLIVE", "sand": "SAND", "worn_grey": "WORN GREY"}
## Which material kinds of the code mesh take the skin. Guns: receiver and furniture. Knife: the handle.
const SKIN_KINDS := {
	"carbine": ["cerakote", "weapon_polymer"],
	"smg": ["cerakote", "weapon_polymer"],
	"pistol": ["cerakote", "weapon_polymer"],
	"knife": ["grip"],
}
## Ids with a swappable rail optic. The value is where weapon_models.gd builds the stock holo sight ("at"), the
## top of the rail body ("rail_y") and where iron sights stand ("rear", "front"), in weapon space (barrel -Z, top +Y).
const OPTIC_MOUNTS := {
	"carbine": {"at": Vector3(0, 0.1, -0.06), "rail_y": 0.092, "rear": 0.035, "front": -0.43},
	"smg": {"at": Vector3(0, 0.088, -0.1), "rail_y": 0.081, "rear": -0.035, "front": -0.205},
}
## The code weapons ship with this sight (built into the mesh).
const STOCK_SIGHT := "holo"

## Armory display, in the armory's own (i06) frame; hub_rooms.gd ARMORY_TRANSFORM turns local +x into world -z,
## so local x 56.86 is the north wall bay line (world z -47.9) and local z 6..18 is world x 26..38.
## Each bay: centre z along the wall, title, and the pieces as [id, sight, skin].
const BAYS := [
	{"z": 8.1, "title": "BAY 1   /   CARBINE", "style": "upright", "items": [
		["carbine", "iron", "black"], ["carbine", "holo", "olive"], ["carbine", "reflex", "sand"]]},
	{"z": 12.0, "title": "BAY 2   /   SMG", "style": "rows", "items": [
		["smg", "iron", "black"], ["smg", "holo", "olive"], ["smg", "reflex", "sand"]]},
	{"z": 15.9, "title": "BAY 3   /   SIDEARM", "style": "sidearm", "items": [
		["pistol", "", "black"], ["pistol", "", "olive"], ["pistol", "", "sand"], ["pistol", "", "worn_grey"],
		["knife", "", "black"], ["knife", "", "olive"], ["knife", "", "sand"]]},
]


static func skin_tint(skin: String) -> Color:
	return SKIN_TINTS.get(skin, SKIN_TINTS["black"])


static func has_optic_mount(id: String) -> bool:
	return OPTIC_MOUNTS.has(id)


static func piece_count() -> int:
	var n := 0
	for bay: Dictionary in BAYS:
		n += (bay["items"] as Array).size()
	return n
