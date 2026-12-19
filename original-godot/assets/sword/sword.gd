extends Node2D

onready var slash_node: PackedScene = load("res://assets/sword/slashes/slash_node.tscn")

onready var cleanse_effect: AnimatedSprite = $sprite / cleanse_effect
onready var cleansing_area: Area2D
onready var cleansing_collision: CollisionShape2D = $cleanse_area / cleansing_collision

onready var tween: Tween = $Tween
onready var sprite: AnimatedSprite = $sprite

onready var attack_timer: Timer = $attack_timer
onready var attack_time_out: Timer = $attack_time_out

onready var cleanse_animation_timer: Timer = $cleanse_animation_timer

onready var woosh_sound: AudioStreamPlayer = $woosh_sound

onready var attack_data: Array = [
	[0.3, 50], 
	[0.4, 60], 
	[0.6, 100]
]

onready var player = get_tree().get_nodes_in_group("player")

var idle_tween: bool = false

var attack_iteration: int = 0
var currently_attacking: bool = false
var queue_attack: bool = false

var move_to_cleanse_pos: bool = false
var current_cleanse_node: Node2D = null

enum state{
	IDLE
	ATTACKING
	CLEANSING
}
var current_state = state.IDLE

func _ready():
	pass

func _input(_event):
	if Input.is_action_just_pressed("attack"):
		if GlobalStats.shop_showing:
			return
		if player[0].dashing:
			return
		if player[0].falling:
			return
		if current_state == state.ATTACKING:
			queue_attack = true
		elif current_state == state.IDLE:
			queue_attack = false
			current_state = state.ATTACKING
			_attack()
	if Input.is_action_just_pressed("cleanse"):
		if current_state == state.CLEANSING:
			return
		if player[0].dashing:
			return
		if player[0].falling:
			return
		if current_state == state.ATTACKING:
			return
		if player[0].can_cleanse:
			current_cleanse_node = player[0].cleanse_node
			current_state = state.CLEANSING
	if Input.is_action_just_pressed("return_sword"):
		if current_state == state.CLEANSING:
			_return_sword()
		
		


func _process(_delta):
	match current_state:
		state.IDLE:
			sprite.play("idle")
			_turn_off_cleanse_checks()
			queue_attack = false
			attack_iteration = - 1
			if not idle_tween:
				_idle_tween()
			_idle_sword_placement()
			player[0].swinging = false

		state.ATTACKING:
			if current_cleanse_node != null:
				if is_instance_valid(current_cleanse_node):
					current_cleanse_node.cleansing = false
			sprite.play("idle")
			_turn_off_cleanse_checks()
			_attack_sword_placement()
			player[0].swinging = true
			if currently_attacking:
				return
			if queue_attack:
				queue_attack = false
				_attack()


		state.CLEANSING:

			player[0].swinging = false
			queue_attack = false
			attack_iteration = - 1
			tween.stop_all()
			sprite.position.y = 0
			if current_cleanse_node == null:
				return
			if not is_instance_valid(current_cleanse_node):
				current_state = state.IDLE


			if not move_to_cleanse_pos:
				self.z_index = 1
				self.global_position = lerp(self.global_position, current_cleanse_node.sword_position.global_position - Vector2(0, 30), 0.05)
				sprite.rotation_degrees = lerp(sprite.rotation_degrees, 1260, 0.1)
				cleanse_effect.visible = false
			else:
				self.z_index = 0
				if not is_instance_valid(current_cleanse_node):
					current_state = state.IDLE
					return
				self.global_position = lerp(self.global_position, current_cleanse_node.sword_position.global_position, 0.5)
				sprite.rotation_degrees = lerp(sprite.rotation_degrees, 1080, 1)
				cleanse_effect.visible = true
				cleanse_effect.play("default")
				sprite.play("cleanse")
				current_cleanse_node.cleansing = true
			if current_cleanse_node.cleansed:
				current_state = state.IDLE
			if cleanse_animation_timer.time_left == 0:
				if move_to_cleanse_pos:
					return
				else:
					cleanse_animation_timer.start()
				
				

func _idle_tween():
	idle_tween = true
	tween.interpolate_property(sprite, "position:y", 0, - 3, 0.8, Tween.TRANS_LINEAR, Tween.EASE_IN_OUT, 0.6)
	tween.interpolate_property(sprite, "position:y", - 3, 0, 0.8, Tween.TRANS_LINEAR, Tween.EASE_IN_OUT, 1.8)
	tween.start()

func _idle_sword_placement():
	self.global_position = lerp(self.global_position, player[0].sword_resting_position.global_position, 0.05)
	if player[0].input_vector.x > 0:
		sprite.rotation_degrees = lerp(sprite.rotation_degrees, - 20, 0.02)
	elif player[0].input_vector.x < 0:
		sprite.rotation_degrees = lerp(sprite.rotation_degrees, 20, 0.02)
	elif player[0].input_vector.x == 0:
		sprite.rotation_degrees = lerp(sprite.rotation_degrees, 0, 0.02)

func _attack_sword_placement():
	if attack_iteration == 0:
		self.global_position = lerp(self.global_position, player[0].attack_1_pos.global_position, 0.4)
		sprite.rotation_degrees = lerp(sprite.rotation_degrees, player[0].pivot_point.rotation_degrees - 45, 0.4)
	elif attack_iteration == 1:
		self.global_position = lerp(self.global_position, player[0].attack_2_pos.global_position, 0.4)
		sprite.rotation_degrees = lerp(sprite.rotation_degrees, player[0].pivot_point.rotation_degrees + 95, 0.4)
	elif attack_iteration == 2:
		self.global_position = lerp(self.global_position, player[0].attack_3_pos.global_position, 0.4)
		sprite.rotation_degrees = lerp(sprite.rotation_degrees, player[0].pivot_point.rotation_degrees + 90, 0.4)

func _attack():
	if not Input.is_action_pressed("attack"):
		return
	woosh_sound.pitch_scale = rand_range(0.6, 1.2)
	woosh_sound.play()
	currently_attacking = true
	if attack_iteration < 2:
		attack_iteration += 1
	else:
		attack_iteration = 0
	attack_timer.wait_time = attack_data[attack_iteration][0]
	attack_time_out.wait_time = attack_data[attack_iteration][0] + 0.05
	attack_timer.start()
	attack_time_out.start()
	_spawn_slash()
	_move_player()

func _spawn_slash():
	var slash_instance = slash_node.instance()
	get_parent().add_child(slash_instance)
	slash_instance._attack(attack_iteration)
	slash_instance.global_position = player[0].pivot_end.global_position
	slash_instance.rotation_degrees = player[0].pivot_point.rotation_degrees

func _move_player():
	var direction = (player[0].pivot_end.global_position - player[0].pivot_point.global_position).normalized()
	player[0].swing_direction = direction
	player[0].swing_speed = attack_data[attack_iteration][1]

func _turn_off_cleanse_checks():
	self.z_index = 0
	cleansing_collision.set_deferred("disabled", true)
	move_to_cleanse_pos = false
	cleanse_effect.visible = false
	
func _return_sword():
	current_state = state.IDLE
	current_cleanse_node.cleansing = false
	_turn_off_cleanse_checks()
