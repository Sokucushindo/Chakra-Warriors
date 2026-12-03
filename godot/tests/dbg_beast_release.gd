extends Node
## Discord: MS ile bağlanan canavar bırakılamıyordu. Bağlı + kaptaki canavarı sekmeden bırak (BR satırları)
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "uchiha", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await get_tree().create_timer(3.0).timeout
	Hud.close_dialog()
	TailedBeasts.beasts()["son_goku"] = {"state": "ms_bound", "trust": 0.0}
	TailedBeasts.beasts()["isobu"] = {"state": "sealed_jar", "trust": 0.0}
	Game.profile["beast_ms"] = ["son_goku"]
	Game.profile["beast_ms_pick"] = "son_goku"
	Menus.ninja_menu(main, "beasts")
	await get_tree().create_timer(1.0).timeout
	print("BR sekme acildi, havuz=%s" % [TailedBeasts.ms_pool()])
	var a = TailedBeasts.release_owned("son_goku")
	var b = TailedBeasts.release_owned("isobu")
	var c = TailedBeasts.release_owned("shukaku")
	Menus.ninja_menu(main, "beasts")
	await get_tree().create_timer(1.0).timeout
	print("BR birakildi: %s %s (yabani reddedildi=%s) | son_goku=%s isobu=%s | beast_ms=%s pick=%s" % [a, b, not c, TailedBeasts.beasts()["son_goku"]["state"], TailedBeasts.beasts()["isobu"]["state"], Game.profile["beast_ms"], Game.profile.get("beast_ms_pick", "-")])
	get_tree().quit()
