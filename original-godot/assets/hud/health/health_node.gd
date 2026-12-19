extends Control


onready var health_sprite: AnimatedSprite = $health
onready var flash_sprite: AnimatedSprite = $flash
var healthy: bool = true



func _ready():
	pass


func _heal():
	health_sprite.play("full")
	flash_sprite.play("flash")
	healthy = true

func _hurt():
	flash_sprite.play("flash")
	health_sprite.play("empty")
	healthy = false
