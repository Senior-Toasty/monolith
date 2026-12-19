extends Node2D


onready var sprite: AnimatedSprite = $AnimatedSprite


func _ready():
	sprite.play("default")
	yield(sprite, "animation_finished")
	queue_free()





