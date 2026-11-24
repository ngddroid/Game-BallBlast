## Names and descriptions for intro cards (new Gloob types and modes).
class_name Intros
extends RefCounted

const TEXT := {
	"shell": ["Shellback", "Wears a crystal shell. Crack the shell first, then pop the jelly!"],
	"triplet": ["Triplet", "Splits into THREE Gloobs instead of two."],
	"springo": ["Springo", "A spring antenna makes it bounce extra high."],
	"dart": ["Dart", "Fast and slippery: it zips sideways at high speed."],
	"mendy": ["Mendy", "Heals itself if you stop hitting it. Keep up the pressure!"],
	"fizz": ["Fizz", "Pops into falling goo drops. Shoot them or dodge!"],
	"wisp": ["Wisp", "Fades out for a moment. Bullets pass through, and so does Zippy."],
	"guardo": ["Guardo", "Shield plates orbit around it. Aim through the gaps."],
	"magno": ["Magno", "Its magnet hat bends nearby bolts toward itself."],
	"frosty": ["Frosty", "Leaves an icy patch on the ground that slows you down."],
	"crowny": ["Crowny", "A tiny king full of treasure: coins and a gem!"],
	"twinlink": ["Twinlink", "Two Gloobs joined by goo share the damage you deal."],
	"chromo": ["Chromo", "Shiny chrome reflects some of your bolts."],
	"tower": ["Jelly Tower", "A stack of Gloobs slides down. Pop the bottom ones first!"],
	"chute": ["Parachute Drop", "Gloobs float down on parachutes. Pop the canopy for bonus coins!"],
	"comet": ["Comet Shower", "Little comets streak down between waves. One hit each!"],
	"night": ["Night Shift", "Lights out! Your headlight shows the way."],
	"rift": ["Rift Storm", "Several rifts open at once. More Gloobs, faster!"],
	"lowgrav": ["Low Gravity", "Floaty moon bounces: Gloobs fly higher and slower."],
	"wind": ["Windy", "Gusts push your bolts and the Gloobs sideways."],
	"ice": ["Ice Floor", "Slippery! Your rover slides with momentum."],
	"wrap": ["Wrap Portals", "Gloobs leaving one side come back on the other."],
}

static func info(intro: Dictionary) -> Dictionary:
	var t: Array = TEXT.get(intro.get("id", ""), ["Surprise!", "Something new appears."])
	return {"name": t[0], "desc": t[1]}
