extends CharacterBody3D

@onready var camera_3d: Camera3D = $Camera3D
@onready var character_mover: Node3D = $CharacterMover

@export var mouse_sensitivity_h = 0.25
@export var mouse_sensitivity_v = 0.15

@export var stick_sensitivity :float = 2.0
@export var zoom_stick_sensitivity :float = 0.5
@export var vertical_rot_smooth :float = 6.0
@export var down_pitch_limit :float = -1.2
@export var default_pitch :float = -0.7
@export var up_pitch_limit :float = -0.3
@export var zoom_pitch_increase :float = 0.4

var tween: Tween
@export var camera_reset_time :float = 0.5

const SPEED = 5.0
const JUMP_VELOCITY = 4.5

func _input(event):
	if event is InputEventMouseMotion:
		rotation_degrees.y -= event.relative.x * mouse_sensitivity_h
		camera_3d.rotation_degrees.x -= event.relative.y * mouse_sensitivity_v
		camera_3d.rotation_degrees.x = clamp(camera_3d.rotation_degrees.x, -90, 90)

func _physics_process(delta: float) -> void:
	var look_input := Input.get_vector("turn_left","turn_right","look_up","look_down")
	
	var final_stick_sensitivity = stick_sensitivity
	if Input.is_action_pressed("zoom"):
		final_stick_sensitivity = zoom_stick_sensitivity
	rotate_y(-look_input.x * final_stick_sensitivity * delta)
	
	if look_input.y == 0 and not Input.is_action_pressed("zoom"):
		reset_camera_vertical_rotation(default_pitch, camera_reset_time)
	else:
		tween.kill()

		if look_input.y < -0.1 and not Input.is_action_pressed("zoom"):
			var final_up_pitch = up_pitch_limit
			#if Input.is_action_pressed("zoom"):
				#final_up_pitch += zoom_pitch_increase
			reset_camera_vertical_rotation(final_up_pitch, camera_reset_time)
		
		if look_input.y > 0.1 and not Input.is_action_pressed("zoom"):
			var final_down_pitch = down_pitch_limit
			#if Input.is_action_pressed("zoom"):
				#final_down_pitch -= zoom_pitch_increase
			reset_camera_vertical_rotation(final_down_pitch, camera_reset_time)
	
	if Input.is_action_pressed("zoom"):
		camera_3d.rotate_x(-look_input.y * zoom_stick_sensitivity * delta)
		camera_3d.rotation.x = clamp(
			camera_3d.rotation.x, 
			down_pitch_limit - zoom_pitch_increase, 
			up_pitch_limit + zoom_pitch_increase
			)
		
	
	var input_dir = Input.get_vector("move_left", "move_right", "move_forwards", "move_backwards")
	var move_dir = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	
	if Input.is_action_pressed("hold"):
		move_dir = Vector3.ZERO
	
	character_mover.set_move_dir(move_dir)
	
	if Input.is_action_just_pressed("jump"):
		character_mover.jump()

func reset_camera_vertical_rotation(destination_value:float, duration: float = 0.5) -> void:
	# Kill any active tween to prevent overlapping animations
	if tween and tween.is_running():
		tween.kill()
		
	tween = create_tween()
	# Set easing for a smooth start and stop
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	
	# Tween only the X-axis (pitch/vertical rotation)
	tween.tween_property(camera_3d, "rotation:x", destination_value, duration)
