extends Node
func _ready():
	GameState.new_career(11)
	GameState.sign_players(BalanceBotScript.pick_roster())
	GameState.set_captain(GameState.roster[0].id, "vote")
	for i in 5:
		if GameState.play_week():
			var game := GameState.current_game()
			var us := {"name":"US","short":"US","lineup":Players.best_lineup(GameState.roster),"bench":[],"tactic":"balanced"}
			var sim := MatchSim.new(us, MatchSim.build_opponent(game.opponent, GameState.rng), GameState.rng, GameState.captain_id)
			sim.coin_toss(true); sim.play_to_end(); GameState.record_match(sim); GameState.postgame_talk("praise", GameState.roster[1].id)
		GameState.finish_week()
	GameState.save_game()
	var before := JSON.stringify(GameState.to_dict())
	var r1 := GameState.rng.randi()
	GameState.budget = 1; GameState.roster = []
	print("load ok: ", GameState.load_game())
	var after := JSON.stringify(GameState.to_dict())
	print("same data after reload: ", before == after)
	var a := before.split(","); var b := after.split(",")
	var shown := 0
	for i in min(a.size(), b.size()):
		if a[i] != b[i] and shown < 6:
			print("  before: ", a[i], "   after: ", b[i]); shown += 1
	print("same next random number: ", GameState.rng.randi() == r1)
	print("week ", GameState.week, " budget ", GameState.budget, " mood type ", typeof(GameState.roster[0].mood) == TYPE_INT)
	GameState.delete_save()
	get_tree().quit()
