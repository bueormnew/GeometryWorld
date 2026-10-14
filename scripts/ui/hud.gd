## HUD overlay script displaying real-time game information during gameplay.
## Connects to player signals for same-frame updates on collect/damage events.
## Stops the elapsed time counter when GameManager state is QUESTION.
## Process mode is ALWAYS so it stays responsive even when the tree is paused.
extends Control

# --- Private Variables ---

## Total elapsed time in seconds since level started.
var _elapsed_time: float = 0.0

## Whether the timer is currently running (stops during QUESTION state).
var _timer_running: bool = true

## Cached reference to the player node for signal connections.
var _player: Node = null

# --- Node References ---

const TEX_HEART_RED = preload("res://assets/sprites/ui/heart_red.png")
const TEX_HEART_GRAY = preload("res://assets/sprites/ui/heart_gray.png")

@onready var _heart1: TextureRect = %Heart1 if has_node("%Heart1") else null
@onready var _heart2: TextureRect = %Heart2 if has_node("%Heart2") else null
@onready var _heart3: TextureRect = %Heart3 if has_node("%Heart3") else null
@onready var _coins_label: Label = %CoinsLabel if has_node("%CoinsLabel") else null
@onready var _keys_label: Label = %KeysLabel if has_node("%KeysLabel") else null
@onready var _special_label: Label = %SpecialLabel if has_node("%SpecialLabel") else null
@onready var _time_label: Label = %TimeLabel if has_node("%TimeLabel") else null
@onready var _level_label: Label = %LevelLabel if has_node("%LevelLabel") else null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_connect_game_manager()
	call_deferred("_connect_player")
	update_lives(3)
	update_coins(0)
	update_keys([])
	update_special(false)


func _process(delta: float) -> void:
	if _timer_running:
		_elapsed_time += delta
		if _time_label:
			_time_label.text = _format_time(_elapsed_time)


# --- Public Functions ---

## Updates the lives display in the HUD with graphical hearts.
func update_lives(count: int) -> void:
	if _heart1:
		_heart1.texture = TEX_HEART_RED if count >= 1 else TEX_HEART_GRAY
	if _heart2:
		_heart2.texture = TEX_HEART_RED if count >= 2 else TEX_HEART_GRAY
	if _heart3:
		_heart3.texture = TEX_HEART_RED if count >= 3 else TEX_HEART_GRAY


## Updates the coin count display in the HUD.
func update_coins(count: int) -> void:
	if _coins_label:
		_coins_label.text = "🪙 %d" % count


## Updates the key collection indicators in the HUD.
func update_keys(collected: Array) -> void:
	if _keys_label:
		_keys_label.text = "🔑 %d" % collected.size()


## Updates the special object indicator in the HUD.
func update_special(found: bool) -> void:
	if _special_label:
		_special_label.text = "⭐ SI" if found else "⭐ --"


## Sets the level name and country name displayed on the HUD.
func set_level_info(level_name: String, country_name: String) -> void:
	if _level_label:
		_level_label.text = level_name + " - " + country_name


## Resets the elapsed time to zero.
func reset_time() -> void:
	_elapsed_time = 0.0
	if _time_label:
		_time_label.text = _format_time(0.0)


## Returns the current elapsed time in seconds.
func get_elapsed_time() -> float:
	return _elapsed_time


# --- Private Functions ---

func _format_time(time_seconds: float) -> String:
	var total_seconds: int = int(time_seconds)
	var minutes: int = total_seconds / 60
	var seconds: int = total_seconds % 60
	return "⏱ %02d:%02d" % [minutes, seconds]


## Connects to GameManager's game_state_changed signal to pause/resume timer.
func _connect_game_manager() -> void:
	var game_manager := _get_game_manager()
	if game_manager:
		game_manager.game_state_changed.connect(_on_game_state_changed)


## Connects to the player's signals for real-time HUD updates.
func _connect_player() -> void:
	_player = _find_player()
	if _player == null:
		return

	if _player.has_signal("life_count_changed"):
		_player.life_count_changed.connect(_on_player_life_count_changed)
	if _player.has_signal("coin_collected"):
		_player.coin_collected.connect(_on_player_coin_collected)
	if _player.has_signal("key_collected"):
		_player.key_collected.connect(_on_player_key_collected)
	if _player.has_signal("special_collected"):
		_player.special_collected.connect(_on_player_special_collected)


## Handles game state changes to stop/resume the timer during QUESTION state.
func _on_game_state_changed(new_state: int) -> void:
	var game_manager := _get_game_manager()
	if game_manager == null:
		return

	if new_state == game_manager.GameState.QUESTION:
		_timer_running = false
	else:
		_timer_running = true


## Handles the player life count changed signal.
## Parameters:
##   new_count: int - the updated number of lives.
func _on_player_life_count_changed(new_count: int) -> void:
	update_lives(new_count)


## Handles the player coin collected signal.
## Parameters:
##   total: int - the updated total coins.
func _on_player_coin_collected(total: int) -> void:
	update_coins(total)


## Handles the player key collected signal.
## Parameters:
##   key_id: String - the ID of the collected key.
func _on_player_key_collected(key_id: String) -> void:
	if _player:
		update_keys(_player.get_keys_collected())
	else:
		# Fallback: increment based on the signal alone.
		var current_text: String = _keys_label.text
		var count: int = current_text.get_slice(":", 1).strip_edges().to_int() + 1
		_keys_label.text = "Keys: " + str(count)


## Handles the player special collected signal.
func _on_player_special_collected() -> void:
	update_special(true)


## Finds the player node in the current scene tree.
func _find_player() -> Node:
	var players: Array[Node] = get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		return players[0]
	return null


## Returns a reference to the GameManager autoload, or null if not available.
func _get_game_manager() -> Node:
	if has_node("/root/GameManager"):
		return get_node("/root/GameManager")
	return null
