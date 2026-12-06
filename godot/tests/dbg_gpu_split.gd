extends Node
## GPU süresi nereye gidiyor: her sahnede tek tek kapatılan özelliğin (çözünürlük, gölge, efekt, dünya kolu) GPU ms düşüşü.
## Örnekleme 8 sabit yön (dönen kameranın evre gürültüsü yok); temel başta ve sonda ölçülür (oynaklık göstergesi).
var main: Node
var pl: Player
var vp_rid: RID


func _wait(s: float) -> void:
	var t0 := Time.get_ticks_usec()
	while Time.get_ticks_usec() - t0 < int(s * 1000000.0):
		await get_tree().process_frame


## x: GPU ms, y: CPU render ms, z: draw call, w: üçgen (bin)
func _sample() -> Vector4:
	var r := Vector4.ZERO
	var n := 0
	for i in 8:
		pl.yaw = float(i) * 45.0
		for f in 5:
			await get_tree().process_frame
		for f in 6:
			await get_tree().process_frame
			r.x += RenderingServer.viewport_get_measured_render_time_gpu(vp_rid)
			r.y += RenderingServer.viewport_get_measured_render_time_cpu(vp_rid)
			r.z += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
			r.w += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0
			n += 1
	return r / float(n)


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "hair_style": "diken",
		"hair": Color(0.3, 0.2, 0.12), "top": Color(0.15, 0.2, 0.33), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.25, 0.45, 0.8)}
	main._start_new_game()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	Hud.show_game_hud(true)
	pl = main.player
	var vp := get_viewport()
	vp_rid = vp.get_viewport_rid()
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
	var wenv = Game.world.env
	var env: Environment = wenv.env
	print("GS ayar: boyut ", vp.size, " olcek ", vp.scaling_3d_scale, " msaa ", vp.msaa_3d, " ssaa ", vp.screen_space_aa, " ssao ", env.ssao_enabled,
		" glow ", env.glow_enabled, " sis ", env.fog_enabled, " hacim sis ", env.volumetric_fog_enabled, " ssr ", env.ssr_enabled, " ssil ", env.ssil_enabled,
		" golge ", wenv.sun.shadow_enabled, " golge mesafe ", wenv.sun.directional_shadow_max_distance, " lod esik ", vp.mesh_lod_threshold,
		" dof ", wenv.cam_attr.dof_blur_far_enabled if wenv.cam_attr else false, " post ", wenv.post.visible if wenv.post else false)
	var hidden: Array = []
	var hide_nodes := func(nodes: Array) -> void:
		for nd in nodes:
			if is_instance_valid(nd) and nd.visible:
				nd.visible = false
				hidden.append(nd)
	var hide_class := func(cls: String) -> void:
		hide_nodes.call(get_tree().root.find_children("*", cls, true, false))
	var wch := func(nm: String) -> Array:
		var a: Array = []
		var nd = Game.world.get_node_or_null(nm)
		if nd != null:
			a.append(nd)
		return a
	var st := {"scale": vp.scaling_3d_scale, "msaa": vp.msaa_3d, "ssao": env.ssao_enabled, "glow": env.glow_enabled, "fog": env.fog_enabled,
		"vfog": env.volumetric_fog_enabled, "shadow": wenv.sun.shadow_enabled, "lod": vp.mesh_lod_threshold,
		"dof": wenv.cam_attr.dof_blur_far_enabled if wenv.cam_attr else false, "post": wenv.post.visible if wenv.post else false}
	var restore := func() -> void:
		vp.scaling_3d_scale = st["scale"]
		vp.msaa_3d = st["msaa"]
		env.ssao_enabled = st["ssao"]
		env.glow_enabled = st["glow"]
		env.fog_enabled = st["fog"]
		env.volumetric_fog_enabled = st["vfog"]
		wenv.sun.shadow_enabled = st["shadow"]
		vp.mesh_lod_threshold = st["lod"]
		if wenv.cam_attr:
			wenv.cam_attr.dof_blur_far_enabled = st["dof"]
		if wenv.post:
			wenv.post.visible = st["post"]
		for nd in hidden:
			if is_instance_valid(nd):
				nd.visible = true
		hidden.clear()
	var trials := [
		["cozunurluk %50 (piksel 1/4)", func(): vp.scaling_3d_scale = st["scale"] * 0.5],
		["msaa kapali", func(): vp.msaa_3d = Viewport.MSAA_DISABLED],
		["ssao kapali", func(): env.ssao_enabled = false],
		["glow kapali", func(): env.glow_enabled = false],
		["sis kapali", func():
			env.fog_enabled = false
			env.volumetric_fog_enabled = false],
		["dof kapali", func():
			if wenv.cam_attr:
				wenv.cam_attr.dof_blur_far_enabled = false],
		["son islem (post) kapali", func():
			if wenv.post:
				wenv.post.visible = false],
		["gunes golgesi kapali", func(): wenv.sun.shadow_enabled = false],
		["nokta isiklar gizli", func():
			hide_class.call("OmniLight3D")
			hide_class.call("SpotLight3D")],
		["parcaciklar gizli", func():
			hide_class.call("GPUParticles3D")
			hide_class.call("CPUParticles3D")],
		["lod esigi x4", func(): vp.mesh_lod_threshold = st["lod"] * 4.0],
		["karakterler gizli", func(): hide_class.call("CharacterBody3D")],
		["Sites gizli", func(): hide_nodes.call(wch.call("Sites"))],
		["Vegetation gizli", func(): hide_nodes.call(wch.call("Vegetation"))],
		["WorldStream gizli", func(): hide_nodes.call(wch.call("WorldStream"))],
		["Terrain gizli", func(): hide_nodes.call(wch.call("Terrain"))],
		["Grass gizli", func(): hide_nodes.call(wch.call("Grass"))],
		["Env (gok/su) gizli", func(): hide_nodes.call(wch.call("Env"))],
		["post+ssao+glow+dof+msaa kapali", func():
			vp.msaa_3d = Viewport.MSAA_DISABLED
			env.ssao_enabled = false
			env.glow_enabled = false
			if wenv.cam_attr: wenv.cam_attr.dof_blur_far_enabled = false
			if wenv.post: wenv.post.visible = false],
	]
	var v = Game.village("konoha")
	var c = Vector2(v["x"], v["y"])
	var only = OS.get_environment("GS_ONLY")
	for s in [["konoha_sokak", c + Vector2(420, -380)], ["pazar", c + Vector2(0, -60)], ["orman", c + Vector2(0, -2600)]]:
		if only != "" and not String(s[0]) in only.split(","):
			continue
		Game.world.env.time_of_day = 0.45
		var p = Game.from_map(s[1])
		p.y = Game.ground_height(p.x, p.z) + 0.1
		pl.respawn(p)
		await _wait(5.0)
		var b0 := await _sample()
		print("GS %s TEMEL GPU %.2f ms | cpu cizim %.2f ms | draw call %d | ucgen %dk" % [s[0], b0.x, b0.y, int(b0.z), int(b0.w)])
		for t in trials:
			(t[1] as Callable).call()
			await _wait(0.3)
			var r := await _sample()
			restore.call()
			await _wait(0.2)
			print("GS %s %-32s GPU %6.2f (%+6.2f ms, %+4d%%) | draw call %+5d | ucgen %+6dk" % [s[0], t[0], r.x, r.x - b0.x, int(round((r.x - b0.x) / b0.x * 100.0)), int(r.z - b0.z), int(r.w - b0.w)])
		var b1 := await _sample()
		print("GS %s TEMEL (son) GPU %.2f ms | draw call %d | ucgen %dk" % [s[0], b1.x, int(b1.z), int(b1.w)])
	print("GS bitti")
	get_tree().quit()
