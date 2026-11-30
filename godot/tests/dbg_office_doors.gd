extends Node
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
	var KS = LazyFx.g("KageSummit")
	KS.D()["cur"] = {"host": "konoha", "items": [], "until": Aging.clock() + 999.0, "at": Aging.clock(), "arr": {}, "ann": {}}
	var dr: Dictionary = {}
	for it in Interact.items:
		if String(it.get("kind", "")) == "enter" and String(it.get("room", "")) in ["hokage", "kage"]:
			dr = it
	main.player.respawn(dr["pos"])
	await _w(1.0)
	Interiors.inst.enter(dr)
	await _w(5.0)
	var II = Interiors.inst
	var cam := Camera3D.new()
	main.add_child(cam)
	cam.global_position = II.L(0, 3.2, 12.5)
	cam.look_at(II.L(0, 1.2, 0.5))
	cam.current = true
	Hud.show_game_hud(false)
	await _w(1.0)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/office_doors.png")
	Hud.show_game_hud(true)
	cam.queue_free()
	for side in [["council_door", -4.5], ["summit_door", 4.5]]:
		main.player.global_position = II.L(side[1], 0.1, 1.6)
		await _w(0.5)
		var it = Interact.nearest(main.player.global_position)
		print("OD %s önünde: %s" % [side[0], String(it.get("kind", "yok"))])
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
