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
	LegendPaths.set_state("kapi", LegendPaths.JOINED)
	var pm = pl.combat.modes
	pl.max_hp = 99999.0
	pl.hp = 99999.0
	for g in 5:
		pm.next_gate()
		if g == 2:
			await _w(0.35)
			await shoot.call("gate_anim_cross", 0.0)
			await _w(0.5)
			await shoot.call("gate_anim_open", 0.0)
			await _w(0.5)
		else:
			await _w(1.0)
	print("GT ses=%d %d" % [(Sfx.variants.get("gate_open", []) as Array).size(), (Sfx.variants.get("gate_open_high", []) as Array).size()])
	var rd = func() -> String:
		var bm = pl.model.body_mesh
		var mt = bm.get_surface_override_material(0) if bm else null
		if bm and not (mt is ShaderMaterial):
			mt = bm.material_override
		var fs = pl.model.face_skin_mat
		var ft = str(fs.get_shader_parameter("tint")) if fs else "-"
		var mats := ""
		if bm:
			for si in bm.get_surface_override_material_count():
				var sm = bm.get_surface_override_material(si)
				mats += "%d:%s " % [si, (sm.shader.resource_path.get_file() if sm is ShaderMaterial and sm.shader else str(sm))]
		print("GT mats %s yuz=%s" % [mats, ft])
		return "kapi=%d tint=%s model=%d" % [pm.gates, str(mt.get_shader_parameter("skin_tint")) if mt is ShaderMaterial else "-", pl.model.get_instance_id()]
	print("GT 0 sn %s" % rd.call())
	await shoot.call("gate_on", 0.0)
	await shoot.call("gate_on_bas", 0.0)
	for k in 1:
		await _w(10.0)
		print("GT %d sn %s" % [(k + 1) * 10, rd.call()])
		if k == 3:
			pl.combat.begin_cast("bunshin")
	await shoot.call("gate_son", 0.0)
	get_tree().quit()
