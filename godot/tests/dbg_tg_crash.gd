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
	if tp != null:
		pl.respawn((tp["pos"] as Vector3) + Vector3(0, 3, 30))
	await _w(5.0)
	LegendPaths.set_state("kapi", LegendPaths.JOINED)
	var lp: Dictionary = Game.profile.get("legend_paths", {})
	print("TG yol=%s kilit='%s'" % [str(lp), M.lock_reason("gates")])
	M.select("gates")
	for k in 8:
		M.tap()
		await _w(1.2)
	for t in 36:
		await _w(5.0)
		print("TG t=%d fps=%d dugum=%d kapi=%s" % [t * 5, Engine.get_frames_per_second(), Performance.get_monitor(Performance.OBJECT_NODE_COUNT), str(M.is_on("gates"))])
		if not M.is_on("gates"):
			pl.chakra = pl.max_chakra
			pl.hp = pl.max_hp
			for k in 8:
				M.tap()
				await _w(1.0)
		pl.velocity = Vector3(6, 0, 0).rotated(Vector3.UP, t)
	Game.profile = {}
	get_tree().quit()
