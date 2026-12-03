extends Node
## Discord: hileyle göz verince kayıtta kalıyor mu? Hile gözü ver -> kaydet -> yükle -> takılı göz (CE satırları)
var main: Node


func _eyes() -> String:
	var s := ""
	for slot in ["sag_goz", "sol_goz"]:
		var g = Gear.equipped(Game.profile, slot)
		s += "%s=%s/%s " % [slot, String(g.get("id", "-")), str(g.get("lvl", "-"))]
	return s


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await get_tree().create_timer(3.0).timeout
	Hud.close_dialog()
	Cheats.give_eye(3, 2, 0)   # Mangekyō, iki göz
	await get_tree().create_timer(1.0).timeout
	print("CE verildi: %s jutsu_tensha=%s" % [_eyes(), (Game.profile.get("jutsu", []) as Array).has("tensha_fuin_amaterasu")])
	Game.save_game()
	Game.profile = {}
	await main.load_slot(98)
	await get_tree().create_timer(4.0).timeout
	print("CE yuklendi: %s jutsu_tensha=%s" % [_eyes(), (Game.profile.get("jutsu", []) as Array).has("tensha_fuin_amaterasu")])
	await get_tree().create_timer(65.0).timeout   # otomatik kayıt da geçsin
	Game.save_game()
	Game.profile = {}
	await main.load_slot(98)
	await get_tree().create_timer(3.0).timeout
	print("CE ikinci yukleme: %s" % _eyes())
	get_tree().quit()
