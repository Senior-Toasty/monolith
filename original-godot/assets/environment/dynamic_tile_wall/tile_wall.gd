extends RigidBody2D

onready var collision: CollisionPolygon2D = $CollisionPolygon2D
onready var reset_collision_timer: Timer = $reset_collision_timer

onready var check_collision_1: CollisionShape2D = $check_area / check_collision_1
onready var check_area: Area2D = $check_area


var overlapping_size: int



func _ready():
	pass

func _reset_collision():
	check_collision_1.set_deferred("disabled", true)
	reset_collision_timer.start()

func _collision_off():
	check_collision_1.set_deferred("disabled", true)


func _on_check_area_body_entered(_body):
	collision.set_deferred("disabled", true)


func _on_check_area_body_exited(_body):
	collision.set_deferred("disabled", false)



func _on_reset_collision_timer_timeout():
	pass




func _process(_delta):
	if check_area.get_overlapping_bodies().size() > 0:
		collision.set_deferred("disabled", true)
	elif check_area.get_overlapping_bodies().size() == 0:
		collision.set_deferred("disabled", false)
		
