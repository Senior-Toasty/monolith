extends Timer








func _ready():
	pass







func _on_cleanse_animation_timer_timeout():
	get_parent().move_to_cleanse_pos = true
	print("cleanse animation moves to second phase: Cleanse Animation Timer Timmed out!")
	var cameras = get_tree().get_nodes_in_group("camera")
	for i in get_tree().get_nodes_in_group("camera"):
		i._camera_shake(10)

