extends Control

const Board = preload("res://maze.gd")
const Illustration = preload("res://illustration.gd")
const FONT = preload("res://assets/interface-regular.ttf")
const FONT_MEDIUM = preload("res://assets/interface-semibold.ttf")
const FONT_DISPLAY = preload("res://assets/display-serif.ttf")
const TEXT := Color("#eef1f5")
const MUTED := Color("#aebed0")
const PANEL := Color("#142236")
const BORDER := Color("#374b62")
const AMBER := Color("#ffd287")
const GREEN := Color("#96ebc3")
const ROSE := Color("#f5a0aa")
const LIVES_PER_RUN := 3
const POINTS_PER_EMBER := 100

enum Page { TITLE, INSTRUCTIONS, GAME, WEB_EXIT }
enum Overlay { NONE, PAUSE, WIN, LOSS, CONFIRM }
enum Request { NONE, RESTART, EXIT }

var page := Page.TITLE
var overlay := Overlay.NONE
var return_overlay := Overlay.NONE
var request := Request.NONE
var lives := LIVES_PER_RUN
var score := 0
var held_key := 0
var repeat_delay := 0.0
var return_focus: Control
var last_action_focus: Control
var last_action_label := ""

var board: Board
var masthead: Label
var title_page: Control
var instructions_page: Control
var game_page: Control
var web_exit_page: Control
var web_exit_back: Button
var overlay_layer: Control
var modal: Control
var title_start: Button
var title_instructions: Button
var title_exit: Button
var instructions_back: Button
var pause_button: Button
var score_value: Label
var lives_value: Label
var objective_value: Label
var status_title: Label
var status_detail: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().auto_accept_quit = false
	add_child(Illustration.new())
	masthead = _text(self, "Shadow Quest", Vector2(108, 47), Vector2(400, 42), 27, TEXT, FONT_DISPLAY)
	_build_title()
	_build_instructions()
	_build_game()
	if OS.has_feature("web"):
		_build_web_exit()
	overlay_layer = _layer()
	overlay_layer.hide()
	_show_page(Page.TITLE, title_start)


func _notification(what: int) -> void:
	if not is_node_ready():
		return
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		if overlay != Overlay.CONFIRM:
			_ask(Request.EXIT)
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_clear_movement()


func _input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return
	var key_event := event as InputEventKey
	if key_event.keycode == KEY_ESCAPE:
		if not key_event.pressed or key_event.echo:
			return
		_handle_escape()
		get_viewport().set_input_as_handled()
		return
	if page != Page.GAME or overlay != Overlay.NONE:
		return
	var key := key_event.keycode
	var direction := _direction(key)
	if direction == Vector2i.ZERO:
		return
	get_viewport().set_input_as_handled()
	if key_event.echo:
		return
	if key_event.pressed:
		held_key = key
		repeat_delay = 0.24
		_step(direction)
	elif held_key == key:
		_clear_movement()


func _process(delta: float) -> void:
	if page != Page.GAME or overlay != Overlay.NONE:
		return
	board.advance(delta)
	if held_key == 0:
		return
	repeat_delay -= delta
	if repeat_delay <= 0.0:
		repeat_delay = 0.125
		_step(_direction(held_key))


func _direction(key: int) -> Vector2i:
	match key:
		KEY_UP, KEY_W:
			return Vector2i.UP
		KEY_DOWN, KEY_S:
			return Vector2i.DOWN
		KEY_LEFT, KEY_A:
			return Vector2i.LEFT
		KEY_RIGHT, KEY_D:
			return Vector2i.RIGHT
	return Vector2i.ZERO


func _clear_movement() -> void:
	held_key = 0
	repeat_delay = 0.0


