extends Node

func _ready() -> void:
	print("AUTOLOAD_PROBE: THXKit=", THXKit != null, " kpath=", THXKit.kpath("res://addons/thx_gamekit/data/chapters.csv"))
	get_tree().quit()
