extends Node
var main: Node
var marks := []
class Late extends Node:
	var cb: Callable
	func _process(_d): cb.call("son_islem")
	func _physics_process(_d): cb.call("fizik_son")
func _mark(nm: String) -> void:
	marks.append([nm, Time.get_ticks_usec()])
	if marks.size() > 400:
		marks = marks.slice(200)
func _w(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout
func _probe(nm: String, n := 90) -> void:
	var fr := 0.0
	var pr := 0.0
	var at := 0
	for i in n:
		var t3 = Time.get_ticks_usec()
		await get_tree().process_frame
		var ms = (Time.get_ticks_usec() - t3) / 1000.0
		if ms > fr:
			fr = ms
			at = i
			pr = Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	print("HT %s en kotu kare %.0f ms (kare %d, betik %.0f)" % [nm, fr, at, pr])
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 93, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.25), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	var pl = main.player
	var at = Missions.open_ground(pl.global_position + Vector3(900.0, 0, 1400.0), 80.0)
	at.y = Game.ground_height(at.x, at.z) + 0.3
	pl.respawn(at)
	await _w(12.0)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	await _probe("bos")
	var TF = LazyFx.g("TenroClanFX")
	var cands = WorldPeople.all().values().filter(func(q): return WorldPeople.alive(q) and int(q["rank"]) >= 1 and String(q.get("clan", "")) in ["", "none"])
	var a = WorldPeople.arch_of(cands[0])
	a["respawn"] = false
	a["jutsu"] = []
	var e = Enemy.new()
	e.setup(a)
	get_tree().current_scene.add_child(e)
	await _w(0.5)
	e.global_position = at + Vector3(0, 0, -9.0)
	e.global_position.y = Game.ground_height(e.global_position.x, e.global_position.z) + 0.1
	e.home = e.global_position
	e.max_hp = 9999999.0; e.hp = 9999999.0
	e.skill = 0.0
	e.attack_cd = 999.0
	Game.profile["learned"].append(OS.get_environment("JID"))
	var late = Late.new()
	late.cb = _mark
	late.process_priority = 100000
	late.process_physics_priority = 100000
	add_child(late)
	get_tree().process_frame.connect(func(): _mark("kare_basi"))
	get_tree().physics_frame.connect(func(): _mark("fizik_basi"))
	RenderingServer.frame_pre_draw.connect(func(): _mark("cizim_once"))
	RenderingServer.frame_post_draw.connect(func(): _mark("cizim_sonra"))
	var cc = Camera3D.new()
	get_tree().current_scene.add_child(cc)
	for jid in OS.get_environment("JID").split(","):
		Game.profile["learned"].append(jid)
		pl.chakra = pl.max_chakra
		pl.combat.cooldowns.clear()
		pl.facing = 0.0
		Jutsu.execute(pl, jid, e)
		for q in 8:
			await _w(0.4)
			var cl = get_tree().get_nodes_in_group("fighters").filter(func(x): return x is ShadowClone)
			print("CLN %s t=%.1f n=%d pl=%s %s" % [jid, 0.4 * (q + 1), cl.size(), str(pl.global_position), str(cl[0].global_position) if cl.size() > 0 else "-"])
		await _w(float(OS.get_environment("SHT")) if OS.get_environment("SHT") != "" else 1.0)
		var b0 = pl.global_position
		var fw = pl.face_dir()
		for v in 2:
			if v == 0:
				cc.global_position = b0 - fw * 9.0 + Vector3.UP * 9.0
			else:
				cc.global_position = b0 + fw.cross(Vector3.UP) * 10.0 + Vector3.UP * 7.0
			cc.look_at(b0 + fw * 1.0)
			cc.current = true
			await main.shot("cm_%s_%d" % [jid, v])
		pl.cam.current = true
		await _w(3.0)
	get_tree().quit()
