class_name Training
extends RefCounted
## Applies a week of training to the roster. No UI code here.
## The training screen only builds the 7-day plan; this file decides what the plan does.

## Which skills a DRILLS day improves for each position.
const DRILL_SKILLS := {
	"hitter": ["attacking", "blocking"],
	"setter": ["setting", "serving"],
	"libero": ["passing", "defense"],
	"defender": ["defense", "passing"],
}


## Runs the 7 days of `week` (e.g. ["drills", "rest", ...]) for every player.
## Returns a report the home screen shows: skill gains, injuries, mood changes.
static func apply_week(roster: Array, week: Array, rng: RandomNumberGenerator) -> Dictionary:
	var report := {"gains": {}, "injured": [], "mood": 0}
	for s in Tuning.SKILLS:
		report.gains[s] = 0.0

	var rest_days := week.count("rest")
	for p in roster:
		for activity in week:
			_train_one_day(p, activity, report, rng)

	# A week with enough rest lifts spirits; a week with none wears players down.
	if rest_days >= Tuning.REST_MOOD_DAYS:
		report.mood = 1
	elif rest_days == 0:
		report.mood = -1
	for p in roster:
		# Rest can lift a player to LOCKED IN, but FLOWSTATE has to be earned (talks, captain).
		if report.mood > 0 and p.mood >= 3:
			continue
		Players.change_mood(p, report.mood)

	# Average gain per player, so the report reads "Attacking +1.2"
	if roster.size() > 0:
		for s in report.gains:
			report.gains[s] /= roster.size()
	return report


static func _train_one_day(p: Dictionary, activity: String, report: Dictionary,
		rng: RandomNumberGenerator) -> void:
	var plan: Dictionary = Tuning.TRAINING[activity]

	if not Players.can_play(p):
		Players.change_energy(p, 10)          # injured players just recover
		return

	var hard_day: bool = plan.energy < 0
	# Training while exhausted is risky...
	if hard_day and p.energy < Tuning.RISK_LINE and rng.randf() < Tuning.TRAINING_INJURY_CHANCE:
		p.injury_weeks = rng.randi_range(1, 3)
		report.injured.append(p.name)
		return

	# ...and less effective: a tired player gains half as much.
	var effort: float = 0.5 + 0.5 * p.energy / 100.0
	Players.change_energy(p, plan.energy)

	var gains = plan.gains
	if gains is String and gains == "position":
		for s in DRILL_SKILLS.get(p.position, []):
			_gain(p, s, Tuning.DRILL_GAIN * effort, report)
	else:
		for s in gains:
			_gain(p, s, gains[s] * effort, report)


static func _gain(p: Dictionary, skill: String, amount: float, report: Dictionary) -> void:
	# Younger players improve faster; seniors are closer to their ceiling.
	var age_factor: float = 1.0 + (12 - p.get("grade", 10)) * 0.1
	var before: float = p[skill]
	Players.add_skill(p, skill, amount * age_factor)
	report.gains[skill] += p[skill] - before


## Team energy after each day of the plan, starting from `start` (for the screen's bars).
static func preview_energy(week: Array, start: int) -> Array:
	var line := []
	var e := start
	for activity in week:
		e = clampi(e + Tuning.TRAINING[activity].energy, 0, 100)
		line.append(e)
	return line
