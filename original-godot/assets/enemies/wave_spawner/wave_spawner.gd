extends Node2D

onready var enemy_1: PackedScene
onready var enemy_2: PackedScene = load("res://assets/enemies/enemy_2/mumford.tscn")

var all_enemies: Array = [
	enemy_2
]

export var max_enemies: int = 16

var iterations: int = 0
var base_spawn_amount: int = 2


onready var spawn_positions: Array = $spawn_positions.get_children()
onready var spawn_position_holder: Node2D = $spawn_positions
onready var spawn_timer: Timer = $spawn_timer



func _ready():
	_clear_boxes()

func _start():
	_on_spawn_timer_timeout()
	spawn_timer.start()
	


func _clear_boxes():
	for i in spawn_position_holder.get_children():
		for o in i.get_children():
			if o is ColorRect:
				o.queue_free()
			

func _on_spawn_timer_timeout():
	var spawn_number: int = 0
	spawn_positions.shuffle()
	if get_parent().active:
		var enemies_in_game = get_tree().get_nodes_in_group("enemy")
		if enemies_in_game.size() >= max_enemies:
			return
		for i in (base_spawn_amount + iterations):
			_spawn_enemy(spawn_number)
			spawn_number += 1
			if spawn_number >= spawn_positions.size():
				spawn_number = 0
	if iterations < 6:
		iterations += 1


func _spawn_enemy(spawn_number):
	var enemies_in_game = get_tree().get_nodes_in_group("enemy")
	if enemies_in_game.size() >= max_enemies:
		return
	
	var instance_enemy = enemy_2.instance()
	var ysort = get_tree().get_nodes_in_group("ysort")
	ysort[0].call_deferred("add_child", instance_enemy)
	instance_enemy.global_position = spawn_positions[spawn_number].global_position
