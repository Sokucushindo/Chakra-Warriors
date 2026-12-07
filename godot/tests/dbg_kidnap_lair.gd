extends Node
## Kaçırma kurtarma (Discord 2026-12-06): rehineli in görevi. Gir -> muhafızı yen -> rehineyi çözmeden çık -> mağara ağzı duruyor mu,
## geri girilince rehine orada mı; ağız silinip adım yeniden kurulunca (kayıttan dönüş) ağız geri geliyor mu. Çıktı "KID ..." satırları.
var main: Node


func _door() -> Dictionary:
	for it in Interact.items:
		if String(it.get("room", "")).begins_with("lair_"):
			return it
	return {}


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	main._start_new_game()
	await get_tree().create_timer(3.0).timeout
	Hud.close_dialog()
	if Interiors.inst.inside != "":
		Interiors.inst.exit()
		await get_tree().create_timer(2.0).timeout
	var spot = Missions._spot("konoha", 400, 700)
	var h = Missions._npc("rehine", "Kaçırılan Ume", "hostage")
	var m = {"title": "Kaçırılan Kız", "rank": "B", "village": "konoha", "giver": "Hokage", "hook": "", "brief": "Kaçırılan kızı kurtar.",
		"steps": [{"kind": "kill", "at": spot, "enemy": "rogue", "n": 2, "camp": true, "hostage": h, "text": "Muhafızları yen."},
			{"kind": "talk", "npc_id": "rehine", "text": "Rehineyi çöz.", "say": "Kurtarıcım!", "then": "follow"},
			{"kind": "goto", "at": spot, "text": "Dön."}]}
	Game.profile.erase("active_mission")
	Missions.accept(m)
	await get_tree().create_timer(0.8).timeout
	print("KID lair=", Missions.st.get("lair"), " door=", not _door().is_empty())
	var d = _door()
	main.player.global_position = d["out"]
	await get_tree().create_timer(1.5).timeout
	Interiors.inst.enter(d)
	await get_tree().create_timer(3.0).timeout
	var es = get_tree().get_nodes_in_group("fighters").filter(func(e): return e is Enemy and not e.is_dead())
	print("KID inside enemies=", es.size(), " step=", Missions.active().get("step"), " door=", not _door().is_empty(), " ref_in=", Interact.items.has(d), " same=", Interact.items.any(func(x): return is_same(x, d)), " d=", d)
	for e in Missions.step_nodes:
		if is_instance_valid(e) and e is Enemy:
			e.die({"attacker": main.player})
			if OS.get_environment("SLOW") != "":
				await get_tree().process_frame
			print("KID kill one step=", Missions.active().get("step"), " door=", not _door().is_empty())
	await get_tree().create_timer(3.0).timeout
	print("KID after kill step=", Missions.active().get("step"), " kind=", Missions._cur().get("kind"))
	var mo = (Missions.pickups + Missions.step_nodes).filter(func(x): return is_instance_valid(x) and x is Node and x.has_meta("lair_mouth"))
	print("KID mouths=", mo.size(), " intree=", mo.map(func(x): return x.is_inside_tree()), " door=", not _door().is_empty(), " lair_h=", Missions.active().has("lair_h"))
	Interiors.inst.exit()
	await get_tree().create_timer(2.5).timeout
	print("KID after exit inside=", Interiors.inst.inside, " door=", not _door().is_empty(), " step=", Missions.active().get("step"))
	d = _door()
	if not d.is_empty():
		Interiors.inst.enter(d)
		await get_tree().create_timer(3.0).timeout
		var hn = Missions.npcs.get("rehine")
		print("KID reenter inside=", Interiors.inst.inside, " hostage=", hn != null and is_instance_valid(hn), " vis=", hn.visible if hn != null and is_instance_valid(hn) else false,
			" dist=", main.player.global_position.distance_to(hn.global_position) if hn != null and is_instance_valid(hn) else -1.0)
		Interiors.inst.exit()
		await get_tree().create_timer(2.5).timeout
	# kayıttan dönüş benzetimi: ağız silinir, adım yeniden kurulur
	for x in Missions.pickups:
		if is_instance_valid(x) and x is Node and x.has_meta("lair_mouth"):
			x.free()
	Missions.pickups = Missions.pickups.filter(func(x): return is_instance_valid(x))
	await get_tree().process_frame
	print("KID mouth removed door=", not _door().is_empty())
	Missions._begin_step()
	await get_tree().create_timer(0.5).timeout
	print("KID rebuilt door=", not _door().is_empty())
	Missions.fail("test")
	await get_tree().create_timer(0.5).timeout
	print("KID after fail active=", not Missions.active().is_empty(), " door=", not _door().is_empty())
	get_tree().quit()
