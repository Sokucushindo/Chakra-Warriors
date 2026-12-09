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
	var tp = null
	for it in Interact.items:
		if String(it.get("kind", "")) == "training" and not it.get("interior", false):
			tp = it
			break
	print("TG landmark=%s" % str(tp))
	# oyuncu evden antrenman alanına koşuyor gibi: 16 m/sn, her saniye en uzun kare
	var vv: Dictionary = Game.village("konoha")
	var a: Vector3 = Game.from_map(Vector2(float(vv["x"]), float(vv["y"])))
	a = a + (a - (tp["pos"] as Vector3)).normalized() * 600.0
	a.y = Game.ground_height(a.x, a.z)
	var b: Vector3 = (tp["pos"] as Vector3) if tp != null else a + Vector3(500, 0, 0)
	var dist := a.distance_to(b)
	print("YOL %.0f m" % dist)
	pl.respawn(a + Vector3.UP * 2.0)
	await _w(6.0)
	var t := 0.0
	var worst := 0.0
	var sec := 0.0
	var frames := 0
	while t * 16.0 < minf(dist, 700.0):
		var dt := get_process_delta_time()
		t += dt
		sec += dt
		frames += 1
		worst = maxf(worst, dt)
		if dt > 0.06 and Engine.has_meta("pf"):
			var pf: Dictionary = Engine.get_meta("pf")
			var ks: Array = pf.keys()
			ks.sort_custom(func(x, y): return pf[x] > pf[y])
			var tot := 0
			for k2 in pf:
				tot += int(pf[k2])
			var top := []
			for k2 in ks.slice(0, 5):
				top.append("%s=%.1f" % [k2, pf[k2] / 1000.0])
			print("SPIKE %d ms | betik toplam %.1f ms | %s" % [int(dt * 1000.0), tot / 1000.0, ", ".join(top)])
		var k := clampf(t * 16.0 / dist, 0.0, 1.0)
		var pos := a.lerp(b, k)
		pos.y = Game.ground_height(pos.x, pos.z) + 1.0
		pl.global_position = pos
		pl.yaw = rad_to_deg(atan2(b.x - a.x, b.z - a.z)) + 180.0
		if sec >= 1.0:
			print("YOL t=%d fps=%d en_uzun=%d ms dugum=%d" % [int(t), frames, int(worst * 1000.0), Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
			sec = 0.0
			frames = 0
			worst = 0.0
		Engine.set_meta("pf", {})
		await get_tree().process_frame
	Game.profile = {}
	get_tree().quit()