func _step(direction: Vector2i) -> void:
	var destination := board.player + direction
	match board.tile_at(destination):
		"#":
			_status("Stone wall", "Follow the open passage.", MUTED)
		"X":
			_clear_movement()
			lives -= 1
			_update_hud()
			if lives == 0:
				board.move_to(destination, true)
				_status("Out of lives", "Restart to try the maze again.", ROSE)
				_set_overlay(Overlay.LOSS)
			else:
				board.move_to(Board.START, true)
				board.damage_flash = 1.0
				_status("Trap!  −1 life", "Back at the entrance. Your embers are safe.", ROSE)
		"E":
			if not board.embers.is_empty():
				_status("Gate locked", "Collect all three embers to open the gate.", AMBER)
				return
			board.move_to(destination, true)
			_status("Maze complete", "You escaped with all three embers.", GREEN)
			_set_overlay(Overlay.WIN)
		_:
			board.move_to(destination)
			if board.embers.erase(destination):
				score += POINTS_PER_EMBER
				_update_hud()
				if board.embers.is_empty():
					_status("Gate open  +100", "All three embers collected. Reach the gate.", GREEN)
				else:
					_status("Ember collected  +100", "Keep searching for the remaining embers.", AMBER)


func _start_run() -> void:
	_set_overlay(Overlay.NONE)
	lives = LIVES_PER_RUN
	score = 0
	board.reset()
	_update_hud()
	_status("Find the embers", "Collect all three to open the gate. Avoid the spikes.", AMBER)
	_show_page(Page.GAME, pause_button)


func _go_title(preferred: Control = null) -> void:
	_set_overlay(Overlay.NONE)
	_show_page(Page.TITLE, preferred if preferred != null else title_start)


func _open_instructions() -> void:
	_show_page(Page.INSTRUCTIONS, instructions_back)


func _show_page(next: Page, focus: Control) -> void:
	_clear_movement()
	page = next
	title_page.visible = page == Page.TITLE
	instructions_page.visible = page == Page.INSTRUCTIONS
	game_page.visible = page == Page.GAME
	if web_exit_page != null:
		web_exit_page.visible = page == Page.WEB_EXIT
	masthead.visible = page != Page.TITLE
	focus.grab_focus()


func _handle_escape() -> void:
	match overlay:
		Overlay.CONFIRM:
			_cancel_request()
		Overlay.PAUSE:
			_resume()
		Overlay.NONE:
			if page == Page.GAME:
				_pause()
			elif page == Page.WEB_EXIT:
				_go_title()
			elif page == Page.INSTRUCTIONS:
				_go_title(title_instructions)


func _pause() -> void:
	return_focus = get_viewport().gui_get_focus_owner()
	_set_overlay(Overlay.PAUSE)


func _resume() -> void:
	_set_overlay(Overlay.NONE)
	if is_instance_valid(return_focus) and return_focus.is_visible_in_tree():
		return_focus.grab_focus()
	else:
		pause_button.grab_focus()


func _ask(action: Request) -> void:
	request = action
	return_overlay = overlay
	last_action_focus = get_viewport().gui_get_focus_owner()
	var focused_button := last_action_focus as Button
	last_action_label = focused_button.text if focused_button != null else ""
	_set_overlay(Overlay.CONFIRM)


func _cancel_request() -> void:
	request = Request.NONE
	_set_overlay(return_overlay)
	if overlay == Overlay.NONE and is_instance_valid(last_action_focus) and last_action_focus.is_visible_in_tree():
		last_action_focus.grab_focus()
	elif modal != null:
		for child in modal.get_children():
			if child is Button and child.text == last_action_label:
				child.grab_focus()
				break


func _confirm_request() -> void:
	match request:
		Request.RESTART:
			request = Request.NONE
			_start_run()
		Request.EXIT:
			if web_exit_page != null:
				request = Request.NONE
				_set_overlay(Overlay.NONE)
				_show_page(Page.WEB_EXIT, web_exit_back)
			else:
				get_tree().quit()


func _update_hud() -> void:
	score_value.text = str(score)
	lives_value.text = "%d / %d" % [lives, LIVES_PER_RUN]
	objective_value.text = "%d / %d" % [Board.EMBER_COUNT - board.embers.size(), Board.EMBER_COUNT]


func _status(heading: String, detail: String, color: Color) -> void:
	status_title.text = heading
	status_title.add_theme_color_override("font_color", color)
	status_detail.text = detail


