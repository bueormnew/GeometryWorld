## Question Panel: A fullscreen overlay that displays geometry questions.
## Pauses gameplay while visible. Supports single, true/false, and multi-select.
## process_mode is ALWAYS so it works while the tree is paused.
extends CanvasLayer

# --- Signals ---

## Emitted when the player submits an answer. Provides whether it was correct.
signal answer_submitted(correct: bool)

## Emitted when the panel is closed and gameplay should resume.
signal panel_closed

# --- Constants ---

## Duration in seconds to display feedback before showing the continue button.
const FEEDBACK_DISPLAY_TIME: float = 3.0

# --- Private Variables ---

## The current question being displayed.
var _current_question: QuestionResource = null

## Tracks which option indices are currently selected (for multi-select).
var _selected_indices: Array[int] = []

## Whether an answer has been submitted for the current question.
var _answer_submitted: bool = false

## Remaining time on the countdown timer.
var _time_remaining: float = 0.0

## Whether the timer is currently active (counting down).
var _timer_active: bool = false

# --- Node References ---

@onready var _overlay: Control = $Overlay
@onready var _question_label: Label = $Overlay/CardBackground/Margin/VBoxContainer/QuestionLabel
@onready var _options_container: VBoxContainer = $Overlay/CardBackground/Margin/VBoxContainer/OptionsContainer
@onready var _option_buttons: Array[Button] = [
	$Overlay/CardBackground/Margin/VBoxContainer/OptionsContainer/Option0,
	$Overlay/CardBackground/Margin/VBoxContainer/OptionsContainer/Option1,
	$Overlay/CardBackground/Margin/VBoxContainer/OptionsContainer/Option2,
	$Overlay/CardBackground/Margin/VBoxContainer/OptionsContainer/Option3,
]
@onready var _timer_label: Label = $Overlay/CardBackground/Margin/VBoxContainer/TimerLabel
@onready var _submit_button: Button = $Overlay/CardBackground/Margin/VBoxContainer/SubmitButton
@onready var _feedback_label: Label = $Overlay/CardBackground/Margin/VBoxContainer/FeedbackLabel
@onready var _continue_button: Button = $Overlay/CardBackground/Margin/VBoxContainer/ContinueButton


# --- Lifecycle ---

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_connect_buttons()
	_setup_button_animations()
	_hide_all()


var _auto_continue_seconds: int = 5
var _auto_continue_active: bool = false
var _auto_continue_timer_acc: float = 0.0


func _process(delta: float) -> void:
	if _timer_active:
		_time_remaining -= delta
		if _time_remaining <= 0.0:
			_time_remaining = 0.0
			_timer_active = false
			_on_timer_expired()
		_update_timer_display()

	if _auto_continue_active:
		_auto_continue_timer_acc += delta
		if _auto_continue_timer_acc >= 1.0:
			_auto_continue_timer_acc -= 1.0
			_auto_continue_seconds -= 1
			if _auto_continue_seconds <= 0:
				_auto_continue_active = false
				close_panel()
			else:
				_update_continue_button_text()


# --- Public Functions ---

## Displays the given question resource in the panel.
func show_question(question: QuestionResource) -> void:
	_current_question = question
	_answer_submitted = false
	_auto_continue_active = false
	_selected_indices.clear()

	# Pause gameplay.
	GameManager.enter_question_state()

	# Populate UI.
	_question_label.text = question.question_text
	_setup_options(question)
	_setup_timer(question)

	# Reset feedback and continue.
	_feedback_label.text = ""
	_feedback_label.visible = false
	_continue_button.visible = false

	# Restaurar color neutro de la caja
	var card_bg: ColorRect = get_node_or_null("Overlay/CardBackground")
	if card_bg:
		card_bg.color = Color(0.1, 0.12, 0.18, 0.95)

	# Show/hide submit button based on question type.
	_submit_button.visible = (question.question_type == QuestionResource.QuestionType.MULTIPLE_SELECTION)

	# Make the panel visible.
	visible = true


## Closes the panel, resumes gameplay, and emits panel_closed.
func close_panel() -> void:
	_timer_active = false
	_auto_continue_active = false
	visible = false
	panel_closed.emit()
	GameManager.exit_question_state()


# --- Private Functions ---

func _connect_buttons() -> void:
	for i in range(_option_buttons.size()):
		var button: Button = _option_buttons[i]
		button.pressed.connect(_on_option_pressed.bind(i))

	_submit_button.pressed.connect(_on_submit_pressed)
	_continue_button.pressed.connect(_on_continue_pressed)


