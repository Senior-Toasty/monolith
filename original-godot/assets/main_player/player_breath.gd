extends AnimatedSprite








func _ready():
	self.play("default")
	yield(self, "animation_finished")
	queue_free()