func _build_title() -> void:
	title_page = _layer()
	var landscape := Illustration.new()
	landscape.is_cover = true
	title_page.add_child(landscape)
	_text(title_page, "Shadow\nQuest", Vector2(76, 146), Vector2(503, 222), 87, TEXT, FONT_DISPLAY)
	_text(title_page, "Collect three embers. Open the gate.\nFind your way out of the maze.", Vector2(83, 372), Vector2(515, 70), 25, MUTED)
	title_start = _button(title_page, "Start Game", Vector2(83, 468), Vector2(304, 50), _start_run, true)
	title_instructions = _button(title_page, "Instructions", Vector2(83, 530), Vector2(304, 50), _open_instructions)
	title_exit = _button(title_page, "Exit Game", Vector2(83, 592), Vector2(304, 50), func() -> void: _ask(Request.EXIT))
	_focus_cycle([title_start, title_instructions, title_exit])


func _build_instructions() -> void:
	instructions_page = _layer()
	_card(instructions_page, Vector2(284, 139), Vector2(584, 513))
	_text(instructions_page, "Instructions", Vector2(324, 167), Vector2(504, 55), 40, TEXT, FONT_DISPLAY)
	_instruction_row("↔", Color("#b4e7f6"), "Move through the maze", "Arrow keys or W A S D. Tap for one tile or hold to keep moving.", 240)
	_instruction_row("◆", AMBER, "Collect three embers", "Each ember earns 100 points. The gate opens when you have all three.", 329)
	_instruction_row("▲", ROSE, "Watch for spikes", "A trap costs one life and sends you back to the entrance. You keep your embers.", 418)
	_text(instructions_page, "Esc pauses or resumes. Tab moves between buttons. Enter selects.", Vector2(325, 519), Vector2(502, 45), 17, MUTED, FONT, true)
	instructions_back = _button(instructions_page, "Back to Main Menu", Vector2(402, 581), Vector2(348, 50), func() -> void: _go_title(title_instructions), true)
	_focus_cycle([instructions_back])


func _instruction_row(symbol: String, accent: Color, heading: String, detail: String, top: int) -> void:
	_text(instructions_page, symbol, Vector2(325, top), Vector2(31, 31), 22, accent, FONT_DISPLAY, false, HORIZONTAL_ALIGNMENT_CENTER)
	_text(instructions_page, heading, Vector2(375, top), Vector2(451, 28), 23, TEXT, FONT_MEDIUM)
	_text(instructions_page, detail, Vector2(375, top + 32), Vector2(451, 50), 17, MUTED, FONT, true)


func _build_game() -> void:
	game_page = _layer()
	board = Board.new()
	board.position = Vector2(56, 133)
	game_page.add_child(board)
	_card(game_page, Vector2(55, 132), Vector2(632, 548), Color(0, 0, 0, 0), BORDER)
	_text(game_page, "LEVEL 1 / 1", Vector2(900, 52), Vector2(196, 32), 17, AMBER, FONT_MEDIUM, false, HORIZONTAL_ALIGNMENT_RIGHT)

	_card(game_page, Vector2(716, 133), Vector2(380, 126))
	_text(game_page, "SCORE", Vector2(739, 150), Vector2(94, 26), 15, MUTED, FONT_MEDIUM)
	_text(game_page, "LIVES", Vector2(855, 150), Vector2(94, 26), 15, MUTED, FONT_MEDIUM)
	_text(game_page, "EMBERS", Vector2(973, 150), Vector2(105, 26), 15, MUTED, FONT_MEDIUM)
	score_value = _text(game_page, "0", Vector2(739, 181), Vector2(100, 49), 33, TEXT, FONT_MEDIUM)
	lives_value = _text(game_page, "3 / 3", Vector2(855, 181), Vector2(105, 49), 33, TEXT, FONT_MEDIUM)
	objective_value = _text(game_page, "0 / 3", Vector2(973, 181), Vector2(108, 49), 33, AMBER, FONT_MEDIUM)

	_card(game_page, Vector2(716, 277), Vector2(380, 175))
	_text(game_page, "STATUS", Vector2(739, 295), Vector2(340, 24), 15, MUTED, FONT_MEDIUM)
	status_title = _text(game_page, "", Vector2(739, 326), Vector2(340, 36), 26, AMBER, FONT_MEDIUM)
	status_detail = _text(game_page, "", Vector2(739, 368), Vector2(325, 62), 18, TEXT, FONT, true)

	_card(game_page, Vector2(716, 470), Vector2(380, 209))
	_text(game_page, "GAME CONTROLS", Vector2(739, 488), Vector2(340, 27), 15, MUTED, FONT_MEDIUM)
	pause_button = _button(game_page, "Pause", Vector2(739, 530), Vector2(142, 50), _pause, true)
	var restart := _button(game_page, "Restart", Vector2(904, 530), Vector2(174, 50), func() -> void: _ask(Request.RESTART))
	var menu := _button(game_page, "Main Menu", Vector2(739, 592), Vector2(142, 50), _go_title)
	var exit := _button(game_page, "Exit", Vector2(904, 592), Vector2(174, 50), func() -> void: _ask(Request.EXIT))
	_text(game_page, "Esc to pause  ·  Arrows / W A S D to move", Vector2(739, 646), Vector2(335, 23), 15, MUTED)
	_focus_cycle([pause_button, restart, menu, exit])


