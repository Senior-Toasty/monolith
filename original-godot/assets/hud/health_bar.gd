extends HBoxContainer


onready var new_health_node: PackedScene = load("res://assets/hud/health/health_node.tscn")



func _ready():
	for i in self.get_children():
		i.queue_free()
	for i in GlobalStats.max_health:
		var health_node_instance = new_health_node.instance()
		self.add_child(health_node_instance)





func _increase_max_health():
	var instance_health = new_health_node.instance()
	self.add_child(instance_health)
	for i in get_children():
		i._heal()

func _player_damage(amount):
	var health_nodes = get_children()
	health_nodes.invert()
	for a in amount:
		for i in health_nodes:
			if i.healthy:
				i._hurt()
				break

func _player_heal():
	for i in get_children():
		if not i.healthy:
			i._heal()
