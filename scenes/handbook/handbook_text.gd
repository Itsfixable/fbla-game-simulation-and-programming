class_name HandbookText
extends RefCounted
## The Coach's Handbook: the rules of the game, inside the game.
## Every number comes from Tuning, so the Handbook can never disagree with the real rules.

static func pages() -> Array:
	return [
		["THE GOAL", """You are the new head coach. Win the [color=#ffd45c]STATE CHAMPIONSHIP[/color] within %d seasons, or you're fired.
Each season: tryouts, %d weeks of preseason training, a practice match, %d regular-season matches, then the state tournament if you win at least %d. Win %d state matches in a row to take the title.""" % [Tuning.SEASONS, Tuning.PRESEASON_WEEKS, Tuning.REGULAR_MATCHES, Tuning.STATE_QUALIFY_WINS, Tuning.STATE_ROUNDS.size()]],

		["TRYOUTS", """Sign %d to %d players. Each costs $%d per season (uniform, travel, gear).
You need at least: %s.
[color=#ffd45c]PAPER[/color] stats come from old records and hype, and can be off by up to %d. [color=#ffd45c]TRYOUT[/color] stats are what you saw yourself: off by at most %d. Their TRUE skills show up once they're on your team.""" % [Tuning.ROSTER_MIN, Tuning.ROSTER_MAX, Tuning.ROSTER_COST, _needs(), Tuning.PAPER_BIAS, Tuning.TRYOUT_NOISE]],

		["CAPTAIN", """Pick your captain by [color=#ffd45c]TEAM VOTE[/color] (the team gets behind her: everyone +5 trust) or by [color=#ffd45c]MERIT[/color] (you choose the player with the most leadership).
When the other team scores %d points in a row, your captain may rally the team (+1 mood). Her chance = her leadership x the team's trust.""" % Tuning.CAPTAIN_RUN],

		["TRAINING", """Plan 7 days each week. Every day changes energy:
WEIGHTS %+d energy: attacking, blocking, serving.
CARDIO %+d energy: defense, passing.
DRILLS %+d energy: the two key skills of each player's position.
REST %+d energy. %d+ rest days in a week = +1 mood. No rest at all = -1 mood.
Training while energy is under %d risks injury. Tired players gain less. Younger players improve faster.""" % [Tuning.TRAINING.weights.energy, Tuning.TRAINING.cardio.energy, Tuning.TRAINING.drills.energy, Tuning.TRAINING.rest.energy, Tuning.REST_MOOD_DAYS, Tuning.RISK_LINE]],

		["MOOD & HEALTH", """Mood: %s. In matches a player's skills are multiplied by %s for each mood.
Energy: %s. An exhausted player plays at %d%% and gets hurt more easily.
Injured players can't play. REHAB costs $%d and heals %d weeks. A RECOVERY session for a tired player costs $%d (+%d energy).""" % [", ".join(Tuning.MOOD_NAMES), ", ".join(Tuning.MOOD_MULT.map(func(m): return "x%.2f" % m)), ", ".join(Tuning.HEALTH_NAMES), roundi(Tuning.ENERGY_SKILL_FLOOR * 100), Tuning.REHAB_COST, Tuning.REHAB_WEEKS, Tuning.RECOVERY_COST, Tuning.RECOVERY_ENERGY]],

		["SPEECHES & TRUST", """TEAM SPEECH (once a week): starts at a %d%% chance. Works: everyone +1 mood. Fails: everyone -1 mood. Each speech lowers the chance by %d; each win raises it by %d (between %d%% and %d%%).
After each match, talk to the team:
CRITICIZE: players with trust %d+ get fired up; players under %d get upset and lose trust.
PRAISE one player: +1 mood, +%d trust for her; low-trust teammates may get jealous.
CHEER: after a win everyone +1 mood; after a loss only players who trust you.""" % [Tuning.SPEECH_START, Tuning.SPEECH_COST_PER_USE, Tuning.SPEECH_WIN_BONUS, Tuning.SPEECH_MIN, Tuning.SPEECH_MAX, Tuning.HIGH_TRUST, Tuning.LOW_TRUST, Tuning.PRAISE_TRUST]],

		["MATCHES", """Matches are best of 3 sets, each to %d (win by 2, capped at %d). You don't control the players: you make the calls.
You get %d TIMEOUTS. Use one to SUB a player, change TACTICS (Balanced, Aggressive: +%d attack but more errors, Defensive: +%d defense), or give a SPEECH.
Starters lose %d energy per match. Wins: +1 mood for everyone; losses: -1.""" % [Tuning.SET_TO, Tuning.SET_CAP, Tuning.TIMEOUTS, Tuning.TACTICS.aggressive.attack, Tuning.TACTICS.defensive.defense, Tuning.MATCH_ENERGY_COST]],

		["RECRUITING & SEASONS", """At the end of each season, seniors with OVERALL %d+ get Division I offers and pick a college at the hat ceremony. Each commit adds %d reputation. Wins add %d, a state title %d.
Reputation brings better players to tryouts and +$%d budget per point next season. Seniors graduate; everyone else moves up a grade.""" % [Tuning.RECRUIT_OVERALL, Tuning.RECRUIT_REP, Tuning.WIN_REP, Tuning.STATE_TITLE_REP, Tuning.REP_BUDGET_BONUS]],

		["CONTROLS", """Mouse or keyboard: arrow keys / Tab to move, Enter to choose.
ESC: pause menu (handbook, text size, save & quit) on any screen.
The game saves itself every time you change screens."""],
	]


static func _needs() -> String:
	var parts := []
	for pos in Tuning.POSITION_ORDER:
		parts.append("%d %s" % [Tuning.POSITION_MIN[pos], pos])
	return ", ".join(parts)


## The whole handbook as one block of BBCode text.
static func bbcode() -> String:
	var out := ""
	for page in pages():
		out += "[font_size=26][color=#3d7bff]%s[/color][/font_size]\n%s\n\n" % [page[0], page[1]]
	return out
