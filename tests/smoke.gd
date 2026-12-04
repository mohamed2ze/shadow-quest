extends SceneTree
## Run with: godot --headless --path . --script res://tests/smoke.gd

const Game = preload("res://game.gd")
const WIN_ROUTE := "RRDDLLDDRRRRRRUULLUURRRRRRRRDDDDDDLLRRDDDD"
const TRAP_ROUTE := "RRDDLLDDRRDDRRR"
const LOCKED_GATE_ROUTE := "RRDDLLDDRRRRRRDDDDRRRDDRRR"
const MOVEMENT := {"R": KEY_RIGHT, "D": KEY_DOWN, "L": KEY_LEFT, "U": KEY_UP}

var game: Game


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var scene_change := change_scene_to_file("res://main.tscn")
	if scene_change != OK:
		push_error("Could not open main.tscn.")
		quit(1)
		return
	await scene_changed
	game = current_scene as Game
	_check("Starts at the main menu with Start Game focused", game.page == Game.Page.TITLE and _focused("Start Game"))

	await _tap(KEY_TAB)
	await _tap(KEY_ENTER)
	_check("Opens Instructions using the keyboard", game.page == Game.Page.INSTRUCTIONS and _focused("Back to Main Menu"))
	await _tap(KEY_ESCAPE)
	_check("Esc returns from Instructions and restores focus", game.page == Game.Page.TITLE and _focused("Instructions"))
	await _tap(KEY_ENTER)
	await _tap(KEY_ENTER)
	_check("The Instructions back button works", game.page == Game.Page.TITLE and _focused("Instructions"))
	await _tap(KEY_UP)
	await _tap(KEY_ENTER)
	_check("Starts with a clean HUD", game.page == Game.Page.GAME and _fresh_hud())
	await _tap(KEY_W)
	_check("Walls block movement and give feedback", game.board.player == game.board.START and game.status_title.text == "Stone wall")

	await _walk(WIN_ROUTE.left(11))
	_check("Collection updates the score, ember count, and feedback",
		game.score_value.text == "100" and game.objective_value.text == "1 / 3"
		and "+100" in game.status_title.text)
	var before_pause := game.board.player
	await _tap(KEY_ESCAPE)
	var frozen_time := game.board.elapsed
	await _tap(KEY_D)
	_check("Esc pauses input and board animation", game.overlay == Game.Overlay.PAUSE and paused
		and game.board.player == before_pause and is_equal_approx(game.board.elapsed, frozen_time))
	await _tap(KEY_TAB)
	await _tap(KEY_ENTER)
	_check("Pause restart opens the confirmation with a safe default",
		game.overlay == Game.Overlay.CONFIRM and _focused("Cancel"))
	await _tap(KEY_ENTER)
	_check("Cancelling restart from pause restores state and focus",
		game.overlay == Game.Overlay.PAUSE and _focused("Restart") and game.score == 100)
	await _tap(KEY_ESCAPE)
	_check("Esc resumes play", game.overlay == Game.Overlay.NONE and not paused)
	await _tap(KEY_ENTER)
	_check("Pause button opens the pause menu", game.overlay == Game.Overlay.PAUSE and _focused("Resume"))
	await _tap(KEY_ENTER)
	_check("Resume button returns to play", game.overlay == Game.Overlay.NONE and not paused)

	await _walk(WIN_ROUTE.substr(11))
	_check("All three embers and the gate produce a win", game.overlay == Game.Overlay.WIN
		and game.score == 300 and game.board.embers.is_empty() and _focused("Restart"))
	await _tap(KEY_ENTER)
	await _tap(KEY_TAB)
	await _tap(KEY_ENTER)
	_check("Confirmed restart resets the player and HUD",
		game.overlay == Game.Overlay.NONE and not paused and _fresh_hud())

	await _tap(KEY_TAB)
	await _tap(KEY_ENTER)
	await _tap(KEY_ESCAPE)
	_check("Esc cancels an in-game restart and keeps the run",
		game.overlay == Game.Overlay.NONE and _fresh_hud() and _focused("Restart"))
	await _walk(LOCKED_GATE_ROUTE)
	_check("The gate stays locked while embers remain", game.overlay == Game.Overlay.NONE
		and game.status_title.text == "Gate locked" and game.board.player != game.board.EXIT)
	await _tap(KEY_ENTER)
	await _tap(KEY_TAB)
	await _tap(KEY_ENTER)
	await _walk(WIN_ROUTE.left(11))
	await _walk("LDDRRR")
	_check("A trap keeps collected embers", game.lives == 2 and game.score == 100
		and game.objective_value.text == "1 / 3" and game.board.player == game.board.START)
	await _tap(KEY_TAB)
	await _tap(KEY_ENTER)
	await _tap(KEY_TAB)
	await _tap(KEY_ENTER)
	for expected_lives in [2, 1, 0]:
		await _walk(TRAP_ROUTE)
		_check("Trap reduces lives to %d" % expected_lives,
			game.lives == expected_lives and game.lives_value.text == "%d / 3" % expected_lives)
		if expected_lives > 0:
			_check("Trap warns and returns the player to the entrance",
				game.board.player == game.board.START and "Trap!" in game.status_title.text)
	_check("Zero lives produces a game-over overlay", game.overlay == Game.Overlay.LOSS and _focused("Restart"))
	await _tap(KEY_TAB)
	await _tap(KEY_ENTER)
	_check("Outcome Main Menu returns to the title", game.page == Game.Page.TITLE and not paused)

	root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	await process_frame
	_check("Window close asks for confirmation", game.overlay == Game.Overlay.CONFIRM and _focused("Cancel"))
	await _tap(KEY_ESCAPE)
	_check("Cancelling window close keeps the main menu", game.overlay == Game.Overlay.NONE and game.page == Game.Page.TITLE)
	await _tap(KEY_UP)
	await _tap(KEY_ENTER)
	_check("Exit Game opens a confirmation", game.overlay == Game.Overlay.CONFIRM and _focused("Cancel"))
	await _tap(KEY_ENTER)
	_check("Cancel keeps the application open", game.overlay == Game.Overlay.NONE and _focused("Exit Game"))
	await _tap(KEY_ENTER)
	await _tap(KEY_TAB)
	_check("The explicit Exit button is reachable by keyboard", _focused("Exit"))
	print("PASS  Exit confirmation focused. Expecting a clean process exit.")
	create_timer(0.4).timeout.connect(func() -> void:
		push_error("Confirming Exit did not quit.")
		quit(1)
	)
	var activate := InputEventKey.new()
	activate.keycode = KEY_ENTER
	activate.pressed = true
	Input.parse_input_event(activate)
	var release := activate.duplicate() as InputEventKey
	release.pressed = false
	Input.parse_input_event(release)


func _tap(key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = true
	Input.parse_input_event(event)
	await process_frame
	var release := event.duplicate() as InputEventKey
	release.pressed = false
	Input.parse_input_event(release)
	await process_frame


func _walk(route: String) -> void:
	for direction in route:
		await _tap(MOVEMENT[direction])


func _focused(caption: String) -> bool:
	var button := root.gui_get_focus_owner() as Button
	return button != null and button.text == caption


func _fresh_hud() -> bool:
	return game.score_value.text == "0" and game.lives_value.text == "3 / 3" \
		and game.objective_value.text == "0 / 3" and game.board.player == game.board.START


func _check(description: String, condition: bool) -> void:
	if condition:
		print("PASS  " + description)
	else:
		push_error("FAIL  " + description)
		quit(1)
