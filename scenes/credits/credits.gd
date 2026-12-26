extends Control
## CREDITS: who made the game and every outside asset it uses (FBLA requires documenting these).

const LINES := [
	["GAME DESIGN & PROGRAMMING", "[Team member names here]"],
	["ENGINE", "Godot Engine 4.7 (MIT License), godotengine.org"],
	["FONTS", "Press Start 2P by CodeMan38 (SIL Open Font License 1.1)\nVT323 by Peter Hull (SIL Open Font License 1.1)\nLicense files: res://fonts/"],
	["ART", "Placeholder shapes drawn in code. [List the team's art here.]"],
	["TOOLS", "Claude (Anthropic) helped write code. [Confirm your chapter's rules on AI use and describe how you used it.]"],
	["SPECIAL THANKS", "[Adviser, testers, school]"],
]


func _ready() -> void:
	Router.current = "credits"
	var column := Style.screen(self, 50)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	var t := Style.title("CREDITS", 36)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(t)
	for entry in LINES:
		var h := Style.title(entry[0], 14, Style.BLUE)
		h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(h)
		var body := Style.label(entry[1], 26)
		body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(body)
	var back := Style.button("< TITLE SCREEN", Router.go.bind("title"), Vector2(260, 52))
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(back)
	Style.focus(back)
