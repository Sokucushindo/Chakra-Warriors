extends Node
## Ayarlar > Nasıl Yapılır sekmesi: pano + bir kart penceresi görüntüsü
var main: Node


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _ready() -> void:
	await _w(3.0)
	Menus.settings(func(): pass)
	await _w(1.0)
	Menus.settings_tab(-1)
	await _w(2.0)
	var hw0 = load("res://scripts/ui/howto.gd")
	var bsc: ScrollContainer = hw0._board_sc
	print("HOWTO pano ", bsc.size, " v_max=", bsc.get_v_scroll_bar().max_value, " h_max=", bsc.get_h_scroll_bar().max_value)
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_WHEEL_DOWN
	ev.pressed = true
	for i in 4:
		hw0._pan_input(ev)
	var mv := InputEventMouseMotion.new()
	hw0._drag = true
	mv.button_mask = MOUSE_BUTTON_MASK_LEFT
	mv.relative = Vector2(-600, 0)
	hw0._pan_input(mv)
	hw0._drag = false
	await _w(0.5)
	print("HOWTO kaydi v=", bsc.scroll_vertical, " h=", bsc.scroll_horizontal)
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/howto_pano.png")
	var hw = load("res://scripts/ui/howto.gd")
	var bd: Array = hw._load()
	hw._open(bd[8]["cards"][1], String(bd[8]["list"]), get_tree().root.find_children("*", "RichTextLabel", true, false)[0] if false else Control.new() if false else (get_tree().root.find_children("*", "ScrollContainer", true, false)[0] as Control))
	await _w(1.5)
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/howto_kart.png")
	get_tree().quit()