func _build_web_exit() -> void:
	web_exit_page = _layer()
	_card(web_exit_page, Vector2(284, 216), Vector2(584, 280))
	_text(web_exit_page, "Game ended", Vector2(324, 253), Vector2(504, 56), 40, TEXT, FONT_DISPLAY,
		false, HORIZONTAL_ALIGNMENT_CENTER)
	_text(web_exit_page, "You can close this tab or return to the main menu.",
		Vector2(324, 327), Vector2(504, 50), 20, MUTED, FONT, true, HORIZONTAL_ALIGNMENT_CENTER)
	web_exit_back = _button(web_exit_page, "Main Menu", Vector2(402, 406), Vector2(348, 50), _go_title, true)
	_focus_cycle([web_exit_back])


func _set_overlay(next: Overlay) -> void:
	_clear_movement()
	overlay = next
	if is_instance_valid(modal):
		overlay_layer.remove_child(modal)
		modal.queue_free()
		modal = null
	overlay_layer.visible = overlay != Overlay.NONE
	get_tree().paused = overlay != Overlay.NONE
	if overlay == Overlay.NONE:
		return
	modal = Control.new()
	modal.size = Vector2(1152, 720)
	overlay_layer.add_child(modal)
	var dim := ColorRect.new()
	dim.size = modal.size
	dim.color = Color(0.015, 0.026, 0.044, 0.78)
	modal.add_child(dim)
	_card(modal, Vector2(324, 183), Vector2(504, 386), Color("#152337"), Color("#5a7088"))
	match overlay:
		Overlay.PAUSE:
			_build_pause()
		Overlay.WIN, Overlay.LOSS:
			_build_outcome(overlay == Overlay.WIN)
		Overlay.CONFIRM:
			_build_confirmation()


func _build_pause() -> void:
	_modal_text("Paused", "Your run is on hold.", AMBER)
	var resume := _button(modal, "Resume", Vector2(382, 348), Vector2(388, 52), _resume, true)
	var restart := _button(modal, "Restart", Vector2(382, 412), Vector2(176, 52), func() -> void: _ask(Request.RESTART))
	var menu := _button(modal, "Main Menu", Vector2(594, 412), Vector2(176, 52), _go_title)
	var exit := _button(modal, "Exit", Vector2(382, 476), Vector2(388, 52), func() -> void: _ask(Request.EXIT))
	_focus_cycle([resume, restart, menu, exit])
	resume.grab_focus()


func _build_outcome(won: bool) -> void:
	var heading := "You escaped!" if won else "Game over"
	var detail := "All three embers lit the gate." if won else "You ran out of lives in the maze."
	_modal_text(heading, detail, GREEN if won else ROSE)
	var summary := "Final score  %d     ·     Embers  %d / %d" % [score, Board.EMBER_COUNT - board.embers.size(), Board.EMBER_COUNT]
	_text(modal, summary, Vector2(367, 355), Vector2(418, 41), 23, TEXT, FONT_MEDIUM, false, HORIZONTAL_ALIGNMENT_CENTER)
	var restart := _button(modal, "Restart", Vector2(382, 439), Vector2(176, 52), func() -> void: _ask(Request.RESTART), true)
	var menu := _button(modal, "Main Menu", Vector2(594, 439), Vector2(176, 52), _go_title)
	var exit := _button(modal, "Exit", Vector2(382, 503), Vector2(388, 52), func() -> void: _ask(Request.EXIT))
	_focus_cycle([restart, menu, exit])
	restart.grab_focus()


