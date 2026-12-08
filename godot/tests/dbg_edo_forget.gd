extends Node
## Edo Tensei sözleşme akışı (2026-12-08): DNA al -> tabut -> kurbanla bağla -> çağır -> kül/yeniden birleş (kap düşer) ->
## tabuta dön -> kurbansız yeniden çağır -> yok et. OUT=klasör (görüntüler).
var main: Node
var out := ""


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _shot(nm: String) -> void:
	await _w(0.3)
	await RenderingServer.frame_post_draw
	var im = get_viewport().get_texture().get_image()
	im.resize(960, int(960.0 * im.get_height() / im.get_width()))
	im.save_jpg(out + "/" + nm + ".jpg", 0.85)


func _person(lv: int, pos: Vector3) -> Enemy:
	var cands = WorldPeople.all().values().filter(func(q): return WorldPeople.alive(q) and int(q["rank"]) >= 1)
	cands.sort_custom(func(x, y): return absi(int(x["level"]) - lv) < absi(int(y["level"]) - lv))
	var wp: Dictionary = cands[randi() % 3]
	var a = WorldPeople.arch_of(wp)
	a["respawn"] = false
	a["no_world"] = true
	a.erase("world_person")
	var e := Enemy.new()
	e.setup(a)
	get_tree().current_scene.add_child(e)
	e.global_position = Vector3(pos.x, Game.ground_height(pos.x, pos.z) + 0.3, pos.z)
	e.home = e.global_position
	return e


