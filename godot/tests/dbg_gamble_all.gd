extends Node
## Kumarhane taraması (2026-12-08): tek açılışta köyden köye ışınlanır, gerçek kapıyı bulur.
## PLAY=1: kapıdan girer, masaya oturur, 3 el oynar. Değilse dış görüntü (kapı önü / üst / yakın / çapraz) + kapı önü açıklığı.
## OUT=klasör, VIDS=virgüllü (boşsa büyük beş dışındaki tüm köyler).
var main: Node
var out := ""


func _shot(nm: String) -> void:
	await get_tree().create_timer(0.35).timeout
	await RenderingServer.frame_post_draw
	var im = get_viewport().get_texture().get_image()
	im.resize(640, int(640.0 * im.get_height() / im.get_width()))
	im.save_jpg(out + "/" + nm + ".jpg", 0.85)


func _ready() -> void:
	out = OS.get_environment("OUT")
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.3, 0.3, 0.35), "eye": Color(0.2, 0.4, 0.9), "skin": Color(0.96, 0.8, 0.66)}
	main._start_new_game()
	while main.get("loading") != null:
		await get_tree().create_timer(0.5).timeout
	Hud.close_dialog()
	Cheats.set_on("god", true)
	if Interiors.inst and Interiors.inst.inside != "":
		Interiors.inst.exit()
		await get_tree().create_timer(2.0).timeout
	Game.profile.erase("active_mission")
	var GH = LazyFx.g("GambleHouse")
	var vids := OS.get_environment("VIDS").split(",", false)
	if vids.is_empty():
		for vv in Game.world_info["villages"]:
			if not String(vv["id"]) in ["konoha", "suna", "kiri", "kumo", "iwa"]:
				vids.append(String(vv["id"]))
	var cam := Camera3D.new()
	cam.fov = 60.0
	cam.far = 3000.0
	main.add_child(cam)
	for vid in vids:
		var g := String(GH.game_of(vid))
		if g == "":
			print("KUMARA oyun yok: ", vid, " ülke=", Game.village(vid).get("country", ""))
			continue
		cam.current = false
		await main.fast_travel(vid)
		var door := {}
		for k in 60:
			for it in Interact.items:
				if String(it.get("room", "")) == "gamble" and String(it.get("vid", "")) == vid:
					door = it
			if not door.is_empty():
				break
			await get_tree().create_timer(0.5).timeout
		if door.is_empty():
			print("KUMARA KAPI YOK: ", vid)
			continue
		Game.world.env.time_of_day = 0.45
		var dp: Vector3 = door["pos"]
		main.player.respawn(dp + Vector3(0, 0.5, 0))
		await get_tree().create_timer(3.0).timeout
		if OS.get_environment("PLAY") == "1":
			await _play(vid, door)
			continue
		var ss = main.player.get_world_3d().direct_space_state
		var into := Vector3.ZERO
		for k in 16:
			var a := TAU * k / 16.0
			var dv := Vector3(cos(a), 0, sin(a))
			var h = ss.intersect_ray(PhysicsRayQueryParameters3D.create(dp + Vector3(0, 1.5, 0), dp + Vector3(0, 1.5, 0) + dv * 4.0))
			if not h.is_empty():
				into += dv / maxf(0.3, (h["position"] - dp).length())
		into = into.normalized()
		var side := into.cross(Vector3.UP)
		var clear := 99.0
		for y in [0.6, 1.5, 2.5]:
			for s in [-2.0, 0.0, 2.0]:
				var o: Vector3 = dp + Vector3(0, y, 0) + side * s
				var h = ss.intersect_ray(PhysicsRayQueryParameters3D.create(o, o - into * 12.0))
				if not h.is_empty():
					clear = minf(clear, (h["position"] - o).length())
		print("KUMARA %s oyun=%s kapı=%s kapı önü açık=%.1f m" % [vid, g, dp.round(), clear])
		main.player.visible = false
		var tgt := dp + into * 6.0 + Vector3(0, 4.0, 0)
		cam.current = true
		cam.global_position = tgt - into * 20.0 + side * 6.0 + Vector3(0, 5.0, 0)
		cam.look_at(tgt)
		await _shot("k_%s_on" % vid)
		cam.global_position = tgt - into * 4.0 + side * 0.5 + Vector3(0, 55.0, 0)
		cam.look_at(tgt)
		await _shot("k_%s_ust" % vid)
		cam.global_position = dp - into * 9.0 + Vector3(0, 2.2, 0)
		cam.look_at(dp + Vector3(0, 1.8, 0))
		await _shot("k_%s_yakin" % vid)
		cam.global_position = dp - into * 7.0 + side * 7.0 + Vector3(0, 3.0, 0)
		cam.look_at(dp + Vector3(0, 1.8, 0))
		await _shot("k_%s_capraz" % vid)
		main.player.visible = true
	get_tree().quit()


