extends Node
## Kage defteri her sekmede ekrana sığıyor mu (sağdaki Ryō görünür mü)
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	Game.profile["rank"] = 6
	Lang.apply("en")
	var vw: float = get_viewport().get_visible_rect().size.x
	for t in ["gorev", "koy", "klan", "diplomasi", "olay", "kayit"]:
		KageDesk.open(t)
		await _w(0.6)
		var mx := 0.0
		var ryo := -1.0
		for c in get_tree().root.find_children("*", "Control", true, false):
			if c is Control and c.is_visible_in_tree():
				mx = maxf(mx, (c as Control).get_global_rect().end.x)
				if c is Label and "Ryō" in String(c.text) and ryo < 0.0:
					ryo = (c as Control).get_global_rect().end.x
		print("DW %s: ekran %.0f, en sağ %.0f, Ryō sağ kenar %.0f" % [t, vw, mx, ryo])
		if t == "diplomasi":
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/dw.png")
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
