@tool
extends EditorScenePostImport
var object_info = preload("res://Utils/object_info.tscn")

func _post_import(scene: Node) -> Object:
	print("POST IMPORT running on: ", scene.name)

	_add_objects_to_interactable_group(scene)
	_add_object_script_to_objects(scene, scene)
	
	return scene

func _add_objects_to_interactable_group(node : Node) -> void:
	for child in node.get_children():
		_add_objects_to_interactable_group(child)
	if node.name.begins_with("OBJ-"):
		node.add_to_group("interactable", true)

func _add_object_script_to_objects(node : Node, root : Node) -> void:
	for child in node.get_children():
		_add_object_script_to_objects(child, root)
	if node.name.begins_with("OBJ-"):
		var obj_info_instance = object_info.instantiate()
		node.add_child(obj_info_instance)
		obj_info_instance.owner = root