func _ready() -> void:
	out = OS.get_environment("OUT")
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.3, 0.3, 0.35), "eye": Color(0.2, 0.4, 0.9), "skin": Color(0.96, 0.8, 0.66), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	Hud.close_dialog()
	if Interiors.inst and Interiors.inst.inside != "":
		Interiors.inst.exit()
		await _w(2.0)
	Cheats.set_on("god", true)
	Game.profile.erase("active_mission")
	Game.profile["learned"].append("kuchiyose_edo_tensei")
	var pl = main.player
	await _w(3.0)
	for k in 4:
		if Interiors.inst and Interiors.inst.inside != "":
			Interiors.inst.exit()
		await _w(2.5)
	print("EDO başlangıç oyuncu=%s" % pl.global_position)
	Game.world.env.time_of_day = 0.45
	var ET = LazyFx.g("EdoTensei")
	# 1) güçlü rakibi öldür: DNA + tabut
	var foe := _person(40, pl.global_position + pl.face_dir() * 6.0)
	await _w(1.5)
	print("EDO hedef: %s Güç %d" % [foe.display_name, foe.level])
	foe.team = "enemy_test"
	foe.hp = 1.0
	foe.hp = 0.0
	foe.die({"kind": "heavy", "attacker": pl})
	await _w(1.0)
	print("EDO 1a) ölü=%s" % str(not is_instance_valid(foe) or foe.dead))
	print("EDO 1) DNA=%d tabut0=%d ad=%s" % [ET.data()["dna"].size(), ET.slot_id(0), ET.body(ET.slot_id(0)).get("name", "")])
	# 2) kurbansız çağır: uyarı vermeli
	var pj = LazyFx.g("PathJutsu").get_pinst()
	pj.p_kuchiyose_edo_tensei(pl, null)
	await _w(1.5)
	print("EDO 2) kurbansız: sahada=%d kap=%d" % [ET.count_out(), ET.vessel(ET.slot_id(0))])
	# 3) kurban: canı %30 düşman
	var vic := _person(10, pl.global_position + pl.face_dir() * 5.0)
	await _w(1.5)
	vic.hp = vic.max_hp * 0.3
	vic.team = "enemy_test"
	print("EDO oyuncu=%s" % pl.global_position)
	print("EDO kurban: uzak=%.1f düşman=%s savaşçı=%s can=%.0f/%.0f ölü=%s" % [vic.global_position.distance_to(pl.global_position), str(Combat.hostile(pl, vic)), str(vic.is_in_group("fighters")), vic.hp, vic.max_hp, str(vic.dead)])
	pj.p_kuchiyose_edo_tensei(pl, null)
	await _w(3.5)
	var eb: Enemy = ET._alive(0)
	print("EDO 3) kurbanla: sahada=%d kap=%d kurban öldü=%s beden=%s" % [ET.count_out(), ET.vessel(ET.slot_id(0)), str(not is_instance_valid(vic) or vic.dead), eb.display_name if eb else "YOK"])
	var fid0: int = ET.slot_id(0)
	ET.forget(fid0)
	await _w(1.0)
	print("EDO SIL) DNA=%d tabut0=%d sahada=%d kayit_var=%s" % [ET.data()["dna"].size(), ET.slot_id(0), ET.count_out(), str(not ET.body(fid0).is_empty())])
	get_tree().quit()
	return
	if eb == null:
		get_tree().quit()
		return
	var cam := Camera3D.new()
	main.add_child(cam)
	cam.fov = 45.0
	eb.process_mode = Node.PROCESS_MODE_DISABLED   # görüntü için yerinde dursun
	await _w(0.2)
	eb.process_mode = Node.PROCESS_MODE_INHERIT
	await _w(3.0)
	eb.set_physics_process(false)
	print("EDO beden konum=%s oyuncu=%s model=%s görünür=%s ten=%s" % [eb.global_position, pl.global_position, str(eb.model.get_class()), str(eb.model.visible), str(eb.arch.get("look", {}).get("skin"))])
	eb.process_mode = Node.PROCESS_MODE_DISABLED
	print("EDO göz: sclera=%s edo_eyes=%s" % [str(eb.model.get("sclera_mat") != null), str(eb.has_meta("edo_eyes"))])
	for v in [[Vector3(0, 1.5, 3.0), Vector3(0, 1.1, 0), "on"], [Vector3(3.0, 1.4, 0.5), Vector3(0, 1.1, 0), "yan"], [Vector3(0.0, 1.55, 0.75), Vector3(0, 1.52, 0), "yuz"]]:
		var fz: Vector3 = -eb.model.global_basis.z.normalized()
		var fx: Vector3 = eb.model.global_basis.x.normalized()
		cam.global_position = eb.global_position + fz * v[0].z + fx * v[0].x + Vector3(0, v[0].y, 0)
		cam.look_at(eb.global_position + v[1])
		cam.current = true
		await _shot("edo_beden_" + v[2])
	cam.current = false
	pl.cam.current = true
	eb.process_mode = Node.PROCESS_MODE_INHERIT
	eb.set_physics_process(true)
	# 4) kül ol: yeniden birleşmeli, kap 2
	eb.hp = 0.0
	eb.die({"kind": "heavy"})
	await _w(0.5)
	print("EDO 4) kül: kül=%s görünür=%s kap=%d" % [str(eb.has_meta("edo_ash")), str(eb.model.visible), ET.vessel(ET.slot_id(0))])
	await _w(3.5)
	print("EDO 4b) birleşti: kül=%s görünür=%s ölü=%s can=%.0f/%.0f" % [str(eb.has_meta("edo_ash")), str(eb.model.visible), str(eb.dead), eb.hp, eb.max_hp])
	# 5) tabuta dön (yeniden çağır = geri gönder), sonra kurbansız yeniden çağır
	pj.p_kuchiyose_edo_tensei(pl, null)
	await _w(1.5)
	print("EDO 5) geri gönder: sahada=%d" % ET.count_out())
	pj.p_kuchiyose_edo_tensei(pl, null)
	await _w(3.5)
	print("EDO 5b) kurbansız yeniden: sahada=%d kap=%d" % [ET.count_out(), ET.vessel(ET.slot_id(0))])
	# 6) kap tükenene dek kül et: beden yok olur
	for k in 3:
		var e2: Enemy = ET._alive(0)
		if e2 == null:
			break
		e2.hp = 0.0
		e2.die({"kind": "heavy"})
		await _w(3.8)
	print("EDO 6) kap bitti: sahada=%d kap=%d" % [ET.count_out(), ET.vessel(ET.slot_id(0))])
	# 7) menü + yok et
	ET.bind(ET.slot_id(0))
	Menus.ninja_menu(main, "summons")
	await _w(1.5)
	await _shot("edo_menu")
	ET.destroy(ET.slot_id(0))
	print("EDO 7) yok et: kap=%d" % ET.vessel(ET.slot_id(0)))
	get_tree().quit()
