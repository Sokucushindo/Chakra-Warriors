extends Node
## Kumarhane denetimi (2026-12-07): Konoha kumarhanesinin dışı (3 açı) + çevresindeki başka katı cisimle çakışma ölçümü,
## sonra içeride GAMES (virgüllü köy kimlikleri: konoha,suna,kiri,kumo,iwa) odalarında oyunu otomatik oynar, görüntü alır.
## OUT=klasör. EXT=0: dış görüntüyü atla.
var main: Node
var out := ""


func _shot(nm: String, cam: Camera3D = null) -> void:
	if cam:
		cam.current = true
	await get_tree().create_timer(0.35).timeout
	await RenderingServer.frame_post_draw
	var im = get_viewport().get_texture().get_image()
	im.resize(960, int(960.0 * im.get_height() / im.get_width()))
	im.save_jpg(out + "/" + nm + ".jpg", 0.85)


func _ready() -> void:
	out = OS.get_environment("OUT")
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.3, 0.3, 0.35), "eye": Color(0.2, 0.4, 0.9), "skin": Color(0.96, 0.8, 0.66)}
	await main._start_new_game()
	await get_tree().create_timer(8.0).timeout
	Hud.close_dialog()
	if Interiors.inst and Interiors.inst.inside != "":
		Interiors.inst.exit()
		await get_tree().create_timer(2.0).timeout
	Game.profile.erase("active_mission")
	main.world.env.time_of_day = 0.45
	WorldDay.auto = false
	Game.profile["ryo"] = 20000
	var VID := OS.get_environment("VID")
	if VID != "":
		Cheats.set_on("god", true)
		await main.fast_travel(VID)
		await get_tree().create_timer(8.0).timeout
	var door := {}
	for k in (2 if OS.get_environment("FAKE") == "1" else 120):
		for it in Interact.items:
			if String(it.get("kind", "")) == "enter" and String(it.get("room", "")) == "gamble" and (VID == "" or String(it.get("vid", "")) == VID):
				door = it
		if not door.is_empty():
			break
		await get_tree().create_timer(0.5).timeout
	if door.is_empty() and OS.get_environment("FAKE") == "1":   # eski köy önbelleği (BAKE_ANY): sahte kapı, yalnız iç mekân / masa
		door = {"kind": "enter", "room": "gamble", "pos": main.player.global_position, "out": main.player.global_position}
		OS.set_environment("EXT", "0")
	print("KUMAR kapı: ", door.get("pos", "YOK"), " ", door.get("label", ""))
	if door.is_empty():
		get_tree().quit()
		return
	var dp: Vector3 = door["pos"]
	main.player.respawn(dp + Vector3(0, 0.5, 0))
	await get_tree().create_timer(4.0).timeout
	# kapının arkasındaki bina gövdesi: kapıdan binaya doğru ışın + çevre kutu sorgusu (başka katıyla iç içe mi)
	var ss = main.player.get_world_3d().direct_space_state
	var cam := Camera3D.new()
	cam.fov = 60.0
	get_tree().current_scene.add_child(cam)
	# binanın yönü: kapıdan en yakın yola ters (yatay ışın taraması: hangi yönde 3 m içinde duvar var)
	var into := Vector3.ZERO
	for k in 16:
		var a := TAU * k / 16.0
		var dv := Vector3(cos(a), 0, sin(a))
		var q := PhysicsRayQueryParameters3D.create(dp + Vector3(0, 1.5, 0), dp + Vector3(0, 1.5, 0) + dv * 4.0)
		var h = ss.intersect_ray(q)
		if not h.is_empty():
			into += dv / maxf(0.3, (h["position"] - dp).length())
	into = into.normalized()
	print("KUMAR bina yönü: ", into)
	if OS.get_environment("EXT") != "0":
		main.player.visible = false
		var side := into.cross(Vector3.UP)
		var tgt := dp + into * 6.0 + Vector3(0, 4.0, 0)
		var views := [[-into * 22.0 + Vector3(0, 3.0, 0), "on"], [-into * 16.0 + side * 16.0 + Vector3(0, 6.0, 0), "sag"], [-into * 14.0 - side * 18.0 + Vector3(0, 2.0, 0), "sol"], [side * 26.0 + into * 6.0 + Vector3(0, 8.0, 0), "yan"], [-into * 4.0 + side * 0.5 + Vector3(0, 55.0, 0), "ust"]]
		for v in views:
			cam.global_position = tgt + v[0]
			cam.look_at(tgt)
			await _shot("kumar_dis_%s_%s" % [VID if VID != "" else "konoha", v[1]], cam)
		main.player.visible = true
	# çakışma: binanın gövdesinin içine düşen başka gövde var mı (binanın ortası: kapıdan 7 m içeri)
	var mid := dp + into * 7.5 + Vector3(0, 2.0, 0)
	var sp := PhysicsShapeQueryParameters3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(10, 3, 8)
	sp.shape = bs
	sp.transform = Transform3D(Basis.looking_at(into, Vector3.UP), mid)
	var hits = ss.intersect_shape(sp, 64)
	var bodies := {}
	for h in hits:
		bodies[str(h["collider"])] = true
	print("KUMAR gövde içinde çarpışan cisim sayısı: ", bodies.size(), " ", bodies.keys())
	# içeri
	var games := OS.get_environment("GAMES").split(",", false)
	if games.is_empty():
		games = PackedStringArray(["konoha"])
	if OS.get_environment("GAMES") == "none":
		games = PackedStringArray()
	var G = LazyFx.g("Gamble")
	for vid in games:
		var it := door.duplicate()
		it["vid"] = vid
		Interiors.inst.enter(it)
		await get_tree().create_timer(4.0).timeout
		var I: Interiors = Interiors.inst
		cam.global_position = I.L(4.5, 2.9, 1.0)
		cam.look_at(I.L(0, 0.5, 5.6))
		await _shot("kumar_ic_%s_genel" % vid, cam)
		var g := String(LazyFx.g("GambleHouse").game_of(vid))
		G.sit({"vid": vid, "game": g})
		await get_tree().create_timer(3.5).timeout
		var s = G.cur
		if s == null:
			print("KUMAR oturamadı ", vid)
			continue
		s.house["crooked"] = OS.get_environment("CROOK") == "1"
		await _shot("kumar_masa_%s_0" % vid)
		for r in 4:
			var t0 := Time.get_ticks_msec()
			while s.busy and Time.get_ticks_msec() - t0 < 15000:
				await get_tree().create_timer(0.2).timeout
			s.pick = r % 2
			s.bet_i = 3
			s._act()
			await get_tree().create_timer(0.4).timeout
			t0 = Time.get_ticks_msec()
			while (s.busy or s.phase in ["p", "choose"]) and Time.get_ticks_msec() - t0 < 20000:
				if not s.busy and s.phase in ["p", "choose"]:
					s._act()
				await get_tree().create_timer(0.3).timeout
			await _shot("kumar_masa_%s_%d" % [vid, r + 1])
			print("KUMAR %s tur %d: net=%d  log=%s" % [vid, r, s.net, s.log_lines.slice(-2)])
		var dv = s.dice.map(func(d): return [snappedf(d.global_position.y - s.T.y, 0.001), d.sleeping, s.top_face(d)])
		print("KUMAR %s zarlar (yükseklik, uyku, yüz): %s" % [vid, dv])
		s.leave()
		await get_tree().create_timer(1.0).timeout
		Interiors.inst.exit()
		await get_tree().create_timer(3.0).timeout
	if OS.get_environment("FLOW") == "1":
		await _flows(door)
	get_tree().quit()


