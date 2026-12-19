extends HBoxContainer


onready var dash_node: PackedScene = load("res://assets/hud/dash/dash_node.tscn")



func _ready():
	for i in self.get_children():
		i.queue_free()
	for d in GlobalStats.max_dashes:
		var dash_node_instance = dash_node.instance()
		self.add_child(dash_node_instance)
		dash_node_instance.connect("dash_recharged", self, "_check_more_charges")

func _increase_max_dash():
	var dash_instance = dash_node.instance()
	self.add_child(dash_instance)
	dash_instance.connect("dash_recharged", self, "_check_more_charges")


func _spend_dash():
	_stop_all_charges()
	var all_dash_nodes = get_children()
	all_dash_nodes.invert()
	for i in all_dash_nodes:
		if i.spent == false:
			i._spend_dash()
			break
func _stop_all_charges():
	var all_dash_nodes = get_children()
	for i in all_dash_nodes:
		if i.charging:
			i._charge_interrupt()

func _check_more_charges():
	var all_dash_nodes = get_children()
	for i in all_dash_nodes:
		if i.spent:
			i._regen()
			break
