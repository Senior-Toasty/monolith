extends Timer


onready var dust_node: PackedScene = load("res://assets/main_player/player_dust.tscn")


func _ready():
	pass







func _on_dust_timer_timeout():
	var dust_instance = dust_node.instance()
	get_parent().get_parent().get_parent().add_child(dust_instance)
	if get_parent().get_parent().sprite.flip_h:
		dust_instance.scale.x = - 1
	dust_instance.global_position = get_parent().global_position
