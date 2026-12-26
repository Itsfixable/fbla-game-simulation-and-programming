class_name Talks
extends RefCounted
## The coach's words: the weekly team speech and the post-game talk. No UI code here.
## Leadership idea: TRUST decides whether your words land.

## Team speech from the roster screen. `chance` is a % (see GameState.speech_chance).
static func team_speech(roster: Array, chance: int, rng: RandomNumberGenerator) -> Dictionary:
	var worked := rng.randi_range(1, 100) <= chance
	for p in roster:
		Players.change_mood(p, 1 if worked else -1)
	return {
		"worked": worked,
		"text": "The speech lands. Everyone +1 mood." if worked
			else "The speech falls flat. Everyone -1 mood.",
	}


## Post-game talk. kind is "criticize", "praise" or "cheer".
## Returns {summary, captain_line}.
static func postgame(kind: String, roster: Array, won: bool, praised_id: String,
		captain: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var up := 0
	var down := 0
	match kind:
		"criticize":
			# Players who trust you take it as a challenge; players who don't, take it personally.
			for p in roster:
				if p.trust >= Tuning.HIGH_TRUST:
					Players.change_mood(p, 1)
					up += 1
				elif p.trust < Tuning.LOW_TRUST:
					Players.change_mood(p, -1)
					Players.change_trust(p, Tuning.CRITICIZE_TRUST)
					down += 1
				if won:
					Players.change_trust(p, -3)      # yelling after a win feels unfair
		"praise":
			for p in roster:
				if p.id == praised_id:
					Players.change_mood(p, 1)
					Players.change_trust(p, Tuning.PRAISE_TRUST)
					up += 1
				elif p.trust < 50 and rng.randf() < 0.5:
					Players.change_mood(p, -1)      # "why does she get all the credit?"
					down += 1
		"cheer":
			for p in roster:
				if won or p.trust >= 50:
					Players.change_mood(p, 1)
					up += 1

	var summary := "%d player%s fired up" % [up, "" if up == 1 else "s"]
	if down > 0:
		summary += ", %d upset" % down
	return {"summary": summary + ".", "captain_line": _captain_line(kind, won, captain, rng)}


const LINES := {
	"criticize_won": ["We won, Coach. But okay, we hear you.", "Tough crowd. We'll clean it up."],
	"criticize_lost": ["You're right. That wasn't us out there.", "We deserved that. Next week is different."],
	"praise_won": ["She earned it. Let's keep stacking wins.", "Big night. Everybody feed off that."],
	"praise_lost": ["Good to hear something positive tonight.", "At least someone showed up. The rest of us will too."],
	"cheer_won": ["LET'S GO! One step closer to state!", "That's the energy. Keep it rolling!"],
	"cheer_lost": ["Heads up, everyone. We bounce back Monday.", "One loss doesn't define us. Back to work."],
}


static func _captain_line(kind: String, won: bool, captain: Dictionary,
		rng: RandomNumberGenerator) -> String:
	var options: Array = LINES["%s_%s" % [kind, "won" if won else "lost"]]
	var who := "CAPTAIN" if captain.is_empty() else "CAPTAIN %s" % Players.short_name(captain)
	return "%s: \"%s\"" % [who, options[rng.randi() % options.size()]]
