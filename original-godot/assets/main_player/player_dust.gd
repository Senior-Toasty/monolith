extends AnimatedSprite








func _ready():
	self.play("dust_" + str(floor(rand_range(1, 3))))
	self.scale.x = rand_range(0.8, 1.2)
	self.scale.y = rand_range(0.9, 1.1)
	yield(self, "animation_finished")
	queue_free()
