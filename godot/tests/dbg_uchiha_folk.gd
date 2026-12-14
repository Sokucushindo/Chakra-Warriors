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
	# göz denetimi: klan üyesi işaretli sakinleri dövüşçüye çevir, gözünü yaz
	var CF = LazyFx.g("ClanFolk")
	var ns := 0; var nshar := 0
	for m in CF.members("konoha", "uchiha"):
		if int(CF.eye_of(m, "uchiha")[0]) > 0:
			nshar += 1
		ns += 1
	print("UF nufus=%d sharingan_uyanmis=%d" % [ns, nshar])
	var vs := []
	for n in main.find_children("*", "", true, false):
		if n is Villager and n.has_meta("clan_folk") and (n as Node3D).global_position.distance_to(sp) < 120.0:
			vs.append(n)
	print("UF klan_uyesi_isaretli=%d" % vs.size())
	for v in vs.slice(0, 6):
		if not is_instance_valid(v):
			continue
		var cf: Array = v.get_meta("clan_folk")
		var fp: Dictionary = CF.rec("konoha", "uchiha")["m"].get(String(cf[2]), {})
		var e = Crime.inst().attack(v)
		await get_tree().process_frame
		print("UF donusum %s rutbe=%d beklenen_goz=%s dusman=%s goz=%s" % [String(v.display) if is_instance_valid(v) else "?", int(fp.get("r", -1)), str(CF.eye_of(fp, "uchiha")), str(e != null), str(e.get_meta("eyes") if e and e.has_meta("eyes") else "-")])
	main.shot("uchiha_folk")
	get_tree().quit()
