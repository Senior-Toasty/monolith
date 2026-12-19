extends Node2D


onready var pickup_collision: CollisionShape2D = $pickup_area / pickup_collision
onready var sound: AudioStreamPlayer = $AudioStreamPlayer
onready var sprite: Sprite = $Sprite
onready var tween: Tween = $Tween

var picked_up: bool = false
var move_to_player: bool = true
var target

onready var player = get_tree().get_nodes_in_group("player")


func _ready():
	tween.interpolate_property(sprite, "position:y", - 8, - 11, 1, Tween.TRANS_LINEAR, Tween.EASE_IN_OUT, 0.2)
	tween.interpolate_property(sprite, "position:y", - 11, - 8, 1, Tween.TRANS_LINEAR, Tween.EASE_IN_OUT, 1.4)
	tween.start()


func _process(delta):
	if move_to_player:
		self.global_position += ((player[0].global_position + Vector2(0, 10)) - self.global_position).normalized() * 120 * delta
	


func _on_pickup_area_body_entered(_body):
	picked_up = true
	pickup_collision.set_deferred("disabled", true)
	tween.stop_all()
	tween.remove_all()
	tween.repeat = false
	tween.interpolate_property(sprite, "modulate", Color(1, 1, 1, 1), Color(5, 5, 5, 0), 0.3, Tween.TRANS_BACK, Tween.EASE_IN)
	tween.start()
	GlobalStats.currency += 1
	sound.play()
	yield(tween, "tween_all_completed")
	yield(sound, "finished")
	queue_free()


func _on_drag_area_body_entered(body):
	if not picked_up:
		target = body
		move_to_player = true
