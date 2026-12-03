extends Node
## Aile sekmesi: soy ağacı + portreler (FT satırları, _tmp/family/*.png)
var main: Node
var cam: Camera3D


func _process(_dt: float) -> void:
	if cam and is_instance_valid(cam) and not cam.current:
		cam.current = true


func _shot(n: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../_tmp/family"))
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../_tmp/family/%s.png" % n))


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 98, "name": "Test Kenji", "gender": "m", "clan": "uchiha", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await get_tree().create_timer(3.0).timeout
	Hud.close_dialog()
	Kin.ensure()
	var lk = CharacterModel.default_look()
	lk["gender"] = "f"
	var sid = Friends.add_person("Kasumi", lk, 1, "spar", "konoha", Vector3.ZERO, "Eşin")
	Game.profile["spouse"] = sid
	var now = Time.get_unix_time_from_system()
	Game.profile["children"] = [{"name": "Uchiha Fuyuko", "gender": "f", "clans": ["uchiha"], "born": now - 99999.0}, {"name": "Uchiha Ren", "gender": "m", "clans": ["uchiha"], "born": now - 10.0}]
	# dünya yetimi: anne-babası kayıtsız (ölü) -> yetim; bağ 60 -> evlat edin
	var WK = LazyFx.g("WorldKin")
	var AD = LazyFx.g("Adoption")
	var wk = {"id": "kt1", "name": "Hyūga Sora", "female": false, "fa": "yok1", "mo": "yok2", "village": "konoha", "clan": "hyuga", "age": WK.KID_GROW * 0.4, "el": "suiton", "look": {"hair": "3a2a20", "eye": "dddddd"}}
	var wk2 = {"id": "kt2", "name": "Nara Mei", "female": true, "fa": "yok3", "mo": "yok4", "village": "konoha", "clan": "nara", "age": WK.KID_GROW * 0.3, "el": "doton", "look": {}}
	WK.D()["kids"]["kt1"] = wk
	WK.D()["kids"]["kt2"] = wk2
	print("FT yetimler: %s" % [AD.orphans("konoha").map(func(k): return k["name"])])
	AD.add_bond("kt1", 70)
	var v0 = Villager.new()
	v0.set_meta("orphan_kid", "kt1")
	print("FT secenekler: %s" % [AD.opts(v0).map(func(o): return o["label"])])
	AD.adopt(wk)
	print("FT evlat edinildi: cocuklar=%s yetimler=%s" % [Game.profile["children"].map(func(k): return k["name"]), AD.orphans("konoha").map(func(k): return k["name"])])
	print("FT uyeler: %s" % [LazyFx.g("FamilyTab").members().map(func(m): return "%s:%s(%d)" % [m["rel"], LazyFx.g("FamilyTab")._name(m), m["gen"]])])
	Menus.ninja_menu(main, "family")
	await get_tree().create_timer(5.0).timeout
	await _shot("aile")
	LazyFx.g("FamilyTab")._sel = sid
	Menus.ninja_menu(main, "family")
	await get_tree().create_timer(2.0).timeout
	await _shot("aile_es")
	Menus.ninja_menu(main, "relations")
	await get_tree().create_timer(1.5).timeout
	await _shot("iliskiler")
	Hud.close_dialog()
	main.resume()
	await get_tree().create_timer(0.5).timeout
	Game.world.env.time_of_day = 0.45
	var sp = AD._find_spot()
	Game.player.global_position = sp + Vector3(0, 1, -6)
	AD._t = 0.0
	await get_tree().create_timer(3.0).timeout
	print("FT yuva: nokta=%s dugum=%d" % [sp, AD.nodes.size()])
	cam = Camera3D.new()
	get_tree().current_scene.add_child(cam)
	cam.global_position = sp + Vector3(0, 2.6, -7)
	cam.look_at(sp + Vector3(0, 1, 0))
	cam.current = true
	await get_tree().create_timer(2.0).timeout
	await _shot("yuva")
	for n in AD.nodes:
		print("FT dugum %s rol=%s kafa=%s" % [n.display_override, n.role, n.look_extra.get("head_style", "-")])
	for n in AD.nodes:
		if n.has_meta("orphan_kid"):
			Game.player.global_position = n.global_position + Vector3(0, 0, 1)
			AD._start_tag(n, String(n.get_meta("orphan_kid")))
			await get_tree().create_timer(0.3).timeout
			Game.player.global_position = n.global_position
			await get_tree().create_timer(0.5).timeout
			print("FT kovalamaca bag=%d" % AD.bond(String(n.get_meta("orphan_kid"))))
			break
	get_tree().quit()
