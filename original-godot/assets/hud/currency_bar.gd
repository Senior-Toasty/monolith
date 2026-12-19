extends HBoxContainer


onready var currency_label: Label = $currency_label


func _ready():
	pass


func _process(_delta):
	currency_label.text = str(GlobalStats.currency)
