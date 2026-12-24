class_name GameData
## Characters, zones, level segments, levels, bosses and story cards.

const TILE := 40
const ROWS := 14

const CHARACTERS := {
	"keeley": {
		"id": "keeley", "name": "KEELEY",
		"tagline": "Agile leaper. Higher jumps, lighter on her feet.",
		"run_speed": 270.0, "jump_power": 1020.0, "max_hp": 3,
		"bark_range": 100.0, "bark_cooldown": 0.73,
		"size": Vector2(34, 40), "height": 60.0,
		"stats": {"SPEED": 3, "JUMP": 5, "BARK": 3, "TOUGH": 3},
	},
	"sniper": {
		"id": "sniper", "name": "SNIPER",
		"tagline": "Built tough. Faster runner with a stronger bark.",
		"run_speed": 324.0, "jump_power": 924.0, "max_hp": 4,
		"bark_range": 135.0, "bark_cooldown": 0.53,
		"size": Vector2(38, 44), "height": 71.0,
		"stats": {"SPEED": 5, "JUMP": 3, "BARK": 5, "TOUGH": 4},
	},
}

## Music comes from the song videos.
const ZONES := [
	{"name": "SNOWY PENNSYLVANIA", "subtitle": "Santa called. Get to the sleigh!",
	 "theme": "snowday", "music": "santa-calls", "color": Color("9fd3ff"),
	 "ground": ["robot", "snowball"], "air": ["plane"]},
	{"name": "THE TOY FACTORY", "subtitle": "A million robots. Zero trains. A hundred little JEANS.",
	 "theme": "factory", "music": "chorus", "color": Color("ff6b6b"),
	 "ground": ["train", "jeans", "robot", "ham"], "air": ["plane"]},
	{"name": "THE TEDDY BEAR TAX OFFICE", "subtitle": "The bears stopped being cuddly. They are filing TAXES.",
	 "theme": "workshop", "music": "teddy-taxes", "color": Color("e7b36a"),
	 "ground": ["teddy", "robot", "horse"], "air": ["plane"]},
	{"name": "THE ELF VILLAGE", "subtitle": "The elves want double pay. Find them and bring them home.",
	 "theme": "village", "music": "elves-double-pay", "color": Color("7cf5c4"),
	 "ground": ["snowball", "robot", "horse"], "air": ["plane"]},
	{"name": "THE DOWNLOAD CORE", "subtitle": "Something huge is trying to download Christmas.",
	 "theme": "core", "music": "final-chorus", "color": Color("7ad7ff"),
	 "ground": ["robot", "train", "teddy", "ham", "jeans"], "air": ["drone"]},
]

## Each segment lists its bottom rows; rows are padded at the top to ROWS.
## Tiles:   = ground top   # solid   ~ ice   p one-way shelf   > < conveyor
##          ^ spikes       P moving platform (2 tiles wide)
## Items:   o present  E lost elf  ? bonus slot  K checkpoint  H goal (Santa)
##          1 player spawn  X boss spawn
## Enemies: e ground slot  a air slot  c ham cannon  i icicle
const SEGMENTS := {
	"start": [
		"........",
		"........",
		"........",
		".1......",
		"========",
		"########",
		"########"],
	"flat": [
		"............",
		"....ooo.....",
		"............",
		"............",
		".......e....",
		"============",
		"############",
		"############"],
	"gap": [
		"...........",
		"...........",
		"....ooo....",
		"...........",
		"...........",
		"...........",
		"====...====",
		"####...####",
		"####...####"],
	"hill": [
		"............",
		".....o.o....",
		"............",
		"......e.....",
		"...======...",
		"...######...",
		"===######===",
		"############",
		"############"],
	"stairs": [
		"..........ooo.",
		"..........ppp.",
		"..............",
		"......ppp.....",
		"...........a..",
		"..ppp.........",
		"..............",
		"==============",
		"##############",
		"##############"],
	"spikes": [
		".............",
		"....o.o.o....",
		"...ppppppp...",
		".............",
		"...^^^^^^^...",
		"=============",
		"#############",
		"#############"],
	"pit": [
		"..............",
		"......a.......",
		"..............",
		"....o....o....",
		"..............",
		"...===..===...",
		"==..........==",
		"##..........##",
		"##..........##"],
	"ice": [
		"..............",
		"......ooo.....",
		"..............",
		"..........e...",
		"~~~~~~~~~~~~~~",
		"##############",
		"##############"],
	"conveyor": [
		"..............",
		"...o.o.o.o....",
		"..............",
		".......e......",
		"==>>>>>>>>>>==",
		"##############",
		"##############"],
	"conveyor_back": [
		"................",
		"....ooo..o......",
		".........pp.....",
		"..............e.",
		"==<<<<<<<<<<<===",
		"################",
		"################"],
	"shelf": [
		"...........E....",
		"..........ppppp.",
		"................",
		".....o.o........",
		"....ppppp.......",
		"................",
		".........e......",
		"================",
		"################",
		"################"],
	"cannon": [
		"..............",
		".....ooo......",
		"..............",
		"..........c...",
		".........===..",
		"==============",
		"##############",
		"##############"],
	"icicles": [
		"..~~~~~~~~~~..",
		"...i..i...i...",
		"..............",
		"....o..o..o...",
		"..............",
		"..............",
		"==============",
		"##############",
		"##############"],
	"moving": [
		"................",
		".......ooo......",
		"................",
		"................",
		"......P.........",
		"===.........====",
		"###.........####",
		"###.........####"],
	"checkpoint": [
		"........",
		"...K....",
		"========",
		"########",
		"########"],
	"elfnook": [
		"............",
		"........E...",
		".......===..",
		"...e........",
		"============",
		"############",
		"############"],
	"tower": [
		"......ooo.....",
		"......ppp.....",
		"..............",
		"...ppp...ppp..",
		"..............",
		"..............",
		".ppp.......ppp",
		"..............",
		".....e........",
		"==============",
		"##############",
		"##############"],
	"bonus": [
		"...?....",
		"..ppp...",
		"........",
		"........",
		"========",
		"########",
		"########"],
	"airway": [
		"..............",
		"...a......a...",
		"..............",
		".....o..o.....",
		"..............",
		".......e......",
		"==============",
		"##############",
		"##############"],
	"elfpit": [
		"..............",
		".......E......",
		"......==......",
		"..............",
		"...==....==...",
		"==..........==",
		"##..........##",
		"##..........##"],
	"end": [
		"..........",
		"..........",
		".....H....",
		"==========",
		"##########",
		"##########"],
	# Boss arenas are exactly one screen wide (24 tiles).
	"arena": [
		"........................",
		"..pppp............pppp..",
		"........................",
		"........................",
		".....pppp......pppp.....",
		"........................",
		".1.................X....",
		"========================",
		"########################",
		"########################"],
	"arena_machine": [
		"........................",
		"..pppp..................",
		"........................",
		"........................",
		"......pppp...pppp.......",
		"........................",
		".1.................X....",
		"========================",
		"########################",
		"########################"],
}

