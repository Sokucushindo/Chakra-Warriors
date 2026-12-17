extends Node
## Klan mahallesinde FPS (oyuncu çözünürlüğü): Uchiha mahallesinin ortasında 20 sn ortalama
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	main.world.env.time_of_day = 0.5
	WorldDay.auto = false
	var v: Dictionary = Game.village("konoha")
	var at: Vector3 = Game.from_map(Vector2(v["x"], v["y"]) + (ClanWorld.KONOHA_DISTRICT["uchiha"][0] as Vector2) + Vector2(40, 0))
	at.y = Game.ground_height(at.x, at.z) + 1.0
	main.player.global_position = at
	await _w(25.0)
	Game.settings["anim_lod"] = OS.get_environment("ALOD") == "1"
	Game.settings["max_fps"] = 0
	Game.settings["vsync"] = false
	Game.apply_settings()
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	print("CFPS ayar max_fps=", Engine.max_fps, " vsync=", DisplayServer.window_get_vsync_mode())
	await _w(3.0)
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	await _w(1.0)
	Engine.set_meta("pf", {})
	var f0 := Engine.get_process_frames()
	var n := 0
	var s := 0.0
	var gpu := 0.0
	var cpu := 0.0
	var prc := 0.0
	for i in 40:
		await _w(0.5)
		s += Engine.get_frames_per_second()
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu()
		prc += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0 + Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		n += 1
	var lc := [0, 0, 0]
	for cm in get_tree().root.find_children("*", "CharacterModel", true, false):
		if cm.is_visible_in_tree():
			lc[clampi(int(cm.get("_lod")), 0, 2)] += 1
	print("CFPS model lod0/1/2=", lc)
	var fr: int = maxi(1, Engine.get_process_frames() - f0)
	var pf: Dictionary = Engine.get_meta("pf")
	var ks: Array = pf.keys()
	ks.sort_custom(func(a, b): return pf[a] > pf[b])
	for k in ks.slice(0, 18):
		print("PF ", k, " ", snappedf(float(pf[k]) / fr / 1000.0, 0.001), " ms/kare")
	print("CFPS ms: gpu=", snappedf(gpu / n, 0.01), " cizim_cpu=", snappedf(cpu / n, 0.01), " oyun_kodu=", snappedf(prc / n, 0.01), " cizim=", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " ucgen=", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	var rs: int = get_tree().get_nodes_in_group("talkers").filter(func(x): return x is ClanResident).size()
	var all_v: int = get_tree().get_nodes_in_group("talkers").size()
	print("CFPS sınır=", OS.get_environment("RESN"), " klan sakini=", rs, " toplam konuşulabilir kişi=", all_v, " FPS ort=", snappedf(s / n, 0.1))
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
