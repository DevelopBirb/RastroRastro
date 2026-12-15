extends RayCast3D

# RastroRastro LED: UDP local, sin dependencias externas.
const LED_HOST := "127.0.0.1"
const LED_PORT := 5055
const LED_INTERVAL := 0.1

var led_udp := PacketPeerUDP.new()
var led_elapsed := 0.0
var led_last_state := -1

var detected_interactable
var det_int_parent
var det_int_transform

@onready var object_holder: Node3D = $"../ObjectHolder"
@onready var pickup_release_audio: AudioStreamPlayer3D = $"../../PickupReleaseAudio"
@onready var object_audio: AudioStreamPlayer3D = $"../../ObjectAudio"



@export var ring_angles_deg: Array[float] = [3.0, 7.0]  # cone half-angles of each ring
@export var rays_per_ring := 8

var side_rays: Array[RayCast3D] = []

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	led_udp.set_dest_address(LED_HOST, LED_PORT)
	_build_side_rays()

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("hold"):
		object_pickup()
	if Input.is_action_just_released("hold"):
		object_release()
	
	detected_interactable = _detect_interactable()
	_update_led(_delta)

func _build_side_rays() -> void:
	var reach := absf(target_position.z)  # main ray must point along -Z, e.g. (0, 0, -3)
	var player := _find_collision_ancestor()
	for angle in ring_angles_deg:
		var radius := tan(deg_to_rad(angle)) * reach
		for i in rays_per_ring:
			var a := TAU * i / rays_per_ring
			var ray := RayCast3D.new()
			ray.target_position = Vector3(cos(a) * radius, sin(a) * radius, target_position.z)
			ray.collision_mask = collision_mask
			ray.collide_with_areas = collide_with_areas
			ray.collide_with_bodies = collide_with_bodies
			if player:
				ray.add_exception(player)  # child rays don't get exclude_parent
			add_child(ray)
			side_rays.append(ray)

func _find_collision_ancestor() -> CollisionObject3D:
	var n := get_parent()
	while n != null and not n is CollisionObject3D:
		n = n.get_parent()
	return n as CollisionObject3D

func _detect_interactable() -> Node3D:
	# 1. The center ray always wins
	var center := _interactable_from(self)
	if center != null:
		return center

	# 2. Otherwise, among the side rays, take the object closest to the crosshair
	var forward := -global_basis.z
	var origin := global_position
	var best: Node3D = null
	var best_dot := -1.0
	for ray in side_rays:
		var target := _interactable_from(ray)
		if target == null:
			continue
		var d := forward.dot((target.global_position - origin).normalized())
		if d > best_dot:
			best_dot = d
			best = target
	return best

func _interactable_from(ray: RayCast3D) -> Node3D:
	if not ray.is_colliding():
		return null
	var target := _find_interactable(ray.get_collider() as Node)
	if target == null or target.get_parent() == object_holder:
		return null  # ignore the object you're already holding
	return target

func _find_interactable(node: Node) -> Node3D:
	while node != null:
		if node.is_in_group("interactable"):
			return node
		node = node.get_parent()
	return null

func _find_info(object : Node) -> Node3D:
	return object.get_node_or_null("ObjectInfo")

func object_pickup() -> void:
	if detected_interactable != null:
		det_int_parent = detected_interactable.get_parent()
		det_int_transform = detected_interactable.transform
		detected_interactable.reparent(object_holder)
		detected_interactable.owner = object_holder
		detected_interactable.transform = Transform3D.IDENTITY
		
		var obj_info = _find_info(detected_interactable)
		if obj_info:
			object_audio.stream = obj_info.object_sound
			object_audio.play()
			pickup_release_audio.stream = obj_info.pickup_sound
			pickup_release_audio.play()
			
			detected_interactable.scale = detected_interactable.scale * obj_info.hold_scale_factor
	pass

func object_release() -> void:
	if object_holder.get_child_count() != 0 and object_holder.get_child(0).is_in_group("interactable"):
		var object_to_release = object_holder.get_child(0)
		object_to_release.reparent(det_int_parent)
		object_to_release.owner = det_int_parent
		object_to_release.transform = det_int_transform
		
		var obj_info = _find_info(object_to_release)
		if obj_info:
			object_audio.stop()
			pickup_release_audio.stream = obj_info.release_sound
			pickup_release_audio.play()
	pass

func get_detected_interactable():
	return detected_interactable


# Envia los cambios inmediatamente y repite el estado como heartbeat.
func _update_led(delta: float) -> void:
	led_elapsed += delta
	var state := 1 if is_instance_valid(detected_interactable) else 0
	if state != led_last_state or led_elapsed >= LED_INTERVAL:
		var message := "1" if state == 1 else "0"
		led_udp.put_packet(message.to_utf8_buffer())
		led_last_state = state
		led_elapsed = 0.0


func _exit_tree() -> void:
	led_udp.put_packet("0".to_utf8_buffer())
	led_udp.close()