func _setup_button_animations() -> void:
	var buttons = []
	buttons.append_array(_option_buttons)
	buttons.append(_submit_button)
	buttons.append(_continue_button)

	for btn in buttons:
		if not btn:
			continue
		btn.mouse_entered.connect(func():
			if not btn.disabled:
				AudioManager.play_sfx("button_press")
		)


func _hide_all() -> void:
	visible = false
	_feedback_label.visible = false
	_continue_button.visible = false
	_submit_button.visible = false
	_timer_label.visible = false


func _setup_options(question: QuestionResource) -> void:
	var option_count: int = question.options.size()

	for i in range(_option_buttons.size()):
		var button: Button = _option_buttons[i]
		if i < option_count:
			button.text = question.options[i]
			button.visible = true
			button.disabled = false
			button.button_pressed = false
			button.modulate = Color.WHITE
		else:
			button.visible = false


func _setup_timer(question: QuestionResource) -> void:
	if question.time_limit > 0.0:
		_time_remaining = question.time_limit
		_timer_active = true
		_timer_label.visible = true
		_update_timer_display()
	else:
		_timer_active = false
		_timer_label.visible = false


func _update_timer_display() -> void:
	var seconds: int = ceili(_time_remaining)
	_timer_label.text = "⏱ %d s" % seconds


func _on_timer_expired() -> void:
	if _answer_submitted:
		return
	_submit_answer([])


func _on_option_pressed(index: int) -> void:
	if _answer_submitted:
		return
	if _current_question == null:
		return

	match _current_question.question_type:
		QuestionResource.QuestionType.SINGLE, QuestionResource.QuestionType.TRUE_FALSE:
			_submit_answer([index])
		QuestionResource.QuestionType.MULTIPLE_SELECTION:
			_toggle_selection(index)


func _toggle_selection(index: int) -> void:
	if index in _selected_indices:
		_selected_indices.erase(index)
		_option_buttons[index].modulate = Color.WHITE
	else:
		_selected_indices.append(index)
		_option_buttons[index].modulate = Color(0.6, 0.85, 1.0)


func _on_submit_pressed() -> void:
	if _answer_submitted:
		return
	_submit_answer(_selected_indices)


func _submit_answer(selected: Array[int]) -> void:
	_answer_submitted = true
	_timer_active = false

	var correct: bool = QuestionManager.evaluate_answer(_current_question, selected)

	# Colorear botones: verde el correcto, rojo los incorrectos seleccionados
	var correct_indices: Array = _current_question.correct_indices
	for i in range(_option_buttons.size()):
		var btn: Button = _option_buttons[i]
		if not btn.visible:
			continue
		btn.disabled = true
		if i in correct_indices:
			# Siempre verde el botón correcto
			btn.modulate = Color(0.3, 1.0, 0.35)
		elif i in selected:
			# Rojo si fue seleccionado pero era incorrecto
			btn.modulate = Color(1.0, 0.3, 0.3)
		else:
			btn.modulate = Color(0.7, 0.7, 0.7)

	_submit_button.visible = false

	# Referencia a la caja del panel para colorearla según resultado
	var card_bg: ColorRect = get_node_or_null("Overlay/CardBackground")

	if correct:
		AudioManager.play_sfx("question_correct")
		_feedback_label.text = _current_question.feedback_correct
		_feedback_label.modulate = Color(0.3, 1.0, 0.3)
		# Caja verde al acertar
		if card_bg:
			card_bg.color = Color(0.06, 0.22, 0.08, 0.95)
	else:
		AudioManager.play_sfx("question_incorrect")
		_feedback_label.text = _current_question.feedback_incorrect
		_feedback_label.modulate = Color(1.0, 0.3, 0.3)
		# Caja ROJA al fallar
		if card_bg:
			card_bg.color = Color(0.26, 0.06, 0.06, 0.95)

	_feedback_label.visible = true
	answer_submitted.emit(correct)

	# Mostrar botón continuar e iniciar cuenta regresiva
	_continue_button.visible = true
	_start_auto_continue_countdown()


func _start_auto_continue_countdown() -> void:
	_auto_continue_seconds = 5
	_auto_continue_timer_acc = 0.0
	_auto_continue_active = true
	_update_continue_button_text()


func _update_continue_button_text() -> void:
	if _continue_button:
		_continue_button.text = "Continuar (%ds)" % _auto_continue_seconds


func _on_continue_pressed() -> void:
	close_panel()