## Bonus slot items: G golden bell (invincible)  J candy cane (double jump)
## F star (speed)  h ornament (heal)
const LEVELS := [
	{"zone": 0, "name": "JOEDAD'S BACKYARD", "segs": ["start", "flat", "gap", "hill", "bonus", "stairs", "elfnook", "checkpoint", "spikes", "flat", "end"], "bonus": ["F"]},
	{"zone": 0, "name": "THE FROZEN CREEK", "segs": ["start", "ice", "pit", "icicles", "checkpoint", "shelf", "moving", "bonus", "flat", "end"], "bonus": ["h"]},
	{"zone": 0, "name": "RUN TO THE SLEIGH!", "segs": ["start", "hill", "tower", "gap", "checkpoint", "airway", "elfpit", "stairs", "bonus", "end"], "bonus": ["J"], "goal": "sleigh"},
	{"zone": 0, "name": "THE SNOW PLOW 3000", "boss": "plow", "segs": ["arena"]},
	{"zone": 1, "name": "THE ASSEMBLY LINE", "segs": ["start", "conveyor", "flat", "gap", "bonus", "elfnook", "checkpoint", "conveyor_back", "stairs", "end"], "bonus": ["F"]},
	{"zone": 1, "name": "THE JEANS DEPARTMENT", "segs": ["start", "flat", "cannon", "conveyor", "checkpoint", "shelf", "pit", "spikes", "bonus", "end"], "bonus": ["G"]},
	{"zone": 1, "name": "MORE HAM?", "segs": ["start", "cannon", "moving", "conveyor_back", "checkpoint", "elfpit", "cannon", "tower", "bonus", "flat", "end"], "bonus": ["h"]},
	{"zone": 1, "name": "THE JAMMED TOY MACHINE", "boss": "machine", "segs": ["arena_machine"]},
	{"zone": 2, "name": "FORM 1040-ELF", "segs": ["start", "flat", "stairs", "elfnook", "checkpoint", "spikes", "bonus", "airway", "end"], "bonus": ["J"]},
	{"zone": 2, "name": "THE FILING CABINETS", "segs": ["start", "tower", "gap", "shelf", "checkpoint", "hill", "pit", "bonus", "flat", "end"], "bonus": ["F"]},
	{"zone": 2, "name": "THE AUDIT HALLWAY", "segs": ["start", "airway", "conveyor", "elfpit", "checkpoint", "spikes", "tower", "bonus", "hill", "end"], "bonus": ["h"]},
	{"zone": 2, "name": "THE TEDDY BEAR AUDITOR", "boss": "auditor", "segs": ["arena"]},
	{"zone": 3, "name": "COCOA COTTAGE LANE", "segs": ["start", "flat", "elfnook", "ice", "checkpoint", "icicles", "shelf", "bonus", "gap", "end"], "bonus": ["F"]},
	{"zone": 3, "name": "THE PICKET LINE", "segs": ["start", "elfpit", "hill", "icicles", "checkpoint", "moving", "elfnook", "bonus", "ice", "end"], "bonus": ["G"]},
	{"zone": 3, "name": "NORTHERN LIGHTS RIDGE", "segs": ["start", "tower", "ice", "pit", "checkpoint", "shelf", "icicles", "elfpit", "bonus", "stairs", "end"], "bonus": ["J"]},
	{"zone": 3, "name": "THE GIANT NUTCRACKER", "boss": "nutcracker", "segs": ["arena"]},
	{"zone": 4, "name": "THE SERVER ROOM", "segs": ["start", "airway", "conveyor", "cannon", "checkpoint", "elfnook", "spikes", "bonus", "pit", "end"], "bonus": ["F"]},
	{"zone": 4, "name": "99% DOWNLOADED", "segs": ["start", "moving", "tower", "conveyor_back", "checkpoint", "cannon", "elfpit", "icicles", "bonus", "airway", "end"], "bonus": ["G"]},
	{"zone": 4, "name": "THE CORE", "segs": ["start", "spikes", "shelf", "cannon", "checkpoint", "pit", "stairs", "elfnook", "bonus", "gap", "flat", "end"], "bonus": ["h"]},
	{"zone": 4, "name": "THE MEGA DOWNLOADER", "boss": "downloader", "segs": ["arena"]},
]

