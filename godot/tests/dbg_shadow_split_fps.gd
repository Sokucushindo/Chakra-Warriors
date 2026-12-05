extends Node
## Güneş gölgesi 2 kademe (yeni) / 4 kademe (eski) karşılaştırması: köy içi, orman halkası, orman derini — aynı noktada sırayla
var main: Node
var sun: DirectionalLight3D


func _set_mode(four: bool) -> void:
	if four:
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
		sun.directional_shadow_split_1 = 0.04
		sun.directional_shadow_split_2 = 0.12
	else:
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		sun.directional_shadow_split_1 = 0.1


func _measure(tag: String) -> void:
	await get_tree().create_timer(1.5).timeout
	var t0 = Time.get_ticks_usec()
	var n = 0
	var worst = 0.0
	var last = t0
	var gpu = 0.0
	while Time.get_ticks_usec() - t0 < 4000000:
		await get_tree().process_frame
		var now = Time.get_ticks_usec()
		worst = maxf(worst, (now - last) / 1000.0)
		last = now
		n += 1
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	var ms = (Time.get_ticks_usec() - t0) / 1000.0 / n
	print("SS %s: %.2f ms (%.0f fps) gpu %.2f ms worst %.0f ms" % [tag, ms, 1000.0 / ms, gpu / n, worst])


func _go(at: Vector3) -> void:
	for i in 20:
		if Interiors.inst == null or Interiors.inst.inside == "":
			break
		main._leave_interior()
		await get_tree().create_timer(0.5).timeout
	print("SS inside='", Interiors.inst.inside if Interiors.inst else "", "'")
	var q = Missions.open_ground(at, 40.0)
	q.y = Game.ground_height(q.x, q.z) + 0.5
	main.player.global_position = q
	main.player.velocity = Vector3.ZERO
	await get_tree().create_timer(12.0).timeout


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.85, 0.3, 0.12), "top": Color(0.9, 0.45, 0.12), "eye": Color(0.2, 0.4, 0.9), "skin": Color(0.96, 0.8, 0.66)}
	main._start_new_game()
	for w in 40:   # yeni oyun evde başlar: içeri girmesini bekle, sonra çık
		await get_tree().create_timer(0.5).timeout
		if Interiors.inst.inside != "" and not Interiors.inst.busy and w > 6:
			break
	Hud.close_dialog()
	Interiors.inst.exit()
	await get_tree().create_timer(4.0).timeout
	Game.set_quality(2)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	Game.world.env.time_of_day = 0.45
	Game.world.env.weather_t = 999
	WorldDay.auto = false
	Game.profile["kd_wait"] = 99999.0
	sun = Game.world.env.sun
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	print("SS win=", get_window().size, " atlas=", ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/size"), " max=", sun.directional_shadow_max_distance, " mode=", sun.directional_shadow_mode)
	var v = Game.village("konoha")
	var c = Game.from_map(Vector2(float(v["x"]), float(v["y"])))
	var r = float(v["r"])
	var dir = Vector3(0.7, 0, -0.7)
	var spots = [["koy ici", c + Vector3(-120, 0, -120), 0.0], ["orman halkasi", c + dir * (r + 330.0), atan2(dir.x, dir.z)], ["orman derin", c + dir * (r + 2500.0), 0.0]]
	if OS.get_environment("SSK") != "":
		spots = spots.slice(0, 1)
	for sp in spots:
		await _go(sp[1])
		main.player.yaw = sp[2]
		for rep in 2:
			_set_mode(false)
			await _measure("%s | 2 kademe" % sp[0])
			_set_mode(true)
			await _measure("%s | 4 kademe" % sp[0])
		sun.shadow_enabled = false
		await _measure("%s | golge kapali" % sp[0])
		sun.shadow_enabled = true
		_set_mode(true)
		await main.shot("ss4_" + sp[0].replace(" ", "_"))
		_set_mode(false)
		await main.shot("ss_" + sp[0].replace(" ", "_"))
	print("SS done")
	get_tree().quit()
