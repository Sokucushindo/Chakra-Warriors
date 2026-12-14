extends Node
## Mangekyō desen editörü: Nokta Halkası 3 / 4 / 5 nokta önizlemesi
var main: Node
var M = preload("res://scripts/ui/menus.gd")


func _ready() -> void:
	await get_tree().process_frame
	var cl = CanvasLayer.new()
	cl.layer = 50
	add_child(cl)
	var bg = ColorRect.new()
	bg.color = Color(0.05, 0.05, 0.06)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	cl.add_child(bg)
	var h = HBoxContainer.new()
	h.position = Vector2(40, 40)
	cl.add_child(h)
	for bl in [1.5, 2.0, 2.5, 3.0]:
		var v = VBoxContainer.new()
		v.custom_minimum_size = Vector2(560, 0)
		h.add_child(v)
		var d = {"style": 26, "blades": bl, "curve": 0.0, "thick": 0.5, "inner": 0.1, "size": 0.5, "spin": 0.0}
		M._ms_editor_fill(v, d)
	await get_tree().create_timer(1.0).timeout
	await main.shot("msdot")
	get_tree().quit()
