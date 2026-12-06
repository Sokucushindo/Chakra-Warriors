extends Node
## Arazi normal örnek sayısı önce/sonra: aynı oturum, aynı kare. Önce = her halka 5 örnek (eski), sonra = oyundaki ayar.
## GPU: önce/sonra dönüşümlü 3 tur (sapma birbirini götürür). Görüntü: her yerde 3 yön, _tmp/terrain_ab/<yer>_<yön>_{once,sonra}.png
var main: Node
var pl: Player
var vp_rid: RID
var ter: Node


func _wait(s: float) -> void:
	var t0 := Time.get_ticks_usec()
	while Time.get_ticks_usec() - t0 < int(s * 1000000.0):
		await get_tree().process_frame


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _set_old(old: bool) -> void:
	for k in ter.mats.size():
		ter.mats[k].set_shader_parameter("normal_taps", 5 if old or k < (int(OS.get_environment("AB_NEAR")) if OS.get_environment("AB_NEAR") != "" else ter.NEAR_TAP_LEVELS) else 1)


func _gpu() -> float:
	var r := 0.0
	var n := 0
	for i in 8:
		pl.yaw = float(i) * 45.0
		await _frames(5)
		for f in 8:
			await get_tree().process_frame
			r += RenderingServer.viewport_get_measured_render_time_gpu(vp_rid)
			n += 1
	return r / float(n)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "hair_style": "diken",
		"hair": Color(0.3, 0.2, 0.12), "top": Color(0.15, 0.2, 0.33), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.25, 0.45, 0.8)}
	main._start_new_game()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	pl = main.player
	vp_rid = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp_rid, true)
	await _wait(3.0)
	var t_in := Time.get_ticks_msec()
	while Interiors.inst and (Interiors.inst.busy or Interiors.inst.inside == "") and Time.get_ticks_msec() - t_in < 8000:
		await get_tree().process_frame
	if Interiors.inst and Interiors.inst.inside != "":
		await Interiors.inst.exit()
		await _wait(1.0)
	Hud.close_dialog()
	Hud.visible = false
	Game.world.env.weather_t = 999
	Game.profile["kd_wait"] = 99999.0
	ter = Game.world.get_node("Terrain")
	var dir := ProjectSettings.globalize_path("res://").path_join("../_tmp/terrain_ab")
	DirAccess.make_dir_recursive_absolute(dir)
	var v = Game.village("konoha")
	var c = Vector2(v["x"], v["y"])
	var spots := [["konoha_sokak", c + Vector2(420, -380)], ["orman", c + Vector2(0, -2600)], ["pazar", c + Vector2(0, -60)]]
	if OS.get_environment("AB_ONLY") != "":
		spots = spots.filter(func(e): return String(e[0]) in OS.get_environment("AB_ONLY").split(","))
	spots.append(["yuksek_orman", c + Vector2(0, -2600), 140.0])
	spots.append(["yuksek_konoha", c + Vector2(420, -380), 220.0])
	for s in spots:
		Game.world.env.time_of_day = 0.45
		var p = Game.from_map(s[1])
		p.y = Game.ground_height(p.x, p.z) + 0.1
		pl.respawn(p)
		await _wait(5.0)
		var o_sum := 0.0
		var n_sum := 0.0
		for r in (0 if OS.get_environment("AB_NOGPU") == "1" else 3):
			_set_old(true)
			await _frames(10)
			o_sum += await _gpu()
			_set_old(false)
			await _frames(10)
			n_sum += await _gpu()
		print("AB %s GPU once %.2f ms  sonra %.2f ms  fark %+.2f ms" % [s[0], o_sum / 3.0, n_sum / 3.0, (n_sum - o_sum) / 3.0])
		var hc: Camera3D = null
		if s.size() > 2:   # havadan bakış: uzak halkalar (500 m+) görünsün
			hc = Camera3D.new()
			hc.far = get_viewport().get_camera_3d().far
			hc.fov = 70.0
			get_tree().current_scene.add_child(hc)
			hc.global_position = p + Vector3(0, float(s[2]), 0)
			hc.make_current()
		for yi in 3:
			pl.yaw = 30.0 + yi * 120.0
			if hc:
				hc.rotation = Vector3(deg_to_rad(-12.0), deg_to_rad(30.0 + yi * 120.0), 0.0)
			await _frames(20)
			get_tree().paused = true   # NPC / ağaç kıpırdamasın: iki görüntü aynı sahne
			for st in [true, false, 2]:
				_set_old(st is bool and st or st is int)
				await _frames(12)
				var img := get_viewport().get_texture().get_image()
				img.save_png(dir.path_join("%s_%d_%s.png" % [s[0], yi, "once2" if st is int else ("once" if st else "sonra")]))
			get_tree().paused = false
		if hc:
			hc.queue_free()
			pl.cam.make_current()
	_set_old(false)
	print("AB bitti")
	get_tree().quit()