func _build_confirmation() -> void:
	var restarting := request == Request.RESTART
	var heading := "Restart this run?" if restarting else "Exit Shadow Quest?"
	var detail := "Your score, lives, and embers will reset."
	if not restarting:
		detail = "The game will close. Any current run will end."
		if web_exit_page != null:
			detail = "Any current run will end. You can then close this tab."
	_modal_text(heading, detail, AMBER)
	var cancel := _button(modal, "Cancel", Vector2(382, 425), Vector2(176, 52), _cancel_request, true)
	var confirm := _button(modal, "Restart" if restarting else "Exit", Vector2(594, 425), Vector2(176, 52), _confirm_request, false, true)
	_text(modal, "Esc to cancel", Vector2(366, 506), Vector2(420, 30), 17, MUTED, FONT, false, HORIZONTAL_ALIGNMENT_CENTER)
	_focus_cycle([cancel, confirm])
	cancel.grab_focus()


func _modal_text(heading: String, detail: String, color: Color) -> void:
	_text(modal, heading, Vector2(348, 220), Vector2(456, 66), 39, color, FONT_DISPLAY, false, HORIZONTAL_ALIGNMENT_CENTER)
	_text(modal, detail, Vector2(367, 301), Vector2(418, 53), 21, TEXT, FONT, true, HORIZONTAL_ALIGNMENT_CENTER)


func _layer() -> Control:
	var layer := Control.new()
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(layer)
	return layer


func _card(parent: Control, location: Vector2, dimensions: Vector2,
		fill := PANEL, stroke := BORDER) -> void:
	var control := Panel.new()
	control.position = location
	control.size = dimensions
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	control.add_theme_stylebox_override("panel", _box(fill, stroke, 11))
	parent.add_child(control)


func _text(parent: Control, content: String, location: Vector2, dimensions: Vector2,
		points: int, color := TEXT, font: Font = FONT, wrapped := false,
		alignment := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := Label.new()
	label.position = location
	label.size = dimensions
	label.text = content
	label.horizontal_alignment = alignment
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", points)
	label.add_theme_color_override("font_color", color)
	if wrapped:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label


func _button(parent: Control, caption: String, location: Vector2, dimensions: Vector2,
		action: Callable, primary := false, danger := false) -> Button:
	var button := Button.new()
	button.text = caption
	button.position = location
	button.size = dimensions
	button.add_theme_font_override("font", FONT_MEDIUM)
	button.add_theme_font_size_override("font_size", 19)
	var normal := Color("#23354c")
	var stroke := Color("#485e78")
	var ink := TEXT
	if primary:
		normal = AMBER
		stroke = Color("#ffe2ae")
		ink = Color("#22190f")
	elif danger:
		normal = Color("#693c48")
		stroke = ROSE
	button.add_theme_stylebox_override("normal", _box(normal, stroke, 8))
	button.add_theme_stylebox_override("hover", _box(normal.lightened(0.14), stroke.lightened(0.2), 8))
	button.add_theme_stylebox_override("pressed", _box(normal.darkened(0.18), stroke, 8))
	button.add_theme_stylebox_override("focus", _box(Color(0, 0, 0, 0), Color("#9ce9ff"), 8, 3))
	for state in ["font_color", "font_hover_color", "font_hover_pressed_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state, ink)
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _box(fill: Color, stroke: Color, radius: int, width := 1) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = stroke
	box.set_border_width_all(width)
	box.set_corner_radius_all(radius)
	return box


func _focus_cycle(buttons: Array[Button]) -> void:
	for index in range(buttons.size()):
		var button := buttons[index]
		var previous := buttons[posmod(index - 1, buttons.size())]
		var following := buttons[(index + 1) % buttons.size()]
		button.focus_previous = button.get_path_to(previous)
		button.focus_next = button.get_path_to(following)
		button.focus_neighbor_top = button.focus_previous
		button.focus_neighbor_left = button.focus_previous
		button.focus_neighbor_bottom = button.focus_next
		button.focus_neighbor_right = button.focus_next
