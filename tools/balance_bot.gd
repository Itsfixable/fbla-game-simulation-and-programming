extends Node
class_name BalanceBotScript
## BALANCE BOT: plays whole careers with no screens, using the same sim code as the game,
## then prints how often each ending happens. Run it after changing numbers in sim/tuning.gd:
##   Godot --headless res://tools/balance_bot.tscn
## (or open tools/balance_bot.tscn in the editor and press F6)

const CAREERS := 200


func _ready() -> void:
	var endings := {}
	var seasons_to_title := []
	var total_wins := 0
	var total_games := 0
	for i in CAREERS:
		var result := play_career(1000 + i)
		endings[result.ending] = endings.get(result.ending, 0) + 1
		total_wins += result.wins
		total_games += result.games
		if result.ending == "champions":
			seasons_to_title.append(result.season)
	print("=== BALANCE BOT: %d careers ===" % CAREERS)
	for e in endings:
		print("  %-10s %5.1f%%" % [e, 100.0 * endings[e] / CAREERS])
	print("  match win rate: %.1f%%" % (100.0 * total_wins / max(total_games, 1)))
	if seasons_to_title.size() > 0:
		var avg := 0.0
		for s in seasons_to_title:
			avg += s
		print("  average season of the title: %.1f" % (avg / seasons_to_title.size()))
	GameState.delete_save()
	get_tree().quit()


## Plays one career with a simple strategy: sign the best tryout stats, balanced training,
## rest before matches, rehab injured players, cheer after games.
static func play_career(seed_value: int) -> Dictionary:
	GameState.new_career(seed_value)
	GameState.career_active = false          # don't write save files while testing
	var wins := 0
	var games := 0
	while GameState.phase != "ending":
		match GameState.phase:
			"tryouts":
				GameState.sign_players(pick_roster())
			"captain":
				var best: Dictionary = GameState.roster[0]
				for p in GameState.roster:
					if p.leadership > best.leadership:
						best = p
				GameState.set_captain(best.id, "merit")
			"season":
				GameState.training_week = ["drills", "weights", "rest", "drills", "cardio", "rest", "rest"]
				for p in GameState.roster:
					if p.injury_weeks > 0 and GameState.budget > 2000:
						GameState.rehab(p.id)
				if GameState.play_week():
					var game := GameState.current_game()
					var lineup := Players.best_lineup(GameState.roster)
					var us := {"name": "US", "short": "US", "lineup": lineup, "bench": [], "tactic": "balanced"}
					var sim := MatchSim.new(us, MatchSim.build_opponent(game.opponent, GameState.rng), GameState.rng, GameState.captain_id)
					sim.coin_toss(true)
					sim.play_to_end()
					GameState.record_match(sim)
					if game.type != "practice":
						games += 1
						wins += 1 if sim.winner == 0 else 0
					GameState.postgame_talk("cheer", "")
				GameState.finish_week()
			"season_end":
				GameState.after_season_end()
	return {"ending": GameState.ending, "season": GameState.season, "wins": wins, "games": games}


## Fills position minimums with the best tryout stats, then adds the best remaining up to 8.
static func pick_roster() -> Array:
	var team := GameState.roster.duplicate()
	var pool := GameState.prospects.filter(func(p): return not p.get("signed", false))
	pool.sort_custom(func(a, b): return Players.overall(a.tryout) > Players.overall(b.tryout))
	var ids := []
	var counts := Players.position_counts(team)
	for p in pool:
		if counts.get(p.position, 0) < Tuning.POSITION_MIN[p.position]:
			ids.append(p.id)
			counts[p.position] += 1
	for p in pool:
		if team.size() + ids.size() >= 8:
			break
		if not ids.has(p.id):
			ids.append(p.id)
	return ids