func _enemies() -> Array:
	return get_tree().get_nodes_in_group("fighters").filter(func(n): return n is Enemy and is_instance_valid(n) and n.hp > 0)


## Hile + ihbar (sert ev: fedailer saldırır / dürüst ev: para geri + kapı dışarı) + büyük kazanç sonrası kapıda pusu
func _flows(door: Dictionary) -> void:
	var G = LazyFx.g("Gamble")
	for violent in [true, false]:
		Interiors.inst.enter(door)
		await get_tree().create_timer(4.0).timeout
		G.sit({"vid": "konoha", "game": "chohan"})
		await get_tree().create_timer(3.5).timeout
		var s = G.cur
		s.house["crooked"] = true
		s.house["violent"] = violent
		var e0 := _enemies().size()
		for r in 3:
			var t0 := Time.get_ticks_msec()
			while s.busy and Time.get_ticks_msec() - t0 < 15000:
				await get_tree().create_timer(0.2).timeout
			s.bet_i = 8
			s._act()
			await get_tree().create_timer(0.5).timeout
		var t1 := Time.get_ticks_msec()
		while s.busy and Time.get_ticks_msec() - t1 < 15000:
			await get_tree().create_timer(0.2).timeout
		print("KUMAR akış violent=%s hile=%s fark=%s kayıp(hileli)=%d net=%d" % [violent, s.cheated_any, s.noticed, s.cheated_loss, s.net])
		var ryo0 := int(Game.profile["ryo"])
		s.accuse()
		await get_tree().create_timer(2.5).timeout
		print("KUMAR ihbar sonrası: düşman +%d, para %+d, diyalog=%s, içeride=%s" % [_enemies().size() - e0, int(Game.profile["ryo"]) - ryo0, Hud.last_dialog.substr(0, 90), Interiors.inst.inside])
		await _shot("kumar_ihbar_%s" % ("sert" if violent else "durust"))
		for e in _enemies():
			if e.global_position.y > 1000.0:
				e.queue_free()
		Hud.close_dialog()
		if Interiors.inst.inside != "":
			Interiors.inst.exit()
		await get_tree().create_timer(3.0).timeout
		Game.profile.erase("gamble_ban")
	# pusu: büyük kazanç -> kumarbaz kalkar -> kapıda bekler
	Interiors.inst.enter(door)
	await get_tree().create_timer(4.0).timeout
	G.sit({"vid": "konoha", "game": "chohan"})
	await get_tree().create_timer(3.5).timeout
	var s2 = G.cur
	s2.net = 5000
	s2._check_grudge()
	print("KUMAR kin: ", s2.grudge)
	await get_tree().create_timer(2.0).timeout
	s2.leave()
	await get_tree().create_timer(1.0).timeout
	Interiors.inst.exit()
	await get_tree().create_timer(4.0).timeout
	var near := _enemies().filter(func(e): return e.global_position.distance_to(main.player.global_position) < 20.0)
	print("KUMAR pusu: kapıda %d düşman (%s)" % [near.size(), near.map(func(e): return e.display_name)])
	await _shot("kumar_pusu")
