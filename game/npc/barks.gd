class_name Barks
extends RefCounted
## What people say. Lines are keyed by situation; quarter and dye variants are
## added to the general ones. {dye} and {Dye} stand for the colour being talked about;
## write "a {dye}" and it becomes "an" where the colour needs it.

const LINES := {
	&"chat": [
		"And that was only the first sock.", "Mind the puddle. It's younger than it looks.",
		"She folds towels in thirds. Thirds!", "I'm not late. The bell is early.",
		"Best shirt I own, and my brother owns it.", "It'll be dry by noon. Whose noon, I couldn't say.",
		"Lovely drying weather, if you like that sort of thing.", "Nobody ever steals the odd socks.",
	],
	&"glance": ["Hm?", "Oh. Morning.", "Do I know that coat?", "New face."],
	&"stare": [
		"That's never a local coat.", "{Dye}? Round here?", "Are you lost, dear?", "Someone's a long way from their washing line.",
		"Bold choice, {dye}.", "I'm not staring. I'm looking slowly.",
	],
	&"stare_undyed": ["Not a drop of dye on them!", "Coat like an unwritten letter.", "Did your colour fall off?", "Who goes out plain?"],
	&"whisper": [
		"Psst. {Dye} coat. Don't look. Well, look a bit.", "{Dye}. Pass it on.", "Did you see? {Dye}, as bold as Monday.",
		"I heard {dye}. You didn't hear it from me.", "{Dye} coat, they say. In a hurry, too.",
	],
	&"heard": ["{Dye}? You don't say.", "No! {Dye}?", "{Dye} coat. Right. I'm looking.", "I'll tell my cousin."],
	&"point": ["There! The {dye} one!", "{Dye} coat! That way!", "Over there, by the everything!", "That's the coat!"],
	&"aside": ["Mind out!", "Whoops, after you.", "Legs like a kite string!", "Slow down, the street isn't going anywhere!", "My toes were there first!"],
	&"climber": [
		"There's a door, you know.", "Is that person... up?", "My gutter! My poor gutter!", "Get down before I get ideas.",
		"Cats do that. Cats get stuck.", "If you're up there, straighten the weathervane.",
	],
	&"change": ["The coat changed! I saw it change!", "It was one colour and now it's {dye}!", "Did you see that? {Dye}! Just like that!", "Turncoat!"],
	&"messenger": ["Let the message through!", "Orange coat, clear the way!", "Running late? They always are.", "I hope it's good news."],
	&"judge": ["Your honour.", "Purple. Stand up straight.", "Quick, look innocent.", "Lovely day for a verdict, your honour."],
	&"answer": ["Not down here, officer.", "{Dye}? I only do whites.", "Went that way. Or the other one.", "I see coats all day, dear.", "Try behind you. It's always behind you."],
	&"join": ["Budge up, room for one more.", "Oh, hello! We were just on about soup.", "You've missed the good part.", "Stand in, you're letting the draught through."],
	&"bow": ["Such manners.", "And to you.", "Well brought up, that one."],
	&"sweep": ["Swept it twice. It knows what it did.", "Dust to dust, and then back again by lunch.", "This broom has outlived three doorsteps."],
	&"stall": ["Two for one, if you take both!", "Fresh today! And yesterday!", "Squeeze it and you've married it."],
	&"splash": ["Not on my clean step!", "That's rain with a grudge.", "Somebody's had their bath early."],
	&"wake": ["I wasn't asleep. I was guarding the bench."],
	## wardens
	&"w_notice": ["Hold on. You there.", "Hm. {Dye}.", "Now what's this?", "That coat. That's not right."],
	&"w_shout": ["{Dye} coat! Stop there!", "Stop that coat! The {dye} one!", "Halt! {Dye} coat!", "You! {Dye}! Stay put!"],
	&"w_ask": ["{Dye} coat. Seen one?", "Looking for a {dye} coat. Anyone?", "{Dye}, about so high, quick on its feet?", "Pardon me. {Dye} coat?"],
	&"w_chase": ["It's getting away!", "Round the other side!", "Why do they always run?", "Cut through by the pump!", "Not the stairs. Please not the stairs."],
	&"w_drips": ["Drips. Fresh ones.", "Follow the {dye} spots.", "It's leaking. Lovely."],
	&"w_lost": ["Where did it go?", "It was {dye}. It was right here.", "Coats don't just vanish.", "Check the barrels. Always check the barrels."],
	&"w_giveup": ["Gone. Write down 'gone'.", "Back to the round, then.", "Never liked {dye} anyway.", "I'll say it was a large pigeon."],
	&"w_climb": ["Oh, I hate this part.", "Who puts tiles on a slope?", "Don't look down. I looked down.", "Nice and slow. Nice and slow."],
	&"w_stumble": ["Whoa!", "That tile moved!", "I'm fine! Nobody saw!", "My mother said join the bakery."],
	&"w_buried": ["Who turned the day off?", "I've been folded!", "Mmf! Helmet! Mmf!", "It smells of lavender in here!"],
	&"w_unburied": ["Nobody saw that.", "My helmet! Come back!", "I've been beaten by a bedsheet."],
	&"w_washed": ["Never mind the colour! That's the one!", "Buckets! Fetch the buckets!", "Rinse that coat!", "Any colour! Just get it wet!"],
	&"w_throw": ["Bath time!", "Heave!", "Mind your backs!", "Rinse!"],
	&"w_slipped": ["Got y... it's like soap!", "Come back with that sleeve!", "Why is it wet? Why is it always wet?"],
	&"w_caught": ["Got you. Let's see what's under all that {dye}.", "End of the line. Washing line.", "There we are. Nice and gentle."],
	&"w_patrol": ["All's well. All's damp.", "Move along. Or stay. It's a nice spot.", "Morning. Helmet's new.", "Nothing to report but the weather."],
	&"w_passby": ["Morning. You haven't seen a {dye} coat?", "Mind yourself, there's a {dye} coat about.", "Good day. Lovely colour. Not {dye}."],
	&"w_curious": ["Somebody said {dye}.", "{Dye}, was it? I'll have a look."],
}

