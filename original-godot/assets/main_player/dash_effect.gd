extends AnimatedSprite



onready var tween: Tween = $Tween



func _ready():
	_fade_out()


func _fade_out():
	tween.interpolate_property(self, "modulate", Color(1, 1, 1, 1), Color(1, 1, 1, 0), 0.3)

	tween.start()
	yield(tween, "tween_all_completed")
	queue_free()
