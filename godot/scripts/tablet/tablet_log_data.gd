extends RefCounted
## Autoload-free data module. Include via preload or load in the tablet page.

static func entries() -> Array:
	var list: Array = []
	list.append(_mk("log_01", "Foundry Intake Calibration", "2087-03-14",
		"Foundry line two completed its quarterly intake calibration. Nanobot yield held at 98.2 percent, within tolerance. One batch showed minor lattice drift in the shell polymer. The drift was logged and the batch quarantined for review. No field units were affected. The line is cleared for the next training cycle."))
	list.append(_mk("log_02", "Perimeter Sensor Sweep", "2087-03-15",
		"ARGUS ran a full perimeter sweep at 0400. All fourteen sensor nodes reported nominal. Two nodes on the east ridge showed dust buildup on the lens. Cleaning drones were dispatched and the lenses are clear. No intrusions were detected. The sweep will repeat on schedule."))
	list.append(_mk("log_03", "Kestrel Tactical Range Day", "2087-03-16",
		"Kestrel Tactical ran a live-fire session on range three. The red team completed all scheduled drills. Two targets were replaced after impact damage. The range floor was swept and cleared by 1800. No injuries were reported. The range is open for the next booking."))
	list.append(_mk("log_04", "Bastion Security Drill", "2087-03-17",
		"Bastion Security held a defensive drill in the west compound. The blue team held the line for the full duration. Two simulated breaches were contained within protocol. Debrief notes were filed with the training office. The compound was reset for the next session."))
	list.append(_mk("log_05", "Foundry Power Draw Audit", "2087-03-18",
		"ARGUS audited the foundry power draw over the last week. Consumption was 4 percent above the baseline. The excess traced to a cooling loop running longer than expected. The loop was recalibrated and draw returned to normal. No hardware faults were found. The audit will continue monthly."))
	list.append(_mk("log_06", "Ridge Weather Station", "2087-03-19",
		"The ridge weather station reported a cold front moving in. Wind gusts reached 60 km/h on the upper deck. Outdoor training was paused for two hours. All equipment was secured and covered. Conditions cleared by midday. The station is back to normal readings."))
	list.append(_mk("log_07", "Nanobot Recall Check", "2087-03-20",
		"A routine recall check was run on all deployed nanobots. Every unit responded to the recall signal. Three units were found in the maintenance bay and were collected. The units were inspected and returned to the pool. No anomalies were noted. The check is complete."))
	list.append(_mk("log_08", "Training Schedule Update", "2087-03-21",
		"The weekly training schedule was updated for the coming week. Kestrel Tactical holds range three on Tuesday and Thursday. Bastion Security holds the west compound on Wednesday. The foundry is reserved for research on Friday. Contractors have been notified. The schedule is locked."))
	list.append(_mk("log_09", "ARGUS Core Diagnostics", "2087-03-22",
		"ARGUS completed its scheduled core diagnostics. All subsystems reported healthy. Memory usage was within the expected band. One cache partition showed a slow response and was flushed. The partition is back to normal. No action is required beyond routine monitoring."))
	list.append(_mk("log_10", "East Gate Maintenance", "2087-03-23",
		"The east gate actuator showed a slight lag during the last cycle. The actuator was inspected and the drive lubricant was replaced. The gate now opens and closes smoothly. No structural issues were found. The gate is cleared for normal use."))
	list.append(_mk("log_11", "Research Bay Note", "2087-03-24",
		"The research bay logged a small experiment on shell polymer variants. The new variant showed a 1 percent improvement in impact resistance. The result is preliminary and needs more trials. The sample is stored in the bay for follow-up. No production change is planned yet."))
	list.append(_mk("log_12", "Weekend Facility Walk", "2087-03-25",
		"A full facility walk was completed over the weekend. All corridors, bays, and ranges were checked. Two light fixtures in the east corridor were replaced. The walk found no safety concerns. The facility is ready for the next training week. The report is filed with ARGUS."))
	return list


static func get_entry(id: String) -> Dictionary:
	for e in entries():
		if e.get("id", "") == id:
			return e
	return {}


static func count() -> int:
	return entries().size()


static func _mk(id: String, title: String, date: String, body: String) -> Dictionary:
	return {"id": id, "title": title, "date": date, "body": body}
