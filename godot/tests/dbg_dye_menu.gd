extends Node
## Kıyafet boyama: genişletilmiş renkler + "Orijinal Renge Dön" düğmesi; boyanır, düğmeyle eski rengine döner
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "uchiha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.15, 0.2, 0.33), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.25, 0.45, 0.8), "village": "konoha", "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	var pr = Game.profile
	var g: Dictionary = Gear.equipped(pr, "set")
	var it0: Dictionary = Gear.item(g["id"])
	print("DYE set=", g["id"], " c1=", g["c1"], " kanon=", Gear._hex(it0.get("c1", Color.WHITE)))
	g["c1"] = Color(0.85, 0.35, 0.6).to_html(false)
	g["dyed_c1"] = true
	main._pause()
	Menus._eq_slot = "set"
	Menus.ninja_menu(main, "wardrobe")
	await _w(0.8)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/dye_0.png")
	var btn: Button = null
	for b in get_tree().root.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and (b.text == "Orijinal Renge Dön" or b.text == "Restore Original Color"):
			btn = b
	print("DYE düğme bulundu=", btn != null)
	if btn:
		btn.pressed.emit()
		await _w(0.8)
	var g2: Dictionary = Gear.equipped(pr, "set")
	print("DYE sonra c1=", g2["c1"], " boyalı=", g2.get("dyed_c1", false), " düğme kaldı=", get_tree().root.find_children("*", "Button", true, false).any(func(b): return is_instance_valid(b) and b.is_visible_in_tree() and b.text in ["Orijinal Renge Dön", "Restore Original Color"]))
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/dye_1.png")
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
