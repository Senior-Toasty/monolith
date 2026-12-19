extends StaticBody2D
class_name tile_class

onready var skill_shrine_scene: PackedScene = load("res://assets/environment/skill_shrine/skill_shrine_node.tscn")

onready var shop_scene: PackedScene = load("res://assets/environment/shop/shop.tscn")

onready var tween: Tween = $Tween
onready var pillar: Sprite = $pillar
export var hidden_start: bool = false

onready var wall_1: RigidBody2D = $edge_walls / wall_1
onready var wall_2: RigidBody2D = $edge_walls / wall_2
onready var wall_3: RigidBody2D = $edge_walls / wall_3
onready var wall_4: RigidBody2D = $edge_walls / wall_4

onready var edge_walls: Node2D = $edge_walls

onready var skill_shrine_pos: Position2D = $skill_shrine_pos
onready var shop_pos: Position2D = $shop_pos

onready var floor_collision: CollisionPolygon2D = $floor_collision

export var shrine_tile: bool = false
export var shop_tile: bool = false


func _ready():
	if hidden_start:
		for i in edge_walls.get_children():
			if i is RigidBody2D:
				pass
	else:
		if shrine_tile:
			_load_skill_shrine()
		if shop_tile:
			_load_shop()
	
		



func _fade_in(delay_amount):

	tween.interpolate_property(self, "modulate", Color(1, 1, 1, 0), Color(1, 1, 1, 1), 0.4, Tween.TRANS_BACK, Tween.EASE_IN_OUT, delay_amount)
	tween.start()
	yield(tween, "tween_all_completed")
	if shrine_tile:
		_load_skill_shrine()
	if shop_tile:
		_load_shop()
	

func _hide():
	self.modulate = Color(1, 1, 1, 0)


func _load_skill_shrine():
	var skill_instance = skill_shrine_scene.instance()
	var ysort = get_tree().get_nodes_in_group("ysort")
	ysort[0].add_child(skill_instance)
	skill_instance.global_position = skill_shrine_pos.global_position

func _load_shop():
	var shop_instance = shop_scene.instance()
	var ysort = get_tree().get_nodes_in_group("ysort")
	ysort[0].add_child(shop_instance)
	shop_instance.global_position = shop_pos.global_position
	