## Extra lines by quarter: Quarter.YELLOW, RED, BLUE, GREEN.
const LOCAL := [
	{
		&"chat": [
			"Lemons are up. Everything's up but me.", "He sold me a melon and an opinion.", "Three coppers for a pear! Does it sing?",
			"If you can't smell the fish, you're the fish.", "The spice man sneezed. Everyone within ten feet is now paprika.",
			"I came for onions. I have a goat.",
		],
		&"stare": ["{Dye}, in the market? You'll frighten the lemons.", "Buy something yellow, love. Blend in."],
		&"stall": ["Peaches! Barely bruised, very proud!", "Yellow plums, yellow pears, yellow anything!", "Saffron! Smell it, don't breathe it!", "Hats! For heads!"],
		&"aside": ["Mind the melons!", "Not the eggs! Anything but the eggs!", "Pay for that breeze!"],
		&"climber": ["That awning's not a staircase!", "Fall on the cabbages, they're cheaper!"],
		&"whisper": ["{Dye} coat. Didn't even haggle.", "Free gossip with every onion: {dye} coat."],
		&"answer": ["Buy a plum and I'll remember.", "{Dye}? I've got it in stripes."],
	},
	{
		&"chat": [
			"The court will rise. The court has bad knees.", "Seven clerks and one pen. Guess who's got it.",
			"I was sentenced to a fortnight of speeches.", "The Dome echoes. Whisper there and you've told everybody.",
			"Stamp it, fold it, lose it. That's procedure.", "My barrister charges by the sigh.",
		],
		&"stare": ["{Dye}, in the courts? Is that legal?", "I shall be writing this down.", "Objection."],
		&"aside": ["No running in the corridors! Or the streets!", "Order! Order!", "My papers! Alphabetical, they were!"],
		&"climber": ["That tower is evidence!", "Come down in an orderly fashion!"],
		&"whisper": ["Off the record: {dye} coat.", "Let it be noted. {Dye}."],
		&"answer": ["I decline to answer. No, wait. {Dye}? No.", "Have you filled in the form for that?"],
		&"sweep": ["Swept under the rug. It's called filing."],
	},
	{
		&"chat": [
			"Tide's in. Tide's out. Make your mind up.", "That gull has my lunch and my respect.", "Rope's just string that believes in itself.",
			"Wind's from the west. So are my in-laws.", "She named the boat after me. It leaks.",
			"Never trust a calm sea or a clean apron.",
		],
		&"stare": ["{Dye}! They'll see you from the lighthouse.", "You're no deckhand. Deckhands slouch."],
		&"aside": ["Man coming through! Or weather!", "Steady as she goes!", "Watch the nets!"],
		&"climber": ["Up the mast without a boat?", "If you see my hat up there, wave it!"],
		&"whisper": ["{Dye} sail on the horizon, if you follow me.", "Word on the quay: {dye} coat."],
		&"answer": ["Seen nothing but gulls.", "{Dye}? That'll be the sunset."],
		&"stall": ["Mackerel! So fresh it's rude!", "Mussels, by the bucket or the regret!"],
	},
	{
		&"chat": [
			"Your roses are leaning. I only mention it.", "I don't pry. I overhear with purpose.", "Number nine has new curtains. New. Curtains.",
			"The peas told me nothing, so I asked the beans.", "I was pruning. By the window. For an hour.",
			"That hedge has been cut by someone in a mood.",
		],
		&"glance": ["Ooh, who's this?", "One moment, I'm watching. Watering.", "Is that a visitor?"],
		&"stare": ["{Dye}! Fetch my good spectacles.", "I know every coat on this lane and that isn't one.", "They went past twice. Twice!"],
		&"aside": ["Off the lawn!", "Those are seedlings!", "Trample the weeds if you must!"],
		&"climber": ["That trellis is for beans!", "My wisteria! Forty years!", "I can see you from the kitchen, you know!"],
		&"whisper": ["Over the hedge, quick: {dye} coat.", "Don't tell anyone. {Dye}. Tell everyone.", "I've told next door, she's telling next door."],
		&"answer": ["{Dye}? At ten past, by the glasshouse, limping, no, skipping.", "I made notes. Would you like the notes?"],
		&"sweep": ["If I sweep slowly I can hear the whole street."],
	},
]

