extends Node2D


onready var landing_animation: AnimatedSprite = $landing_animation
onready var travel_spear: Sprite = $travel_spear
onready var shadow: Sprite = $shadow
onready var landed_spear: AnimatedSprite = $landed_spear


onready var damage_area: Area2D = $damage_area
onready var damage_collision: CollisionShape2D = $damage_area / damage_collision

onready var tween: Tween = $Tween

var travel_time: float = 1

var damage: int = 1



func _ready():
	_move_spear_down()


func _move_spear_down():
	tween.interpolate_property(travel_spear, "modulate", Color(1, 1, 1, 0), Color(1, 1, 1, 1), 0.8)
	tween.interpolate_property(travel_spear, "position:y", - 2000, 3, travel_time)
	tween.interpolate_property(shadow, "modulate", Color(1, 1, 1, 0), Color(1, 1, 1, 1), travel_time / 2)
	tween.interpolate_property(shadow, "position:y", shadow.position.y - 10, shadow.position.y, travel_time)
	tween.interpolate_property(shadow, "scale", Vector2(2, 2), Vector2(1, 1), travel_time, Tween.TRANS_LINEAR, Tween.EASE_IN)
	tween.start()
	yield(tween, "tween_all_completed")
	damage_collision.set_deferred("disabled", false)
	shadow.visible = false
	landed_spear.visible = true
	landing_animation.visible = true
	travel_spear.visible = false
	landing_animation.play("default")
	landed_spear.play(str(floor(rand_range(1, 5))))
	yield(landing_animation, "animation_finished")
	damage_collision.set_deferred("disabled", true)

	tween.interpolate_property(self, "modulate", Color(1, 1, 1, 1), Color(1, 1, 1, 0), 0.2, Tween.TRANS_LINEAR, Tween.EASE_IN, 3)
	tween.start()
	yield(tween, "tween_all_completed")
	queue_free()
	
