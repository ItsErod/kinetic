## Autoload or group "lore_data" - Bastion tablet logs (pure data, no scene access)
extends RefCounted


static func collection() -> String:
	return "bastion"


static func entries() -> Array:
	return [
		{
			"id": "bastion_log_01",
			"title": "Perimeter Sweep",
			"author": "Sgt. Vane",
			"body": "All sectors nominal. Drone grid holding at 98 percent. No intrusions in the last six hours. The Kestrel relay is quiet again, which is worse than the noise.",
		},
		{
			"id": "bastion_log_02",
			"title": "Relay Anomaly",
			"author": "Sgt. Vane",
			"body": "Kestrel relay pinged at 0300 with a burst that matched no known signature. I flagged it to Command. They told me to log it and move on. I am logging it and moving on. I am not comfortable.",
		},
		{
			"id": "bastion_log_03",
			"title": "Drone Loss",
			"author": "Sgt. Vane",
			"body": "Lost two sweep drones on the east face. No debris, no signal, no cause. The grid re-routed around the gap without complaint. I do not like things that fail without a sound.",
		},
		{
			"id": "bastion_log_04",
			"title": "Command Silence",
			"author": "Sgt. Vane",
			"body": "Third day without a reply from Command on the relay anomaly. The Bastion holds. The drones hold. I hold. I am starting to wonder what we are actually defending against.",
		},
		{
			"id": "bastion_log_05",
			"title": "Final Entry",
			"author": "Sgt. Vane",
			"body": "If you are reading this, the Bastion is gone or I am. The relay burst is not a weapon. It is a voice. It is asking to be answered. I am going to answer it. Do not follow me.",
		},
	]


static func get_entry(id: String) -> Dictionary:
	for entry in entries():
		if entry.get("id", "") == id:
			return entry
	return {}


static func count() -> int:
	return entries().size()