## Extra lines by dye, for the situations where the colour is the joke.
const BY_DYE := {
	&"stare": {
		Dye.RED: ["Red as a boiled judge."], Dye.YELLOW: ["Yellow! Like a lemon with somewhere to be."],
		Dye.BLUE: ["That's harbour blue. Harbour's that way."], Dye.GREEN: ["Green? Did a hedge get out?"],
	},
	&"w_ask": {
		Dye.NONE: ["Plain coat. No colour at all. Seen one?"], Dye.RED: ["Red coat. Not a judge. Seen one?"],
		Dye.BLUE: ["Blue coat. Smells of rope. Seen one?"], Dye.GREEN: ["Green coat. Check the bushes. Actually, are you a bush?"],
	},
	&"w_lost": {
		Dye.GREEN: ["It was green! In the gardens! Have a heart!"], Dye.YELLOW: ["Everyone's yellow here. Everyone!"],
		Dye.RED: ["Red coat, red walls. Wonderful."], Dye.BLUE: ["Blue. Like the sky. And the sea. And that door."],
	},
	&"whisper": {
		Dye.NONE: ["Plain coat. Not even a hem of colour."],
	},
}

static var _article: RegEx
static var _recent: Array[String] = []


static func pick(situation: StringName, quarter := -1, dye := -1, rng: RandomNumberGenerator = null) -> String:
	var options := all(situation, quarter, dye)
	if options.is_empty():
		return ""
	var fresh := options.filter(func(l: String) -> bool: return not _recent.has(l))
	if fresh.is_empty():
		## all said lately: take the one said longest ago
		options.sort_custom(func(a: String, b: String) -> bool: return _recent.rfind(a) < _recent.rfind(b))
		fresh = [options[0]]
	options = fresh
	var i := rng.randi_range(0, options.size() - 1) if rng else randi_range(0, options.size() - 1)
	var line: String = options[i]
	_recent.append(line)
	if _recent.size() > 24:
		_recent.pop_front()
	return fill(line, dye)


static func all(situation: StringName, quarter := -1, dye := -1) -> Array:
	var out: Array = LINES.get(situation, []).duplicate()
	if quarter >= 0 and quarter < LOCAL.size():
		## local lines come twice so that each quarter sounds like itself
		var local: Array = LOCAL[quarter].get(situation, [])
		out.append_array(local)
		out.append_array(local)
	if BY_DYE.has(situation):
		out.append_array(BY_DYE[situation].get(dye, []))
	return out


static func fill(line: String, dye: int) -> String:
	if not line.contains("{"):
		return line
	var n := "plain" if dye == Dye.NONE else (Dye.label(dye) if dye > 0 else "strange")
	if n.left(1) in "aeiou":
		if _article == null:
			_article = RegEx.create_from_string("\\b([Aa]) (?=\\{[Dd]ye\\})")
		line = _article.sub(line, "$1n ", true)
	return line.replace("{dye}", n).replace("{Dye}", n.capitalize())
