extends Node
## Arazi gölgelendiricisinin hangi parçası GPU'yu yiyor: kodun sadeleştirilmiş kopyaları test sırasında takılır, 8 sabit yönde GPU ms.
## Oyun koduna dokunmaz (yalnız çalışan materyallerin shader'ı geçici değişir).
var main: Node
var pl: Player
var vp_rid: RID


func _wait(s: float) -> void:
	var t0 := Time.get_ticks_usec()
	while Time.get_ticks_usec() - t0 < int(s * 1000000.0):
		await get_tree().process_frame


func _sample() -> Vector2:
	var r := Vector2.ZERO
	var n := 0
	for i in 8:
		pl.yaw = float(i) * 45.0
		for f in 5:
			await get_tree().process_frame
		for f in 8:
			await get_tree().process_frame
			r.x += RenderingServer.viewport_get_measured_render_time_gpu(vp_rid)
			r.y += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
			n += 1
	return r / float(n)


func _rep(code: String, a: String, b: String) -> String:
	if code.find(a) < 0:
		push_error("TS parca bulunamadi: " + a.left(60))
		print("TS HATA parca bulunamadi: ", a.left(60))
	return code.replace(a, b)


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "hair_style": "diken",
		"hair": Color(0.3, 0.2, 0.12), "top": Color(0.15, 0.2, 0.33), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.25, 0.45, 0.8)}
	main._start_new_game()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	Hud.show_game_hud(true)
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
	Game.world.env.weather_t = 999
	Game.profile["kd_wait"] = 99999.0
	var ter: Node = Game.world.get_node("Terrain")
	var mats: Array = ter.mats
	var orig: Shader = mats[0].shader
	var src := orig.code.replace("
", "
")
	var V := {}
	V["vertex 5->1 normal ornegi"] = _rep(_rep(src, "i < 5; i++", "i < 1; i++"), "g /= 5.0;", "g /= 1.0;")
	V["vertex normal yok (duz)"] = _rep(_rep(src, "i < 5; i++", "i < 0; i++"), "g /= 5.0;", "g = vec2(0.0);")
	V["fragment bos (yalniz renk haritasi)"] = _rep(_rep(src, "ALBEDO = base;", "ALBEDO = texture(albedo_map, (wpos.xz - world_rect.xy) / world_rect.zw).rgb;"), "vbump = mat3(VIEW_MATRIX) * dnrm * (1.0 - rock);", "vbump = vec3(0.0);")
	V["isik islevi basit"] = src.substr(0, src.find("void light() {")) + "void light() {
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * max(dot(NORMAL, LIGHT), 0.0) / PI;
}
"
	var shaders := {}
	for k in V:
		var sh := Shader.new()
		sh.code = V[k]
		shaders[k] = sh
	var v = Game.village("konoha")
	var c = Vector2(v["x"], v["y"])
	var only = OS.get_environment("TS_ONLY")
	for s in [["konoha_sokak", c + Vector2(420, -380)], ["orman", c + Vector2(0, -2600)], ["pazar", c + Vector2(0, -60)]]:
		if only != "" and not String(s[0]) in only.split(","):
			continue
		Game.world.env.time_of_day = 0.45
		var p = Game.from_map(s[1])
		p.y = Game.ground_height(p.x, p.z) + 0.1
		pl.respawn(p)
		await _wait(5.0)
		var b0 := await _sample()
		print("TS %s TEMEL GPU %.2f ms | draw call %d" % [s[0], b0.x, int(b0.y)])
		var tr: Array = []
		for k in shaders:
			tr.append([k, shaders[k]])
		tr.append(["arazi gizli", null])
		for t in tr:
			if t[1] != null:
				for m in mats:
					m.shader = t[1]
			elif t[0] == "arazi golge dokmez":
				for mi in ter.meshes:
					mi.set_meta("cs", mi.cast_shadow)
					mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			else:
				ter.visible = false
			await _wait(0.8)   # yeni shader derlensin
			var r := await _sample()
			for m in mats:
				m.shader = orig
			for mi in ter.meshes:
				if mi.has_meta("cs"):
					mi.cast_shadow = mi.get_meta("cs")
			ter.visible = true
			await _wait(0.3)
			print("TS %s %-38s GPU %6.2f (%+6.2f ms) | draw call %+5d" % [s[0], t[0], r.x, r.x - b0.x, int(r.y - b0.y)])
		var b1 := await _sample()
		print("TS %s TEMEL (son) GPU %.2f ms" % [s[0], b1.x])
	print("TS bitti")
	get_tree().quit()
