extends KinematicBody2D
class_name enemy_class

onready var player = get_tree().get_nodes_in_group("player")

export var max_health: int = 3
onready var health = max_health
export var damage: int = 1
export var speed: float = 40
var acceleration: float = 600

var velocity: Vector2 = Vector2.ZERO
var direction: Vector2 = Vector2.ZERO

var attacking: bool = false
var dead: bool = false
var spawned: bool = false

onready var sprite: AnimatedSprite = $sprite

onready var tween: Tween = $Tween

onready var hurt_area: Area2D = $hurt_area
onready var hurt_collision: CollisionShape2D = $hurt_area / hurt_collision

onready var attack_area: Area2D = $attack_area
onready var attack_collision: CollisionShape2D = $attack_area / attack_collision

onready var attack_timer: Timer = $attack_timer
onready var walk_timer: Timer = $walk_timer
onready var idle_timer: Timer = $idle_timer
onready var stun_timer: Timer = $stun_timer

onready var hit_sound: AudioStreamPlayer = $hit_sound



func _ready():
	_spawn_enemy()

func _spawn_enemy():
	tween.interpolate_property(sprite, "modulate", Color(1, 1, 1, 0), Color(3, 3, 3, 3), 0.16, Tween.TRANS_BACK, Tween.EASE_OUT)
	tween.interpolate_property(sprite, "modulate", Color(3, 3, 3, 3), Color(1, 1, 1, 1), 0.3, Tween.TRANS_BACK, Tween.EASE_IN_OUT, 0.16)
	tween.interpolate_property(sprite, "scale", Vector2(1, 1), Vector2(1.2, 1.2), 0.16, Tween.TRANS_BACK, Tween.EASE_OUT)
	tween.interpolate_property(sprite, "scale", Vector2(1.2, 1.2), Vector2(1, 1), 0.3, Tween.TRANS_BACK, Tween.EASE_IN_OUT, 0.16)
	tween.start()
	yield(tween, "tween_all_completed")
	spawned = true

func _on_hurt_area_area_entered(area):
	sprite.material.set_shader_param("enable_effect", true)
	hit_sound.pitch_scale = rand_range(0.7, 1.2)
	hit_sound.play()
	health -= area.get_parent().damage
	var area_direction = Vector2(cos(area.get_parent().rotation), sin(area.get_parent().rotation))
	velocity += area_direction
	yield(get_tree().create_timer(0.2), "timeout")
	sprite.material.set_shader_param("enable_effect", false)
	if health <= 0:
		_death()

func _death():
	dead = true
	tween.stop_all()
	tween.remove_all()
	hurt_collision.set_deferred("disabled", true)
	tween.interpolate_property(sprite, "modulate", sprite.modulate, Color(1, 1, 1, 0), 0.3)
	tween.start()
	yield(tween, "tween_all_completed")
	queue_free()
	

