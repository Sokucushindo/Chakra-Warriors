extends Node
## Discord 2026-12-16: maske (Shima / Tobi / ANBU) giyince gardırop önizlemesinde görünmüyor
var main: Node


func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/mask_%s.png" % n)


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "f", "clan": "", "element": "katon", "village": "konoha", "hair_style": "uzun", "hair": Color(0.6, 0.1, 0.5), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	main._start_new_game()
	while Game.player == null or not Game.player.is_inside_tree():
		await get_tree().create_timer(1.0).timeout
	await get_tree().create_timer(12.0).timeout
	var pr = Game.profile
	var hs := "ss_kinrin_yoroi"
	print("MASKSET ", hs)
	Gear.grant(pr, hs, "set")
	for id in ["shima_kamen", "yuz_017"]:
		Gear.grant(pr, id, "kafa")
		Gear.apply_look(pr)
		print("MASK0 ", id, " face_style=", pr["look"].get("face_style"), " hidden=", Gear.look_hidden(pr, "yuz"))
		if Game.player:
			Game.player.rebuild_model()
		print("MASK ", id, " face_style=", pr["look"].get("face_style"), " equip=", pr.get("equip", {}).get("kafa"), " head=", pr["look"].get("head_style"))
		Menus._eq_slot = "kafa"
		Menus.ninja_menu(main, "wardrobe")
		await get_tree().create_timer(2.0).timeout
		await _shot(id)
	get_tree().quit()
