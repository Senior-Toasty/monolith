extends KinematicBody2D

onready var sprite: AnimatedSprite = $sprite

onready var wall_collision: CollisionShape2D = $collision

onready var player_hurt_area: Area2D = $health_area
onready var player_hurt_collision: CollisionShape2D = $health_area / CollisionShape2D
onready var floor_area: Area2D = $floor_area

onready var breath_timer: Timer = $timers / breath_timer
onready var dust_timer: Timer = $timers / dust_timer
onready var dash_effect_timer: Timer = $timers / dash_effect_timer
onready var can_dash_timer: Timer = $timers / can_dash_timer
onready var invul_timer: Timer = $timers / invul_timer

onready var sword_resting_position: Position2D = $sword_resting_position
onready var fall_tween: Tween = $fall_tween

onready var pivot_point: Node2D = $pivot_point
onready var pivot_end: Position2D = $pivot_point / pivot_end
onready var attack_1_pos: Position2D = $pivot_point / attack_1_pos
onready var attack_2_pos: Position2D = $pivot_point / attack_2_pos
onready var attack_3_pos: Position2D = $pivot_point / attack_3_pos

var swing_direction: Vector2 = Vector2.ZERO
var swing_speed: float = 0

var velocity: Vector2 = Vector2.ZERO
var input_vector: Vector2 = Vector2.ZERO

var speed: float = 85
var accel = speed * 10
var friction = speed * 10

var can_be_hurt: bool = true

var last_known_safe_position: Vector2 = Vector2(85, - 45)
var can_dash: bool = true
var dashing: bool = false
var dash_speed: float = 120.0
var dash_direction: Vector2 = Vector2.ZERO

var swinging: bool = false

var falling: bool = false

var can_cleanse: bool = false
var cleanse_node: Node2D

var dead: bool = false


func _ready():
	pass
func _input(_event):
	if Input.is_action_just_pressed("dash"):
		if not can_dash:
			return
		if dashing:
			return
		if falling:
			return
		if swinging:
			return
		if input_vector == Vector2.ZERO:
			return
		if GlobalStats.dashes > 0:
			_dash()

func _process(delta):
	if dead:
		sprite.play("idle")
		return
	_movement_input()
	_player_animations()
	_player_movement(delta)
	_player_dust_effects()
	_player_direction()

func _movement_input():
	input_vector.x = Input.get_action_strength("movement_right") - Input.get_action_strength("movement_left")
	input_vector.y = (Input.get_action_strength("movement_down") - Input.get_action_strength("movement_up")) / 2
	input_vector = input_vector.normalized()

func _player_animations():
	if dashing:
		return
	if falling:
		return
	if swinging:
		sprite.play("idle")
		return
	
	if input_vector != Vector2.ZERO:

		sprite.play("walk")
	else:

		sprite.play("idle")

func _player_dust_effects():
	if dashing:
		dust_timer.stop()
		return
	if swinging:
		dust_timer.stop()
		return
	if input_vector != Vector2.ZERO:
		if dust_timer.time_left <= 0:
			dust_timer.start()
		breath_timer.stop()
	else:
		dust_timer.stop()
		if breath_timer.time_left <= 0:
			breath_timer.start()
	
func _player_movement(delta):
	if falling:
		return
	if swinging:
		velocity = velocity.move_toward(swing_direction * swing_speed, 100)
		velocity = move_and_slide(velocity)
		if swing_speed > 0:
			swing_speed -= 500 * delta
	if dashing:
		if dash_speed > 0:
			dash_speed -= speed * delta * 6.5
		velocity = velocity.move_toward(dash_direction * dash_speed, 100)
		velocity = move_and_slide(velocity)
		return
	
	if input_vector != Vector2.ZERO:
		velocity = velocity.move_toward(input_vector * speed, accel * delta)
	else:
		

		velocity = velocity.move_toward(Vector2.ZERO, friction * delta)
	velocity = move_and_slide(velocity)

func _player_direction():
	if dashing:
		return
	if swinging:
		if pivot_end.global_position.x > sprite.global_position.x:
			sprite.flip_h = false
		elif pivot_end.global_position.x < sprite.global_position.x:
			sprite.flip_h = true
	if input_vector.x > 0:
		sword_resting_position.position.x = - 10
		sprite.flip_h = false
	elif input_vector.x < 0:
		sprite.flip_h = true
		sword_resting_position.position.x = 10


func _dash():

	sprite.material.set_light_mode(CanvasItemMaterial.LIGHT_MODE_UNSHADED)
	if GlobalStats.dashes <= 0:
		return
	GlobalStats._spend_dash()
	last_known_safe_position = global_position
	dashing = true
	can_dash = false
	dash_direction = input_vector
	dash_speed = speed * 3.75
	sprite.play("dash")
	dash_effect_timer.interations = 0
	dash_effect_timer.start()
	self.set_collision_layer_bit(4, false)
	player_hurt_collision.set_deferred("disabled", true)
	yield(sprite, "animation_finished")
	self.set_collision_layer_bit(4, true)
	player_hurt_collision.set_deferred("disabled", false)
	sprite.material.set_light_mode(CanvasItemMaterial.LIGHT_MODE_NORMAL)
	can_dash = true
	dash_effect_timer.stop()
	sprite.playing = true
	dashing = false

func _forced_dash():
	sprite.material.set_light_mode(CanvasItemMaterial.LIGHT_MODE_UNSHADED)
	if GlobalStats.dashes <= 0:
		return
	GlobalStats._spend_dash()
	last_known_safe_position = global_position
	dashing = true
	can_dash = false
	dash_direction = Vector2(0.89, - 0.44)
	dash_speed = speed * 3.75
	sprite.play("dash")
	dash_effect_timer.interations = 0
	dash_effect_timer.start()
	self.set_collision_layer_bit(4, false)
	player_hurt_collision.set_deferred("disabled", true)
	yield(sprite, "animation_finished")
	self.set_collision_layer_bit(4, true)
	player_hurt_collision.set_deferred("disabled", false)
	sprite.material.set_light_mode(CanvasItemMaterial.LIGHT_MODE_NORMAL)
	can_dash = true
	dash_effect_timer.stop()
	sprite.playing = true
	dashing = false
	
	
func _player_fell():
	falling = true
	if last_known_safe_position == null:
		falling = false
		return
	else:
		_fall_damage()
	
func _fall_damage():
	_fall_tween()
	yield(fall_tween, "tween_all_completed")
	self.global_position = last_known_safe_position
	self.scale = Vector2(1, 1)
	self.modulate = Color(1, 1, 1, 1)
	GlobalStats._player_damage(1)
	_camera_shake(10)
	sprite.play("awaken")
	yield(sprite, "animation_finished")
	falling = false

func _damage(damage: int):
	if can_be_hurt:
		can_be_hurt = false
		GlobalStats._player_damage(damage)
		_camera_shake(10)
		invul_timer._invulerable()

func _fall_tween():
	fall_tween.interpolate_property(self, "scale", self.scale, Vector2(0.1, 0.1), 0.2)
	fall_tween.interpolate_property(self, "modulate", Color(1, 1, 1, 1), Color(1, 1, 1, 0), 0.1, Tween.TRANS_LINEAR, Tween.EASE_IN, 0.1)
	fall_tween.start()


func _camera_shake(amount):
	for i in get_tree().get_nodes_in_group("camera"):
		i._camera_shake(amount)


func _on_health_area_area_entered(area):
	var incoming_damage = area.get_parent().damage
	_damage(incoming_damage)
