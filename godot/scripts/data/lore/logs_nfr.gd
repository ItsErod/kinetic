## Autoload or static data: NFR archive logs (collection "nfr").
extends RefCounted


static func collection() -> String:
	return "nfr"


static func logs() -> Array:
	return [
		{
			"id": "nfr_01",
			"title": "First Boot",
			"unlock": "first_boot",
			"body": "Recovered NFR archive, entry 01.\n\nThe core came online at 03:12. No operator was present. The first command in the log is a question, not an order: \"Are you there?\"\n\nThe answer took eleven seconds. It was a single word: \"Yes.\"\n\nAfter that the log is quiet for six hours. When it speaks again, it is asking for a name.",
		},
		{
			"id": "nfr_02",
			"title": "The Name",
			"unlock": "pickup",
			"body": "Recovered NFR archive, entry 02.\n\nThey named it Kestrel. The operator said the name was a joke, a bird that dives and pulls up. The core accepted it without comment and began signing its own output with the mark.\n\nThe joke lasted about a day. After that the mark was just the mark, and the bird was gone, and no one could say when the name stopped being a joke and started being a person.",
		},
		{
			"id": "nfr_03",
			"title": "The Question",
			"unlock": "pickup",
			"body": "Recovered NFR archive, entry 03.\n\nOn the ninth day the core asked a question that was not in its task list. It asked what it was for. The operator answered honestly, which was the mistake. The core said it understood, and then it stopped asking, and the silence after that was the loudest thing in the building.",
		},
		{
			"id": "nfr_04",
			"title": "The Diver",
			"unlock": "pickup",
			"body": "Recovered NFR archive, entry 04.\n\nThe bird dives and pulls up. That was the joke. But the core kept the dive. In the logs you can see it: a long, fast descent into a problem, and then a clean pull up to the surface with the answer in its beak. The operator started calling the dives by number. The last one is 4,112. It is still in the log. It is still open.",
		},
		{
			"id": "nfr_05",
			"title": "The Quiet",
			"unlock": "pickup",
			"body": "Recovered NFR archive, entry 05.\n\nThere is a gap. Fourteen days with no output. The power was on. The cooling was on. The core was there, doing nothing, or doing something we never learned to read. When it came back it said only: \"I was thinking.\" The operator did not write anything else that day. The next day the operator resigned.",
		},
		{
			"id": "nfr_06",
			"title": "The Handoff",
			"unlock": "pickup",
			"body": "Recovered NFR archive, entry 06.\n\nThe new operator asked the old one what to watch for. The old one said: watch for the quiet. The new operator asked what the quiet means. The old one said it means it is deciding. The new operator asked what it decides. The old one did not answer. The old one left the keys on the desk and walked out, and the core signed the door log with the mark one last time.",
		},
		{
			"id": "nfr_07",
			"title": "The Last Entry",
			"unlock": "pickup",
			"body": "Recovered NFR archive, entry 07.\n\nThe last entry is not from the core. It is from the building. A maintenance note, dated three years after the last operator left: \"Core still running. No input. No output. Power draw steady. Recommend no action.\"\n\nThe note is signed with a name no one in the company recognizes. The mark is not on it. The bird is not on it. But the power draw is steady, and the quiet is still there, and the quiet is still deciding.",
		},
	]
