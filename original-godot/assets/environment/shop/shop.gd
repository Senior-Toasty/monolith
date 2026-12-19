extends Node2D

onready var floor_mark: AnimatedSprite = $floor_mark
onready var shop_area: Area2D = $shop_area
onready var shop_collision: CollisionShape2D = $shop_area / shop_collision
onready var tween: Tween = $Tween

onready var shop_pos: Position2D = $shop_pos
onready var shop_menu: Control = $shop_pos / shop_menu

onready var damage_button: Button = $shop_pos / shop_menu / HBoxContainer / VBoxContainer / damage / damage_button
onready var cleanse_button: Button = $shop_pos / shop_menu / HBoxContainer / VBoxContainer / cleanse / cleanse_button
onready var health_button: Button = $shop_pos / shop_menu / HBoxContainer / VBoxContainer2 / health / health_button
onready var dash_button: Button = $shop_pos / shop_menu / HBoxContainer / VBoxContainer2 / dash / dash_button

onready var damage_price_label: Label = $shop_pos / shop_menu / HBoxContainer / VBoxContainer / damage / damage_sprite / damage_pos / price_label
onready var cleanse_price_label: Label = $shop_pos / shop_menu / HBoxContainer / VBoxContainer / cleanse / cleanse_sprite / cleanse_pos / cleanse_price
onready var health_price_label: Label = $shop_pos / shop_menu / HBoxContainer / VBoxContainer2 / health / health_sprite / health_pos / health_price
onready var dash_price_label: Label = $shop_pos / shop_menu / HBoxContainer / VBoxContainer2 / dash / dash_sprite / health_pos2 / dash_price

var shop_showing: bool = false

func _ready():
	shop_showing = true
	_fade_out_shop()

func _process(_delta):
	damage_price_label.text = str(GlobalStats.damage_price)
	cleanse_price_label.text = str(GlobalStats.cleanse_price)
	health_price_label.text = str(GlobalStats.health_price)
	dash_price_label.text = str(GlobalStats.dash_price)

func _on_shop_area_body_entered(_body):
	GlobalStats.shop_showing = true
	_fade_in_shop()
	
func _on_shop_area_body_exited(_body):
	GlobalStats.shop_showing = false
	_fade_out_shop()

func _fade_in_shop():
	if not shop_showing:
		shop_showing = true
		tween.stop_all()
		tween.remove_all()
		tween.interpolate_property(shop_pos, "position:y", shop_pos.position.y, - 15, 0.4, Tween.TRANS_BACK, Tween.EASE_IN_OUT)
		tween.interpolate_property(shop_pos, "modulate", shop_pos.modulate, Color(1, 1, 1, 1), 0.4, Tween.TRANS_BACK, Tween.EASE_IN_OUT)
		tween.start()

func _fade_out_shop():
	if shop_showing:
		shop_showing = false
		tween.stop_all()
		tween.remove_all()
		tween.interpolate_property(shop_pos, "position:y", shop_pos.position.y, - 40, 0.4, Tween.TRANS_LINEAR, Tween.EASE_IN_OUT)
		tween.interpolate_property(shop_pos, "modulate", shop_pos.modulate, Color(1, 1, 1, 0), 0.4, Tween.TRANS_BACK, Tween.EASE_IN_OUT)
		tween.start()

func _on_damage_button_button_up():
	if GlobalStats.currency >= GlobalStats.damage_price:
		GlobalStats.currency -= GlobalStats.damage_price
		GlobalStats.damage_power += 0.2
		GlobalStats.damage_price += 1
		
func _on_cleanse_button_button_up():
	if GlobalStats.currency >= GlobalStats.cleanse_price:
		GlobalStats.currency -= GlobalStats.cleanse_price
		GlobalStats.cleanse_power += 1.5
		GlobalStats.cleanse_price += 1

func _on_health_button_button_up():
	if GlobalStats.currency >= GlobalStats.health_price:
		GlobalStats.currency -= GlobalStats.health_price
		GlobalStats._increase_max_health()
		GlobalStats.health_price += 1

func _on_dash_button_button_up():
	if GlobalStats.currency >= GlobalStats.dash_price:
		GlobalStats.currency -= GlobalStats.dash_price
		GlobalStats._increase_max_dash()
		GlobalStats.dash_price += 1



