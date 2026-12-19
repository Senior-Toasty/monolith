extends Node2D


onready var pickup_area: Area2D = $pickup_area
onready var pickup_collision: CollisionShape2D = $pickup_area / pickup_collision
onready var dash: Sprite = $dash
onready var tween: Tween = $Tween



func _ready():
	tween.interpolate_property(dash, "position:y", 0, - 4, 1, Tween.TRANS_LINEAR, Tween.EASE_IN_OUT, 0.2)
	tween.interpolate_property(dash, "position:y", - 4, 0, 1, Tween.TRANS_LINEAR, Tween.EASE_IN_OUT, 1.2)
	tween.start()





func _on_pickup_area_body_entered(body):
	pickup_collision.set_deferred("disabled", true)
	GlobalStats._increase_max_dash()
	queue_free()
