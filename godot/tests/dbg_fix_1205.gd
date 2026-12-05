extends Node
## 2026-12-05 Discord düzeltmeleri: sığınak kurma modunda etkileşim, tanıdık ölümünde bağ cezası köye göre, elit jōnin tanışma, kaçakken hızlı seyahat
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 94, "name": "Test", "gender": "m", "clan": "nara", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	main._start_new_game()
	while main.loading != null:
		await get_tree().process_frame
	await get_tree().create_timer(3.0).timeout
	Hud.close_dialog()
	if Interiors.inst != null and Interiors.inst.inside != "":
		Interiors.inst.exit()
		await get_tree().create_timer(2.0).timeout
	var pl = Game.player
	# ---- 1) sığınak kurma modu: yakındaki kapı / dükkân / kişi F'yi alır, kurma yazısı yalnız boşta
	Game.profile["porg"] = {"name": "Test Örgütü", "goal": "kakurega", "funds": 0}
	LazyFx.g("PlayerOrg").build_start()
	await get_tree().create_timer(0.5).timeout
	var door := {}
	for it in Interact.items:
		if String(it.get("kind", "")) in ["enter", "shop", "board"] and pl.global_position.distance_to(it["pos"]) < 400.0:
			door = it
			break
	if not door.is_empty():
		pl.global_position = door["pos"] + Vector3(0.8, 0.5, 0)
		await get_tree().create_timer(0.5).timeout
		var n = Interact.nearest(pl.global_position)
		print("FIX1 kapida en_yakin=", n.get("kind", "-"), " (porg_build olmamali) yazı=", Hud.prompt_box.visible)
	else:
		print("FIX1 kapi bulunamadi")
	var c: Vector3 = Game.from_map(Vector2(Game.village("konoha")["x"], Game.village("konoha")["y"]))
	var far := c + Vector3(1800, 0, 1800)
	pl.global_position = Vector3(far.x, Game.terrain_height(far.x, far.z) + 1.0, far.z)
	await get_tree().create_timer(1.0).timeout
	print("FIX1 bosta en_yakin=", Interact.nearest(pl.global_position).get("kind", "-"), " (porg_build olmali)")
	LazyFx.g("PlayerOrg").build_cancel()
	Game.profile.erase("porg")
	# ---- 2) Suna'lı tanıdık ölünce yalnız Suna'lılar (ve ailesi) küser; Konoha'lı dost etkilenmez
	var F = LazyFx.g("Friends")
	var vic: String = F.add_person("Sabaku Kei", {"gender": "m"}, 1, "ninja", "suna", Vector3.ZERO)
	var su2: String = F.add_person("Sabaku Rin", {"gender": "f"}, 1, "ninja", "suna", Vector3.ZERO)
	var ko: String = F.add_person("Hoshi Ken", {"gender": "m"}, 1, "ninja", "konoha", Vector3.ZERO)
	var kin: String = F.add_person("Hoshi Aya", {"gender": "f"}, 1, "ninja", "konoha", Vector3.ZERO)
	F.all()[vic]["family"].append({"rel": "Karısı", "name": "Hoshi Aya", "alive": true, "fid": kin})
	for id in [su2, ko, kin]:
		F.all()[id]["bond"] = 40
	var gs := GDScript.new()
	gs.source_code = "extends Node3D\nfunc is_dead() -> bool:\n\treturn true\n"
	gs.reload()
	var dummy := Node3D.new()
	dummy.set_script(gs)
	get_tree().current_scene.add_child(dummy)
	var sc: Vector3 = Game.from_map(Vector2(Game.village("suna")["x"], Game.village("suna")["y"]))
	dummy.global_position = sc
	Crime.inst().victims.append({"node": dummy, "vid": "suna", "fid": vic, "civ": false, "dead": false})
	await get_tree().create_timer(1.5).timeout
	print("FIX2 suna_tanidik=", F.all()[su2]["bond"], " (10 olmali) konoha_dost=", F.all()[ko]["bond"], " (40 kalmali) olen_esi_konoha=", F.all()[kin]["bond"], " (0 olmali) olen=", F.all()[vic]["status"])
	# ---- 3) elit jōnin ile tanışma rütbeyi korur
	var wp: Dictionary = {}
	var vnode: Node = null
	for t in 30:
		for n in get_tree().get_nodes_in_group("talkers"):
			if n.has_meta("world_person") and not n.has_meta("friend_id"):
				var p = WorldPeople.get_p(String(n.get_meta("world_person")))
				if not p.is_empty() and not WorldPeople.is_rogue(p):
					wp = p; vnode = n
					break
		if vnode != null:
			break
		pl.global_position = Vector3(c.x + randf_range(-80, 80), Game.terrain_height(c.x, c.z) + 1.0, c.z + randf_range(-80, 80))
		await get_tree().create_timer(1.0).timeout
	if vnode != null:
		wp["rank"] = 3
		WorldDay.meet(vnode, true)
		var fid := String(vnode.get_meta("friend_id", ""))
		print("FIX3 kisi=", wp["name"], " dunya_rutbe=3 dost_rutbe=", F.all()[fid]["rank"] if F.all().has(fid) else "YOK", " (3 olmali: ", F.RANKS[3], ")")
	else:
		print("FIX3 dunya ninjasi bulunamadi")
	# ---- 4) kaçakken hızlı seyahat: neden yazıyor
	Orgs.flags()["rogue"] = true
	Orgs.flags()["rogue_from"] = "konoha"
	Menus.world_map(main)
	await get_tree().create_timer(1.0).timeout
	get_viewport().get_texture().get_image().save_jpg("D:/Naruto 3D Game/_tmp/fix_ft.jpg", 0.85)
	print("FIX4 goruntu alindi")
	get_tree().quit()
