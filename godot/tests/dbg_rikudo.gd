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
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 95, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.9, 0.75, 0.2), "top": Color(0.9, 0.45, 0.1), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.4, 0.9)}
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
	pl.yaw += 180.0
	var pr = Game.profile
	TailedBeasts.make_jinchuriki("kurama", true)
	await _w(0.5)
	TailedBeasts.beasts()["kurama"]["unbound"] = true
	TailedBeasts.beasts()["kurama"]["trust"] = 100.0
	pr["learned"].append("sennin_modo")
	pr["learned"].append("rikudo_sennin_modo")
	if not pr.has("mastery"):
		pr["mastery"] = {}
	for k in ["ninjutsu", "senjutsu", "taijutsu", "genjutsu", "fuinjutsu"]:
		pr["mastery"][k] = 90.0
	pl.max_chakra = 1500.0
	pl.chakra = 1500.0
	M.select("kurama_link")
	await _b(false)
	await _w(1.0)
	print("RK lock=%s" % M.lock_reason("rikudo_sennin_modo"))
	M.select("rikudo_sennin_modo")
	await _b(false)
	await _w(3.0)
	print("RK link=%s rikudo=%s" % [M.is_on("kurama_link"), Buffs.has("rikudo_sennin")])
	var cam := Camera3D.new()
	get_tree().current_scene.add_child(cam)
	cam.fov = 40
	var c0: Vector3 = pl.global_position + Vector3.UP * 1.0
	var fw: Vector3 = pl.model.global_transform.basis.z.normalized()
	for n in [["on", 0.0], ["arka", PI]]:
		cam.global_position = c0 + fw.rotated(Vector3.UP, n[1]) * 3.2 + Vector3.UP * 0.3
		cam.look_at(c0, Vector3.UP)
		cam.current = true
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("../_tmp/rk_%s.jpg" % n[0], 0.85)
	var hc: Vector3 = pl.model.global_transform * pl.model._head_center()
	cam.global_position = hc + fw * 0.6
	cam.look_at(hc, Vector3.UP)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("../_tmp/rk_goz.jpg", 0.85)
	cam.current = false
	pl.cam.current = true
	var e: Enemy = ClanWorld.spawn_enemy("none", 40, pl.global_position + pl.face_dir() * 14.0)
	e.set_physics_process(false)
	M.select("kurama_link")
	await _b(false)
	await _w(4.0)
	var hp0: float = e.hp
	await _w(3.0)
	print("RK avatar lvl=%d arms=%d enemy_hp %.0f -> %.0f" % [pl.combat.modes.cloak.level, pl.combat.modes.cloak.asura_arms.size(), hp0, e.hp])
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("../_tmp/rk_asura.jpg", 0.85)
	Game.profile = {}
	get_tree().quit()
