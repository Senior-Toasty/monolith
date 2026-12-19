extends Timer

onready var dash_effect: PackedScene = load("res://assets/main_player/dash_effect.tscn")

var interations: int = 0

func _ready():
	pass







func _on_dash_effect_timer_timeout():
	var dash_effect_instance = dash_effect.instance()
	dash_effect_instance.frame = interations
	interations += 1
	get_parent().get_parent().get_parent().add_child(dash_effect_instance)
	dash_effect_instance.global_position = get_parent().get_parent().global_position
	if get_parent().get_parent().sprite.flip_h:
		dash_effect_instance.scale.x = - 1
