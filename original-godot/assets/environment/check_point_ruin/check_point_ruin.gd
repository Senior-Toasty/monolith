extends Node2D

onready var floor_mark: AnimatedSprite = $floor_mark
onready var respawn_point: Position2D = $Position2D

var active: bool = false

func _ready():
	pass







func _on_Area2D_body_entered(body):
	if not active:
		var all_check_points = get_tree().get_nodes_in_group("check_point")
		for i in all_check_points:
			i._deactivate()
		self._activate()
		

func _activate():
	active = true
	floor_mark.play("on")
	GlobalStats.respawn_point = respawn_point.global_position

func _deactivate():
	active = false
	floor_mark.play("off")
