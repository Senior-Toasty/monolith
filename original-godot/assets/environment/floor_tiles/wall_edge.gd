extends RigidBody2D

onready var collision: CollisionShape2D = $CollisionShape2D
onready var check_area: Area2D = $check_area







func _ready():
	pass



func _on_check_area_area_entered(area):
	collision.set_deferred("disabled", true)


func _on_check_area_area_exited(area):
	collision.set_deferred("disabled", false)
