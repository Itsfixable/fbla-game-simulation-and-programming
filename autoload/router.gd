extends CanvasLayer
## Router: every screen change goes through here, with a short fade.
## Buttons call Router.go("home") instead of typing file paths everywhere,
## so renaming a scene file only means changing one line below.

const SCENES := {
	"title": "res://main_screen.tscn",
	"tryouts": "res://selectionscreen.tscn",
	"captain": "res://scenes/captain/captain.tscn",
	"home": "res://homescreen/homescreen.tscn",
	"roster": "res://homescreen/rosterscreen/rosterscreen.tscn",
	"training": "res://homescreen/rosterscreen/trainscreen/trainscreen.tscn",
	"calendar": "res://scenes/calendar/calendar.tscn",
	"match": "res://scenes/match/match.tscn",
	"postgame": "res://scenes/postgame/postgame.tscn",
	"season_end": "res://scenes/season_end/season_end.tscn",
	"ending": "res://scenes/ending/ending.tscn",
	"credits": "res://scenes/credits/credits.tscn",
	"handbook": "res://scenes/handbook/handbook.tscn",
}

var current := "title"
var previous := "title"
var _fade: ColorRect
var _busy := false


func _ready() -> void:
	layer = 128                                   # always on top of everything
	process_mode = Node.PROCESS_MODE_ALWAYS
	_fade = ColorRect.new()
	_fade.color = Color(0.02, 0.03, 0.08)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.modulate.a = 0.0
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)


func go(scene: String) -> void:
	if _busy or not SCENES.has(scene):
		push_warning("Router: unknown scene or already switching: " + scene)
		return
	_busy = true
	previous = current
	current = scene
	GameState.save_game()                         # autosave at every screen change
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP
	await create_tween().tween_property(_fade, "modulate:a", 1.0, 0.15).finished
	get_tree().paused = false
	Sfx.menu_music(scene != "match")              # the match has its own sounds (crowd, whistle)
	get_tree().change_scene_to_file(SCENES[scene])
	await get_tree().process_frame                # the swap happens at the end of the frame
	await create_tween().tween_property(_fade, "modulate:a", 0.0, 0.15).finished
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_busy = false


## Sends the player to wherever the career currently is (used by Continue).
func go_to_phase() -> void:
	match GameState.phase:
		"tryouts": go("tryouts")
		"captain": go("captain")
		"season_end": go("season_end")
		"ending": go("ending")
		_:
			if not GameState.last_match.is_empty() and not GameState.last_match.get("talk_done", true):
				go("postgame")
			else:
				go("home")
