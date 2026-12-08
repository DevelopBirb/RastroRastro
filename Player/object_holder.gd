extends Node3D

@export var turn_speed = 2.0

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	if Input.is_action_pressed("hold"):
		var input_dir = Input.get_vector("move_left", "move_right", "move_forwards", "move_backwards")
		rotate_y(-input_dir.x * turn_speed * delta)
		rotate_x(input_dir.y * turn_speed * delta)
