extends enemy_class

var spear_bullet: PackedScene = load("res://assets/enemies/enemy_2/vertical_spear/spear_vertical.tscn")
var stored_bullet

onready var beam_start: PackedScene = load("res://assets/enemies/enemy_2/mumford_bullet/beam_start/mumford_beam_start.tscn")

onready var bullet_spawn_pos: Position2D = $bullet_spawn_pos

onready var ground_pos_1: Position2D = $ground_pos_1
onready var ground_pos_2: Position2D = $ground_pos_2
onready var ground_pos_3: Position2D = $ground_pos_3

enum state{
	IDLE
	WALKING_TO_PLAYER
	WANDERING
	ATTACKING
	STUNNED
}
var current_state = state.IDLE


func _ready():
	pass

func _process(delta):
	if not spawned:
		return
	if dead:
		return
	_direction_check()
	match current_state:
		state.IDLE:
			sprite.play("idle")
			if idle_timer.time_left == 0:
				idle_timer.start()
		state.WALKING_TO_PLAYER:
			idle_timer.stop()
			sprite.play("walk")
			direction = (player[0].global_position - global_position).normalized()
			velocity = velocity.move_toward(direction * speed, acceleration)
			velocity = move_and_slide(velocity)
		state.WANDERING:
			sprite.play("walk")
			velocity = velocity.move_toward(direction * speed, acceleration)
			var collision = move_and_collide(velocity * delta)
			if collision:
						direction = direction.bounce(collision.normal)
		state.ATTACKING:
			idle_timer.stop()
			walk_timer.stop()
			sprite.play("attack")
			if attack_timer.time_left == 0:
				attack_timer.start()
				
				attack_collision.set_deferred("disabled", true)
				yield(sprite, "animation_finished")
				_spawn_beam_starts()
		state.STUNNED:
			sprite.play("stun")
			idle_timer.stop()
			walk_timer.stop()
			attack_timer.stop()
			stun_timer.stop()
			if stun_timer.time_left == 0:
				stun_timer.start()




func _direction_check():
	if current_state != state.ATTACKING:
		if direction.x > 0:
			sprite.flip_h = true
		else:
			sprite.flip_h = false
	elif current_state == state.ATTACKING:
		if player[0].global_position.x > self.global_position.x:
			sprite.flip_h = true
		else:
			sprite.flip_h = false

func _spawn_beam_starts():

	var beam_start_instance1 = beam_start.instance()
	get_parent().call_deferred("add_child", beam_start_instance1)
	beam_start_instance1.global_position = ground_pos_1.global_position

	var beam_start_instance2 = beam_start.instance()
	get_parent().call_deferred("add_child", beam_start_instance2)
	beam_start_instance2.global_position = ground_pos_2.global_position

	var beam_start_instance3 = beam_start.instance()
	get_parent().call_deferred("add_child", beam_start_instance3)
	beam_start_instance3.global_position = ground_pos_3.global_position

func _on_idle_timer_timeout():
	var move_chance = rand_range(0, 3)
	walk_timer.start()
	if move_chance >= 2:
		current_state = state.WALKING_TO_PLAYER
	else:
		direction = (player[0].global_position - global_position).normalized()
		current_state = state.WANDERING
		
func _on_walk_timer_timeout():
	current_state = state.IDLE
	attack_collision.set_deferred("disabled", false)


func _on_attack_area_body_entered(_body):
	idle_timer.stop()
	walk_timer.stop()
	current_state = state.ATTACKING


func _on_attack_timer_timeout():
	for i in 3:
		var bullet_instance = spear_bullet.instance()
		get_parent().add_child(bullet_instance)
		bullet_instance.global_position = player[0].global_position + Vector2(rand_range( - 45, 45), rand_range( - 40, 40))
	attacking = false
	_on_idle_timer_timeout()


func _on_stun_timer_timeout():
	current_state = state.IDLE
