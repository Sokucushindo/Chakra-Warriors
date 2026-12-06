extends Node
## Mangekyō desen düzenleyici önizlemesi kare mi (anz.png elips): pencereye düzenleyiciyi kurar, önizleme boyutunu yazar + görüntü
func _ready() -> void:
	await get_tree().process_frame
	var cl = CanvasLayer.new()
	add_child(cl)
	var bg = ColorRect.new()
	bg.color = Color(0.1, 0.1, 0.12)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	cl.add_child(bg)
	var v = VBoxContainer.new()
	v.position = Vector2(40, 40)
	v.custom_minimum_size = Vector2(900, 0)
	cl.add_child(v)
	var d: Dictionary = Eyes.new_layer()
	d["edit_layer"] = 1
	Menus._ms_editor(null, v, d)
	await get_tree().create_timer(1.0).timeout
	for n in v.find_children("*", "ColorRect", true, false):
		if n.material is ShaderMaterial:
			print("MSP önizleme boyutu=%s" % str(n.size))
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/ms_prev.png")
	get_tree().quit()
