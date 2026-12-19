extends Node


var max_health: int = 3
onready var health: int = max_health
var currency: int = 0

var keyboard_and_mouse_support: bool = true

var respawn_point: Vector2 = Vector2.ZERO

var invulnerable_time: float = 2

var cleanse_power: float = 1.5
var damage_power: float = 1

var dash_recharge_time: float = 2
var max_dashes: int = 0
onready var dashes: int = max_dashes
var dead: bool = false

var damage_price: int = 1
var cleanse_price: int = 1
var health_price: int = 1
var dash_price: int = 1

var shop_showing: bool = false


func _increase_max_dash():
	max_dashes += 1
	dashes = max_dashes
	PlayerHud.dash_bar._increase_max_dash()

func _increase_max_health():
	max_health += 1
	PlayerHud.health_bar._increase_max_health()

func _ready():
	var player = get_tree().get_nodes_in_group("player")
	respawn_point = player[0].global_position

func _input(_event):
	if Input.is_action_just_released("controller_activation"):
		keyboard_and_mouse_support = false
	if Input.is_action_just_pressed("keyboard_mouse_activation"):
		keyboard_and_mouse_support = true

func _player_damage(amount: int):
	if dead:
		return
	health -= amount
	PlayerHud._player_damage(amount)
	get_tree().paused = true
	yield(get_tree().create_timer(0.2), "timeout")
	get_tree().paused = false
	if health <= 0:
		_game_over()
func _player_heal():
	health = max_health
	PlayerHud._player_heal()
	
func _spend_dash():
	dashes -= 1
	PlayerHud._spend_dash()

func _game_over():
	dead = true
	var player = get_tree().get_nodes_in_group("player")
	player[0].dead = true
	PlayerHud._game_over()
	
