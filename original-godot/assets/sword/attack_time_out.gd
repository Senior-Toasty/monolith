extends Timer








func _ready():
	pass







func _on_attack_time_out_timeout():
	get_parent().current_state = get_parent().state.IDLE
