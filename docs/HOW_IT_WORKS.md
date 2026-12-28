# How the game works

This is a guide for the team. Read it before changing anything, and make sure **every one of
you** can explain each section out loud, because judges will ask in Q&A.

## The one-sentence version

You're the coach: you pick players at tryouts, plan their training, and make the calls in
AI-vs-AI matches. Win state within 4 seasons or get fired.

## The three layers (the most important idea)

| Layer | Folder | Its job | Rule |
|---|---|---|---|
| **Screens** (the waiters) | `homescreen/`, `scenes/`, `main_screen.gd`, `selectionscreen.gd` | Show things, take clicks | Never does game math |
| **Rules** (the chef) | `sim/` | Decide what happens: rallies, training, talks, events | No buttons or labels in here |
| **Data** (the notebook) | `autoload/game_state.gd` | Remember everything; save/load | Pages read it and call its functions |

Quick test for any line in a screen script: *if I deleted this screen, would game results change?*
If yes, that line belongs in `sim/`.

## Files

```
autoload/                 (loaded once, live the whole game; see Project Settings > Globals > Autoload)
  game_state.gd           GameState: the notebook + save/load + the week-by-week flow
  router.gd               Router: every screen change goes through Router.go("name"), with a fade + autosave
  style.gd                Style: colors, fonts, button looks, and helpers that build common UI pieces
  pause_menu.gd           PauseMenu: ESC on any game screen (handbook, text size, save & quit)
sim/                      (the rules, no UI)
  tuning.gd               EVERY balance number. Change numbers here only.
  players.gd              Player helpers: overall, mood/health names, making prospects, picking the lineup
  training.gd             What a week of training does to each player
  match_sim.gd            One rally at a time; timeouts; captain rally; coin toss
  talks.gd                Weekly team speech + post-game talk (trust decides the result)
  season.gd               Schedule, opponents, random events, recruiting, graduation, new tryout class
main_screen.gd            Title screen
selectionscreen.gd        Tryouts (your card + flip idea, now with positions, budget and rules)
scenes/captain/           Choose a captain: team vote or merit
homescreen/HomePage.gd    Home hub (the NEXT button moves time forward)
homescreen/rosterscreen/  Roster: stats, rehab, team speech
  trainscreen/            Training plan (7 days)
scenes/calendar/          Season schedule + results
scenes/match/             Match screen + court_view.gd (draws the court)
scenes/postgame/          Result + post-game talk + captain's reply
scenes/season_end/        Season summary, college hat ceremony, graduation
scenes/ending/            The three endings
scenes/credits/           Credits (fill in your names!)
scenes/handbook/          Coach's Handbook (rules inside the game; numbers come from tuning.gd)
autoload/sfx.gd           Sfx: sound effects + menu music; every button clicks automatically; sound/music on-off
scenes/match/court_view.gd  Draws the match: crowd, court, pixel players, ball arcs, KILL!/ACE! popups, shake
scenes/ending/confetti.gd Confetti for the champions ending
art/gym_backdrop.png      The gym pixel art behind every screen (made by tools/art/make_backdrop.py)
audio/*.wav               All sounds and music (made by tools/art/make_sounds.py)
tools/                    Testing tools and the art/sound generators (not part of the game)
fonts/                    Press Start 2P + VT323 (free fonts) with their license files
```

## How a career flows

```
Title -> NEW CAREER -> Tryouts -> Captain -> Home
Home: [NEXT] = random event + a week of training (+ a match if one is scheduled)
  match week: Match -> Postgame talk -> Home
Week 1-3 preseason, week 4 practice match, weeks 5-9 regular season.
  3+ regular-season wins -> state tournament (4 rounds, final always vs the rival Westbrook)
Season over -> Season End (hat ceremony, graduation)
  -> won state: STATE CHAMPIONS ending
  -> season 4 over, reached the final: SO CLOSE ending
  -> season 4 over otherwise: FIRED ending
  -> else: next season's tryouts
```

`GameState.phase` remembers which part you're in, so CONTINUE drops you back in the right place.

## Each system in plain English

**Players.** A player is a Dictionary (easy to save as JSON). Six skills from 1 to 99: attacking,
defense, serving, passing, setting, blocking. OVERALL is their average. Each player also has
leadership, mood (0 enraged ... 4 flowstate), energy (0-100), injury weeks and trust in the coach.

