extends Node3D

enum GameState{FREE, OBJECT}

var current_game_state := GameState.FREE
signal game_state_changed(new_state: GameState)


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	pass
	#Input.mouse_mode = Input.MOUSE_MODE_CAPTURED



func set_game_state(new_state: GameState) -> void:
	current_game_state = new_state
	game_state_changed.emit(new_state)
