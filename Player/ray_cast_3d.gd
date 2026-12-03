extends RayCast3D

var detected_interactable
var det_int_parent
var det_int_transform

@onready var object_holder: Node3D = $"../ObjectHolder"

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("hold"):
		object_pickup()
	if Input.is_action_just_released("hold"):
		object_release()
	
	detected_interactable = _detect_interactable()

func _detect_interactable() -> Node3D:
	if is_colliding():
		var collider_object = get_collider()
		if collider_object.is_in_group("interactable"):
			print("found ", collider_object)
			return collider_object
		if collider_object.get_parent().is_in_group("interactable"):
			print("found ", collider_object)
			return collider_object.get_parent()
		if collider_object.get_parent().get_parent().is_in_group("interactable"):
			print("found ", collider_object)
			return collider_object.get_parent().get_parent()
	return null

func object_pickup() -> void:
	if detected_interactable != null:
		det_int_parent = detected_interactable.get_parent()
		det_int_transform = detected_interactable.transform
		detected_interactable.reparent(object_holder)
		detected_interactable.owner = object_holder
		detected_interactable.transform = Transform3D.IDENTITY
	pass

func object_release() -> void:
	if object_holder.get_child_count() != 0 and object_holder.get_child(0).is_in_group("interactable"):
		var object_to_release = object_holder.get_child(0)
		object_to_release.reparent(det_int_parent)
		object_to_release.owner = det_int_parent
		object_to_release.transform = det_int_transform
	pass

func get_detected_interactable():
	return detected_interactable
