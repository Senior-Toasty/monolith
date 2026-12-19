extends level_block_class

onready var enemy = load("res://assets/enemies/enemy_2/mumford.tscn")
onready var spawn_position: Position2D = $Position2D
onready var spawn_position2: Position2D = $Position2D2



func _ready():
	pass

func _level_effect():
	var enemy_instance = enemy.instance()
	var ysort = get_tree().get_nodes_in_group("ysort")
	ysort[0].call_deferred("add_child", enemy_instance)
	enemy_instance.global_position = spawn_position.global_position

	var enemy_instance1 = enemy.instance()
	ysort[0].call_deferred("add_child", enemy_instance1)
	enemy_instance1.global_position = spawn_position2.global_position
