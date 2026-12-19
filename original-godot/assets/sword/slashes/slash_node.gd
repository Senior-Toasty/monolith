extends Node2D

onready var sprite: AnimatedSprite = $sprite

onready var tween: Tween = $Tween

onready var light: Light2D = $Light2D

var damage: float = 1.0

onready var slash_collision_1: CollisionPolygon2D = $slash_1_area / slash_1_collision
onready var slash_collision_2: CollisionPolygon2D = $slash_2_area / slash_2_collision
onready var slash_collision_3: CollisionPolygon2D = $slash_3_area / slash_3_collision

onready var all_cameras = get_tree().get_nodes_in_group("camera")

onready var collision: Array = [
	slash_collision_1, 
	slash_collision_2, 
	slash_collision_3
]


func _attack(attack_varient):
	print(attack_varient)
	if attack_varient == 1:
		damage = damage * 1.5 * GlobalStats.damage_power
	elif attack_varient == 2:
		damage = damage * 2
	sprite.play("attack_" + str(attack_varient))
	collision[attack_varient].set_deferred("disabled", false)
	_fade_light_out()
	yield(sprite, "animation_finished")
	queue_free()

func _on_slash_1_area_body_entered(_body):
	print("hit")
	for i in all_cameras:
		i._camera_shake(9)
	

func _on_slash_1_area_area_entered(_area):
	print("hit")
	for i in all_cameras:
		i._camera_shake(9)


func _on_slash_2_area_body_entered(_body):
	for i in all_cameras:
		i._camera_shake(9)


func _on_slash_2_area_area_entered(_area):
	for i in all_cameras:
		i._camera_shake(9)


func _on_slash_3_area_body_entered(_body):
	for i in all_cameras:
		i._camera_shake(12)

func _on_slash_3_area_area_entered(_area):
	for i in all_cameras:
		i._camera_shake(12)

func _fade_light_out():
	tween.interpolate_property(light, "energy", light.energy, 0, 0.2)
	tween.start()







