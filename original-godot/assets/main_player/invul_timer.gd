extends Timer


onready var tween: Tween = $Tween



func _ready():
	pass


func _invulerable():
	self.wait_time = GlobalStats.invulnerable_time
	get_parent().get_parent().player_hurt_collision.set_deferred("disabled", true)
	self.start()
	_tween_invuln()

func _tween_invuln():
	tween.interpolate_property(get_parent().get_parent(), "modulate", Color(1, 1, 1, 1), Color(2, 2, 2, 0), 0.2, Tween.TRANS_LINEAR, Tween.EASE_IN)
	tween.interpolate_property(get_parent().get_parent(), "modulate", Color(2, 2, 2, 0), Color(1, 1, 1, 1), 0.2, Tween.TRANS_LINEAR, Tween.EASE_IN, 0.2)
	tween.start()

func _on_invul_timer_timeout():
	tween.stop_all()
	tween.remove_all()
	get_parent().get_parent().modulate = Color(1, 1, 1, 1)
	get_parent().get_parent().player_hurt_collision.set_deferred("disabled", false)
	get_parent().get_parent().can_be_hurt = true
	
