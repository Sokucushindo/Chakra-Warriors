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
	await _w(8.0)
	var vp = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var meshes := {}
	for k in AnimeTree._cache:
		meshes[AnimeTree._cache[k]] = String(k)
	var trees: Array = []
	var inst := 0
	var tris := {}
	for n in get_tree().current_scene.find_children("*", "GeometryInstance3D", true, false):
		var ms = null
		var cnt := 1
		if n is MultiMeshInstance3D and n.multimesh:
			ms = n.multimesh.mesh
			cnt = n.multimesh.instance_count
		elif n is MeshInstance3D:
			ms = n.mesh
		if ms != null and meshes.has(ms):
			trees.append(n)
			inst += cnt
			var key: String = meshes[ms]
			if not tris.has(key):
				var t := 0
				for si in ms.get_surface_count():
					var a = ms.surface_get_arrays(si)
					t += (a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX] != null else a[Mesh.ARRAY_VERTEX].size()) / 3
				tris[key] = [t, 0]
			tris[key][1] += cnt
	print("TR agac dugumu=%d ornek=%d" % [trees.size(), inst])
	for k in tris:
		print("TR   %s ucgen=%d ornek=%d" % [k, tris[k][0], tris[k][1]])
	var meas = func(tag: String):
		var acc := 0.0
		for d in 4:
			pl.yaw = d * 90.0
			await _w(1.0)
			var g := 0.0
			for f in 20:
				await get_tree().process_frame
				g += RenderingServer.viewport_get_measured_render_time_gpu(vp)
			acc += g / 20.0
		print("TR %s gpu ort %.2f ms fps=%d" % [tag, acc / 4.0, Engine.get_frames_per_second()])
	await meas.call("taban")
	var sh := {}
	for n in trees:
		sh[n] = n.cast_shadow
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	await meas.call("golgesiz")
	for n in trees:
		n.cast_shadow = sh[n]
		n.visible = false
	await meas.call("agacsiz")
	for n in trees:
		n.visible = true
	Game.profile = {}
	get_tree().quit()
