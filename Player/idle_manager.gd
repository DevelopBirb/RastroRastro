extends Node

@export var fade_out_time := 3.0
@export var fade_in_time := 0.3

@onready var silence_timer: Timer = $SilenceTimer
@onready var reset_timer: Timer = $ResetTimer
@onready var player: CharacterBody3D = get_parent()

var tween: Tween
var silenced := false


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.

func _input(event: InputEvent) -> void:
	var active := event is InputEventMouseMotion or event.is_pressed()
	if event is InputEventJoypadMotion:
		active = absf(event.axis_value) > 0.25  # ignore stick drift
	if not active:
		return
	silence_timer.start()  # restarts the countdown
	reset_timer.start()
	if silenced:
		silenced = false
		_fade(0.0, fade_in_time)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


func _on_silence_timer_timeout() -> void:
	silenced = true
	_fade(-80.0, fade_out_time)  # effectively silent

func _on_reset_timer_timeout() -> void:
	var marker := get_tree().get_first_node_in_group("reset_marker") as Node3D
	if marker == null:
		return
	player.global_position = marker.global_position
	player.rotation.y = marker.global_rotation.y
	player.velocity = Vector3.ZERO

func _fade(db: float, time: float) -> void:
	if tween:
		tween.kill()
	tween = create_tween()
	tween.tween_method(func(v: float) -> void: AudioServer.set_bus_volume_db(0, v),
		AudioServer.get_bus_volume_db(0), db, time)
