extends Timer








func _ready():
	pass







func _on_attack_timer_timeout():
	if Input.is_action_pressed("attack"):
		get_parent().queue_attack = true
	get_parent().currently_attacking = false