const BOSSES := {
	"plow": {"name": "THE SNOW PLOW 3000", "hp": 5, "size": Vector2(150, 92)},
	"machine": {"name": "THE JAMMED TOY MACHINE", "hp": 6, "size": Vector2(170, 210)},
	"auditor": {"name": "THE TEDDY BEAR AUDITOR", "hp": 7, "size": Vector2(120, 130)},
	"nutcracker": {"name": "THE GIANT NUTCRACKER", "hp": 7, "size": Vector2(96, 176)},
	"downloader": {"name": "THE MEGA DOWNLOADER", "hp": 10, "size": Vector2(190, 120)},
}

## Story cards. Captions come from the coloring book.
const STORY := {
	"intro": [
		{"art": "factory", "text": "\"My new robots will make every toy!\" Santa said.\nThe elves packed up their tools and went home."},
		{"art": "jeans", "text": "Santa asked for a hundred little trains.\n\"A hundred little JEANS?\" beeped the robots."},
		{"art": "phonecall", "text": "RING! \"Keeley? Sniper? It's Santa!\nI need two good noses to help me find my elves.\""},
	],
	"zone1": [
		{"art": "sleigh", "text": "Santa picked them up in his sleigh. \"Ears down,\" he warned.\n\"We're going to go very, very fast.\""},
		{"art": "ham", "text": "\"The toy machine is jammed!\" Santa shouted.\n\"More HAM?\" beeped a robot."},
	],
	"zone2": [
		{"art": "band", "text": "\"Make some dolls that rock!\" Santa tried.\nOut came a band in striped toe socks."},
		{"art": "teddy", "text": "Down the hall, the teddy bears had stopped being cuddly.\nThey were filing TAXES."},
	],
	"zone3": [
		{"art": "wrap", "text": "\"Just wrap the presents,\" Santa sighed.\n\"Excuse me,\" said a reindeer. \"I'm on the team.\""},
		{"art": "findelves", "text": "\"Sniper! We've got elves to find!\" called Keeley.\nTwo noses sniffed. Four ears twitched."},
	],
	"zone4": [
		{"art": "cocoa", "text": "\"Santa's sorry,\" Keeley told the elves. \"Please come back.\"\nA little elf held out a hand. \"You're hired!\""},
		{"art": "core", "text": "Deep in the workshop, the biggest robot of all\nwas trying to DOWNLOAD Christmas."},
	],
	"ending": [
		{"art": "medals", "text": "\"For the two best noses at the North Pole,\" said Santa.\n\"And the fastest paws,\" added Keeley."},
		{"art": "sunset", "text": "With a jingle and a whoosh, Santa took flight.\nTwo tails brushed matching rainbows in the snow."},
		{"art": "run", "text": "\"You can't download Christmas,\" Keeley said.\n\"But you can share it.\" Sniper grinned. \"Even the ham.\""},
	],
}

const ELF_LINES := ["You're hired!", "Double pay? Deal!", "Back to work!", "Merry Christmas!", "Good dog!", "I missed the cocoa!"]
const HAM_LINES := ["MORE HAM?", "HAM!", "Ham-ho-ho!"]

const THEME_ART := {
	"snowday": "sunset", "factory": "factory", "workshop": "band", "village": "findelves", "core": "core",
}
