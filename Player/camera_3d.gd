extends Camera3D

var tween: Tween

var default_fov = 75.0
@export var zoom_fov = 30.0
@export var zoom_speed = 35.0
@export var smooth_speed := 12.0   

@onready var target_fov: float = fov



# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	default_fov = fov
	target_fov = default_fov


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	if Input.is_action_pressed("zoom"):
		target_fov = clampf(target_fov - zoom_speed * delta, zoom_fov, default_fov)
	else:
		target_fov = clampf(target_fov + zoom_speed * delta, zoom_fov, default_fov)
	
	var weight := 1.0 - exp(-smooth_speed * delta)
	fov = lerpf(fov, target_fov, weight)
