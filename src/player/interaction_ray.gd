class_name InteractionRay
extends RayCast3D
## Detects interactable nodes on collision layer 3 (bit value 4).


func get_interactable() -> Node:
	if not is_colliding():
		return null
	var collider: Object = get_collider()
	if collider == null or not (collider is Node):
		return null
	var node: Node = collider
	if _is_valid_interactable(node):
		return node
	var parent: Node = node.get_parent()
	if parent != null and _is_valid_interactable(parent):
		return parent
	return null


func _is_valid_interactable(node: Node) -> bool:
	return node.has_method("get_interaction_prompt") or node.has_method("interact")
