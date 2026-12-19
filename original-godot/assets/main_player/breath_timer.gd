extends Timer


onready var breath_node: PackedScene = load("res://assets/main_player/player_breath.tscn")



func _ready():
	pass







func _on_breath_timer_timeout():
	var breath_instance = breath_node.instance()
	get_parent().get_parent().get_parent().add_child(breath_instance)
	breath_instance.global_position = get_parent().get_parent().global_position
	if get_parent().get_parent().sprite.flip_h:
		breath_instance.scale.x = - 1
