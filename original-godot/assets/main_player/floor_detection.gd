extends Area2D



var ready: bool = false
onready var collision: CollisionShape2D = $CollisionShape2D


func _ready():
	self.set_collision_layer_bit(6, false)
	self.set_collision_layer_bit(6, true)
	yield(get_tree().create_timer(1), "timeout")
	ready = true


func _process(_delta):
	if not ready:
		return
	if self.get_overlapping_bodies().size() == 0:
		if get_parent().dashing == false and not get_parent().falling:
			get_parent()._player_fell()
	if self.get_overlapping_bodies().size() > 0:
		if self.get_overlapping_bodies()[0].modulate == Color(1, 1, 1, 0):
			if get_parent().dashing == false and not get_parent().falling:
				get_parent()._player_fell()
		
