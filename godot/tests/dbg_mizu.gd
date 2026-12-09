extends Node
## KCM + pelerin görünüş (oyunda, yakın): Modlar: sekme, B tuşu (dokun aç / basılı kapat), yuva taşıma, Kyūbi Chakra Modu, Kurama Bağ Modu, Baryon sonu (Kurama ölür), NPC mod jutsusu.
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout
func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("../_tmp/modes_%s.jpg" % n, 0.85)
func _b(hold: bool) -> void:
	var ev := InputEventAction.new()
	ev.action = "gates"
	ev.pressed = true
	Input.parse_input_event(ev)
	await _w(0.6 if hold else 0.1)
	var ev2 := InputEventAction.new()
	ev2.action = "gates"
	ev2.pressed = false
	Input.parse_input_event(ev2)
	await _w(0.4)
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
	await get_tree().process_frame
	main.creator_state = {"slot": 95, "name": "Test", "gender": "m", "clan": "hozuki", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.9, 0.75, 0.2), "top": Color(0.9, 0.45, 0.1), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.4, 0.9)}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	for i in 10:
		if Interiors.inst.inside == "" and not Interiors.inst.busy:
			break
		if Interiors.inst.inside != "" and not Interiors.inst.busy:
			Interiors.inst.exit()
		await _w(1.5)
	var pl = main.player
	var M = LazyFx.g("Modes")
	var pr = Game.profile
	# yuva taşıma
	pr["learned"].append("cho_modo")
	pr["slots"][3] = "cho_modo"
	M.migrate_slots(pr)
	print("MD tasima: yuva4='%s' secili=%s" % [pr["slots"][3], pr.get("mode_sel", "")])
	Progress.learn("raiton_chakura_modo")
	print("MD ogrenme: yuvada=%s" % ("raiton_chakura_modo" in pr["slots"]))
	# Kurama kontrollü + tam güven
	TailedBeasts.make_jinchuriki("kurama", true)
	await _w(0.5)
	TailedBeasts.beasts()["kurama"]["unbound"] = true
	TailedBeasts.beasts()["kurama"]["trust"] = 100.0
	pr["learned"].append("kyubi_chakura_modo")
	pr["learned"].append("barion_modo")
	pl.max_chakra = 600.0
	if not pr.has("mastery"):
		pr["mastery"] = {}
	for k in ["ninjutsu", "senjutsu", "taijutsu", "genjutsu", "fuinjutsu"]:
		pr["mastery"][k] = 400.0
	pl.chakra = pl.max_chakra
	var cam := Camera3D.new()
	get_tree().current_scene.add_child(cam)
	cam.fov = 40
	var shoot = func(n: String, yaw_off: float):
		var c0 = pl.global_position + Vector3.UP * (1.55 if n.ends_with("_bas") else 1.0)
		var fw: Vector3 = pl.face_dir().normalized()
		cam.global_position = c0 + fw.rotated(Vector3.UP, deg_to_rad(yaw_off)) * (1.3 if n.ends_with("_bas") else 3.0) + Vector3.UP * (0.55 if n.ends_with("_bas") else 0.2)
		cam.look_at(c0, Vector3.UP)
		cam.current = true
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var im = get_viewport().get_texture().get_image()
		var h = im.get_height()
		im = im.get_region(Rect2i(im.get_width() / 2 - h / 2, 0, h, h))
		im.resize(700, 700)
		im.save_jpg("../_tmp/look_%s.jpg" % n, 0.85)
		cam.current = false
		pl.cam.current = true
	pl.yaw += 90.0
	await _w(0.5)
	pl.respawn(Vector3(550, 12, 208))
	await _w(3.0)
	var CM = LazyFx.g("ClanMech")
	print("MZ liste=%s" % str(CM.pill_list()))
	while CM.pill_sel() != "mizu_tsutsu":
		CM.next_pill()
	pr["su"] = 10.0
	main.use_item("pill")
	await _w(0.45)
	await shoot.call("mz_kalk", 30.0)
	await _w(0.3)
	await shoot.call("mz_ic", 30.0)
	await shoot.call("mz_ic_bas", 60.0)
	await _w(1.2)
	print("MZ su=%.1f kalan_cd=%.1f" % [float(pr["su"]), CM.aki_pill_left("mizu_tsutsu")])
	main.use_item("pill")
	await _w(0.5)
	print("MZ ikinci su=%.1f" % float(pr["su"]))
	var e := _person(30, pl.global_position + pl.face_dir() * 5.0)
	await _w(1.0)
	e.set_meta("su", 5.0)
	load("res://scripts/combat/fx/mizu_tsutsu_fx.gd").drink(e)
	await _w(2.0)
	print("MZ npc su=%.1f" % float(e.get_meta("su")))
	get_tree().quit()