func _play(vid: String, door: Dictionary) -> void:
	Game.profile["ryo"] = 20000
	print("OYUN %s girmeden önce inside=%s kapı=%s" % [vid, Interiors.inst.inside, door])
	if Interiors.inst.inside != "":
		Interiors.inst.exit()
		await get_tree().create_timer(2.5).timeout
		main.player.respawn(door["pos"] + Vector3(0, 0.5, 0))
		await get_tree().create_timer(1.5).timeout
	Interiors.inst.enter(door)
	await get_tree().create_timer(0.5).timeout
	print("OYUN %s girdikten sonra inside=%s" % [vid, Interiors.inst.inside])
	await get_tree().create_timer(3.0).timeout
	if Interiors.inst.inside == "":
		print("OYUN %s: ICERI GIRILEMEDI" % vid)
		return
	var I: Interiors = Interiors.inst
	var c2 := Camera3D.new()
	c2.fov = 55.0
	main.add_child(c2)
	c2.current = true
	for sp in [[Vector3(4.5, 2.6, 1.0), Vector3(0, 0.4, 5.6), "genel"], [Vector3(-2.6, 1.3, 3.2), Vector3(0.5, 0.5, 5.8), "yakin"]]:
		c2.global_position = I.L(sp[0].x, sp[0].y, sp[0].z)
		c2.look_at(I.L(sp[1].x, sp[1].y, sp[1].z))
		await _shot("oda_%s_%s" % [vid, sp[2]])
	c2.queue_free()
	var G = LazyFx.g("Gamble")
	G.sit({"vid": vid, "game": String(LazyFx.g("GambleHouse").game_of(vid))})
	await get_tree().create_timer(2.5).timeout
	var s = G.cur
	if s == null:
		print("OYUN %s: MASAYA OTURULAMADI inside=%s ban=%s ryo=%s" % [vid, Interiors.inst.inside, Game.profile.get("gamble_ban", {}), Game.profile.get("ryo")])
	else:
		for r in 3:
			var t0 := Time.get_ticks_msec()
			while s.busy and Time.get_ticks_msec() - t0 < 12000:
				await get_tree().create_timer(0.2).timeout
			s.pick = r % 2
			s.bet_i = 3
			s._act()
			await get_tree().create_timer(0.4).timeout
			t0 = Time.get_ticks_msec()
			while (s.busy or s.phase in ["p", "choose"]) and Time.get_ticks_msec() - t0 < 15000:
				if not s.busy and s.phase in ["p", "choose"]:
					s._act()
				await get_tree().create_timer(0.3).timeout
			var res: Array = s.log_lines.filter(func(l): return String(l).find("Ry") >= 0 or String(l).find("draw") >= 0)
			print("OYUN %s %s el %d: net=%d  %s" % [vid, s.game, r + 1, s.net, res.slice(-1)])
		await _shot("oyun_%s" % vid)
		var pl = main.player
		var hip_sit: float = _hip(pl) - pl.global_position.y
		print("OYUN %s oturuş: kalça=%.2f m  model_lift=%.2f  görünür=%s" % [vid, hip_sit, pl.model_lift, pl.model.visible])
		var c3 := Camera3D.new()
		main.add_child(c3)
		c3.global_position = pl.global_position + pl.model.global_basis.z * 2.2 + Vector3(0.8, 1.2, 0)
		c3.look_at(pl.global_position + Vector3(0, 0.5, 0))
		c3.current = true
		await _shot("bagdas_oyuncu_%s" % vid)
		c3.queue_free()
		s.leave()
		await get_tree().create_timer(1.0).timeout
		var p0: Vector3 = pl.global_position
		print("OYUN %s kalkınca: kalça=%.2f m  model_lift=%.2f  görünür=%s  cast=%s  kilit=%.2f" % [vid, _hip(pl) - pl.global_position.y, pl.model_lift, pl.model.visible, pl.model.overlay.cast_pose.is_empty(), pl.input_locked])
		pl.facing = pl.facing + PI
		Input.action_press(OS.get_environment("DIR") if OS.get_environment("DIR") != "" else "forward")
		await get_tree().create_timer(1.2).timeout
		Input.action_release(OS.get_environment("DIR") if OS.get_environment("DIR") != "" else "forward")
		await get_tree().create_timer(0.3).timeout
		var mv: Vector3 = pl.global_position - p0
		mv.y = 0
		print("OYUN %s kalkınca yürüdü: %.2f m  kalça=%.2f  anim=%s" % [vid, mv.length(), _hip(pl) - pl.global_position.y, pl.model.current])
		await _shot("kalkti_%s" % vid)
	Interiors.inst.exit()
	await get_tree().create_timer(2.0).timeout


func _hip(pl) -> float:
	var sk: Skeleton3D = pl.model.skel
	return (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Hips")).origin).y
