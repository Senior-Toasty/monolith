extends Node2D

onready var sprite: AnimatedSprite = $AnimatedSprite
onready var collision: CollisionPolygon2D = $Area2D / CollisionPolygon2D
onready var player = get_tree().get_nodes_in_group("player")

var damage: int = 1
var hit: bool = false

var velocity: Vector2 = Vector2.ZERO
var speed: int = 220
var held: bool = true



func _ready():
	pass





func _process(delta):
	if held:
		self.rotation = (self.global_position - player[0].global_position).angle()
		velocity = (player[0].global_position - self.global_position).normalized()
		return

	if not hit:
		rotation = (velocity * - 1).angle()
		global_position += (velocity * delta * speed)
		

func _on_Area2D_area_entered(area):
	hit = true
	sprite.play("hit")
	yield(sprite, "animation_finished")
	queue_free()


func _on_Area2D_body_entered(body):
	hit = true
	if body.name == "main_player":
		body._damage(damage)
	
	sprite.play("hit")
	yield(sprite, "animation_finished")
	queue_free()
