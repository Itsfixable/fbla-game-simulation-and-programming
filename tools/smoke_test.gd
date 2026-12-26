extends Node
## SMOKE TEST: opens every screen in order with a real career, presses the main buttons,
## and saves a screenshot of each one to user://screens/. Run:
##   Godot res://tools/smoke_test.tscn

var shots := []


func _ready() -> void:
	# Screen changes free the current scene, so the test moves itself next to the autoloads.
	if get_tree().current_scene == self:
		var runner: Node = load("res://tools/smoke_test.gd").new()
		get_tree().root.add_child.call_deferred(runner)
		return
	await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute("user://screens")
	await _open("title")
	await _open("handbook")
	await _open("credits")
	GameState.new_career(7)
	await _open("tryouts")
	var scene := get_tree().current_scene
	scene.selected = GameState.prospects[1]
	scene.chosen = BalanceBotScript.pick_roster()
	scene.refresh()
	await _shot("tryouts_picked")
	GameState.sign_players(scene.chosen)
	await _open("captain")
	scene = get_tree().current_scene
	scene._do_vote()
	await _shot("captain_vote")
	GameState.set_captain(GameState.roster[0].id, "merit")
	await _open("home")
	await _open("roster")
	await _open("training")
	await _open("calendar")
	# play weeks until the first match
	while not GameState.play_week():
		GameState.finish_week()
	await _open("home")
	await _open("match")
	scene = get_tree().current_scene
	scene._toss(true)
	for i in 12:
		scene._on_tick()
	await _shot("match_playing")
	scene._open_timeout()
	await _shot("match_timeout")
	scene._show_tactics()
	await _shot("match_tactics")
	scene._do_tactic("aggressive")
	scene._skip()
	await _shot("match_final")
	await _open("postgame")
	scene = get_tree().current_scene
	scene._talk("praise", GameState.roster[0].id)
	await get_tree().create_timer(2.2).timeout
	await _shot("postgame_talk")
	# fast-forward to the end of the season
	GameState.career_active = false
	while GameState.phase == "season":
		if GameState.play_week():
			var game := GameState.current_game()
			var us := {"name": "US", "short": "US", "lineup": Players.best_lineup(GameState.roster), "bench": [], "tactic": "balanced"}
			var sim := MatchSim.new(us, MatchSim.build_opponent(game.opponent, GameState.rng), GameState.rng, GameState.captain_id)
			sim.coin_toss(true)
			sim.play_to_end()
			GameState.record_match(sim)
			GameState.postgame_talk("cheer", "")
		GameState.finish_week()
	# make sure the hat ceremony has someone to show
	if GameState.season_end.signings.is_empty():
		GameState.season_end.signings = [{"id": "x", "name": "Emma Johnson", "offers": ["HARBOR TECH", "SUMMIT U", "NORTHGATE"], "choice": "SUMMIT U"}]
	await _open("calendar")
	await _open("season_end")
	await get_tree().create_timer(1.6).timeout
	await _shot("season_end_hats")
	GameState.ending = "champions"
	await _open("ending")
	PauseMenu.open()
	await _shot("pause_menu")
	PauseMenu.close()
	print("SMOKE TEST DONE: ", shots.size(), " screenshots")
	get_tree().quit()


func _open(scene: String) -> void:
	Router.go(scene)
	await get_tree().create_timer(0.6).timeout
	await _shot(scene)


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := "user://screens/%02d_%s.png" % [shots.size(), name]
	img.save_png(path)
	shots.append(path)
