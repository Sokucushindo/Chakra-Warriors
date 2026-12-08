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
		pr["mastery"][k] = 90.0
	pl.chakra = pl.max_chakra
	var cam := Camera3D.new()
	get_tree().current_scene.add_child(cam)
	cam.fov = 40
	var shoot = func(n: String, yaw_off: float):
		var c0 = pl.global_position + Vector3.UP * 1.0
		var fw: Vector3 = pl.model.global_transform.basis.z.normalized()
		cam.global_position = c0 + fw.rotated(Vector3.UP, deg_to_rad(yaw_off)) * 3.0 + Vector3.UP * 0.2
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
	pl.yaw += 180.0   # evin kapısına değil açık bahçeye dönük
	await _w(0.5)
	M.select("kyubi_chakura_modo")
	await _b(false)
	await _w(2.5)
	print("LK kcm=%s" % M.is_on("kyubi_chakura_modo"))
	await shoot.call("kcm_on", 180.0)
	await shoot.call("kcm_yan", 120.0)
	await shoot.call("kcm_arka", 0.0)
	await _b(true)
	await _w(1.0)
	pl.combat.modes.cloak.set_level(2)
	await _w(1.2)
	await shoot.call("v1_on", 180.0)
	pl.combat.modes.cloak.set_level(5)
	await _w(2.5)
	print("LK v2 fstyle=%s fid=%s w=%.2f cur=%s fight=%s drawn=%s wd=%s key_t=%.2f w=%s tg=%s stowed=%s weps=%d thr=%s act=%s inf=%.2f sp=%s" % [pl.model.fstyle, pl.model.overlay.fstance_id, float(pl.model.overlay.weights.get("fstance", 0.0)), pl.model.current, pl.model.fight_on, pl.model.drawn, Game.profile.get("weapon_drawn"), pl.model.overlay.key_t, str(pl.model.overlay.weights), str(pl.model.overlay.targets.get("fstance")), pl.model._stowed, pl.model.weapons.size(), pl.model._thr_live, pl.model.overlay.active, pl.model.overlay.influence, pl.model.skel.process_mode])
	await shoot.call("v2_on", 180.0)
	await shoot.call("v2_yan", 120.0)
	Game.profile = {}
	get_tree().quit()
