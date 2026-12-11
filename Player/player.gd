
extends CharacterBody3D
 
@onready var camera_3d: Camera3D = $Camera3D
@onready var character_mover: Node3D = $CharacterMover
@onready var camera_reset_timer: Timer = $CameraResetTimer
 
@export var mouse_sensitivity_h := 0.25
@export var mouse_sensitivity_v := 0.15
 
@export_group("Stick look")
@export var stick_sensitivity := 1.0
@export var zoom_stick_sensitivity := 0.5
## Seconds to reach full look speed from standstill. Releasing the stick stops instantly.
@export var look_ramp_time := 0.25
 
@export_group("Pitch")
@export var down_pitch_limit := -1.2
@export var up_pitch_limit := -0.3
@export var zoom_pitch_increase := 0.4
@export var default_pitch := -0.7
## How quickly the pitch eases back inside the limits after zoom is released (higher = faster).
@export var pitch_limit_return_speed := 6.0
@export var cam_reset_duration := 0.5
 
const SPEED = 5.0
const JUMP_VELOCITY = 4.5
 
# The real camera pitch lives here; the camera node just mirrors it each frame.
var pitch := 0.0
# Current stick look speed in rad/s (x = yaw, y = pitch input).
var look_velocity := Vector2.ZERO
var reset_done := false
var tween: Tween
 
 
func _ready() -> void:
	pitch = camera_3d.rotation.x
	camera_reset_timer.one_shot = true
 
 
func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		rotation_degrees.y -= event.relative.x * mouse_sensitivity_h
		_add_pitch(-deg_to_rad(event.relative.y * mouse_sensitivity_v))
		camera_3d.rotation.x = pitch
		_cancel_camera_reset()
 
 
func _physics_process(delta: float) -> void:
	var look_input := Input.get_vector("turn_left", "turn_right", "look_up", "look_down")
	var zooming := Input.is_action_pressed("zoom")
 
	# --- Stick look: ramp up progressively, stop instantly ---
	var sens := zoom_stick_sensitivity if zooming else stick_sensitivity
	var accel := sens / maxf(look_ramp_time, 0.001)
	var target_velocity := look_input * sens
	look_velocity.x = _ramp_axis(look_velocity.x, target_velocity.x, accel, delta)
	look_velocity.y = _ramp_axis(look_velocity.y, target_velocity.y, accel, delta)
 
	rotate_y(-look_velocity.x * delta)
	_add_pitch(-look_velocity.y * delta)
 
	# When zoom is released the limits shrink. If the pitch is now outside them,
	# glide back to the nearest limit instead of snapping.
	var limits := _pitch_limits()
	var limited := clampf(pitch, limits.x, limits.y)
	if pitch != limited:
		pitch = lerpf(pitch, limited, 1.0 - exp(-pitch_limit_return_speed * delta))
		if absf(pitch - limited) < 0.001:
			pitch = limited
	camera_3d.rotation.x = pitch
 
	# --- Movement ---
	var input_dir := Input.get_vector("move_left", "move_right", "move_forwards", "move_backwards")
	var move_dir := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
 
	if Input.is_action_pressed("hold"):
		move_dir = Vector3.ZERO
 
	character_mover.set_move_dir(move_dir)
 
	if Input.is_action_just_pressed("jump"):
		character_mover.jump()
 
	# --- Auto pitch reset ---
	var has_input := zooming \
		or Input.is_action_pressed("hold") \
		or input_dir != Vector2.ZERO \
		or look_input != Vector2.ZERO
	if has_input:
		_cancel_camera_reset()
	elif not reset_done and camera_reset_timer.is_stopped():
		# Only start when stopped. Calling start() every frame restarts the
		# countdown each time, so it would never reach timeout.
		camera_reset_timer.start()
 
 
## Accelerates toward the target while pushing, but drops immediately when easing off or releasing.
func _ramp_axis(current: float, target: float, accel: float, delta: float) -> float:
	if is_zero_approx(target):
		return 0.0  # released: stop abruptly
	if signf(current) != signf(target):
		current = 0.0  # direction change restarts the ramp
	if absf(target) <= absf(current):
		return target  # easing off the stick: follow immediately
	return move_toward(current, target, accel * delta)
 
 
func _pitch_limits() -> Vector2:
	var extra := zoom_pitch_increase if Input.is_action_pressed("zoom") else 0.0
	return Vector2(down_pitch_limit - extra, up_pitch_limit + extra)
 
 
## Applies a pitch change without pushing further past a limit. If the pitch is already
## outside the limits (zoom just released) it may still move back toward them.
func _add_pitch(amount: float) -> void:
	var limits := _pitch_limits()
	pitch = clampf(pitch + amount, minf(limits.x, pitch), maxf(limits.y, pitch))
 
 
func _cancel_camera_reset() -> void:
	reset_done = false
	camera_reset_timer.stop()
	if tween and tween.is_valid():
		tween.kill()
 
 
func _on_camera_reset_timer_timeout() -> void:
	reset_done = true
	if tween and tween.is_valid():
		tween.kill()
	tween = create_tween()
	tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	# Tween the pitch variable (not the camera) so it stays the single source of truth.
	tween.tween_property(self, "pitch", default_pitch, cam_reset_duration)
