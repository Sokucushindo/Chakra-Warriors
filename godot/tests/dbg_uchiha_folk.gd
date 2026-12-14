extends Node
## Discord 2026-12-14: Uchiha mahallesinde sakin var mı (klan nüfusundan)
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	await main._start_new_game()
	await get_tree().create_timer(3.0).timeout
	Hud.close_dialog()
	if Interiors.inst and Interiors.inst.inside != "":
		await Interiors.inst.exit()
	Game.world.env.time_of_day = 0.42
	var VL = load("res://scripts/world/village_life.gd")
	var hs: Array = VL.sites.get("konoha", []).filter(func(s): return s["type"] == "clan_home")
	print("UF clan_home siteleri: %d  uchiha nufus=%d" % [hs.size(), LazyFx.g("ClanFolk").members("konoha", "uchiha").size()])
	if hs.is_empty():
		get_tree().quit()
		return
	var sp: Vector3 = hs[0]["pos"]
	sp.y = Game.terrain_height(sp.x, sp.z) + 0.5
	main.player.respawn(sp)
	await get_tree().create_timer(6.0).timeout
	sp.y = Game.ground_height(sp.x, sp.z) + 0.3
	main.player.respawn(sp)
	await get_tree().create_timer(25.0).timeout
	var names := []
	var VLn = null
	for n in main.find_children("*", "", true, false):
		if n.get_script() == VL:
			VLn = n
	print("UF koy=%s oyuncu=%s" % [str(VLn.current) if VLn else "?", str(main.player.global_position)])
	for n in main.find_children("*", "", true, false):
		if n is Villager and (n as Node3D).global_position.distance_to(sp) < 90.0:
			names.append("%s(%s)" % [String(n.display), String(n.role)])
	print("UF yakindaki kisiler %d: %s" % [names.size(), ", ".join(names)])
	main.shot("uchiha_folk")
	get_tree().quit()