**Tryouts.** Every prospect has TRUE skills you can't see. You see two estimates:
PAPER (shifted by one big random bias of up to 12, so some players are hyped and some overlooked)
and TRYOUT (each skill off by at most 5). Sign 6-10 players at $600 each, with at least
1 libero, 1 setter, 3 hitters, 1 defender. After signing, the Tryout Results popup on Home shows
how good your scouting was.

**Captain.** Team vote: teammates vote (leadership + randomness, like popularity), and everyone gets
+5 trust. Merit: you pick by leadership, no trust bonus. In matches, when the opponent scores 3 in
a row, the captain may rally the team. Chance = leadership x (0.5 + team trust / 200).

**Training.** Each day changes energy and improves skills (weights: attacking/blocking, cardio:
defense/passing, drills: each player's position skills, rest: +energy). Tired players gain less;
younger players gain more. Training hard below 30 energy can cause injuries. 2+ rest days in a week
= +1 mood (up to LOCKED IN); 0 rest days = -1 mood.

**Mood and energy in matches.** Every skill is multiplied by mood (x0.88 to x1.08) and by energy
(85% at 0 energy, 100% at full). Flowstate and enraged fade one step each week.

**A rally (match_sim.gd, play_rally).** The server may ACE (her serving vs the other team's passing)
or make a SERVICE ERROR. Otherwise the teams trade attacks. Each attack ends in a KILL (best 3
attackers + setter vs blockers + diggers), a BLOCK, an ATTACK ERROR, or a DIG (the ball goes back
the other way). Tactics shift attack/defense/error chances. A team on a run gets a small momentum
bonus. Sets to 11 (win by 2, capped at 15), best of 3.

**Timeouts (3 per match).** Sub a player, change tactics, or give a speech (chance = 55% + trust
bonus). Calling one also stops the opponent's run.

**Talks (talks.gd).** Team speech: starts at 70%, -10 per speech, +10 per win, kept between 20 and
90, once per week. Post-game: criticize (fires up players with trust 60+, upsets players under 40),
praise one player (+1 mood, +10 trust, low-trust teammates may get jealous), cheer (+1 mood for
everyone after a win; after a loss only players who trust you).

**Random events (season.gd, roll_event).** 35% chance each week: injury, flu, booster donation,
gym double-booked, team dinner, or a parent's playing-time complaint.

**Recruiting and seasons.** Seniors with a high enough OVERALL get 1-3 Division I offers and pick a
hat. Commits, wins and titles raise reputation, which brings better tryout classes and a bigger
budget. Seniors graduate; everyone else moves up a grade.

**Saving.** `GameState.save_game()` writes `user://save.json` every time the Router changes screens
and when the window closes. Same seed + same choices = same results, because every random roll goes
through the one `GameState.rng`.

## Changing the balance

1. Change a number in `sim/tuning.gd` (the Handbook updates automatically).
2. Open `tools/balance_bot.tscn` and press **F6**. It plays 200 careers with a simple strategy and
   prints how often each ending happens. Right now: champions ~52%, so close ~15%, fired ~33%, with a
   69% match win rate. A thoughtful player should do better than the bot.

## Testing tools

- `tools/balance_bot.tscn`: ending percentages (see above).
- `tools/smoke_test.tscn`: opens every screen, presses the main buttons, and saves a screenshot of
  each to the user data folder (Project > Open User Data Folder > screens). Run it after UI changes.
- `tools/save_test.tscn`: saves, scrambles, reloads, and checks that everything came back exactly.

## Still to do (team decisions)

- **Art & sound:** made by code, so there's nothing to license: `tools/art/make_backdrop.py` draws
  the gym, `tools/art/make_sounds.py` builds every sound from sine/square waves and noise, and the
  players are 12x16 pixel patterns in `court_view.gd` (colors swapped per player). Know how these
  work so you can explain your "graphic tools" to the judges, or replace them with your own art.
- **Credits:** add your names, adviser and testers in `scenes/credits/credits.gd`.
- **AI disclosure:** check your chapter's rules on AI tools, then describe honestly in the credits
  and in your presentation how you used them.
- **Roster names:** `playerList` mixes girls' and boys' names. Decide whether this is a girls',
  boys', or co-ed team and update the list.
- **Sound check:** play it on the laptop you'll present with; sounds are kept in the mid
  frequencies so they carry on laptop speakers. SOUND and MUSIC can each be turned off.
- **Old files:** `mainscreen/`, `selectionscreen/` (folder) and `home_page.tscn` are older copies the
  game no longer uses. Delete them once you've checked nothing in them is needed.
- **Demo mode:** prepare saves for the 7-minute presentation (e.g. a state final).
