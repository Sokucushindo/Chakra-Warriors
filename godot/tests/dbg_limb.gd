extends Node
## Dal koşusu: ormanda yatay bir dalın altına fırla -> yapış -> dal boyunca / çevresinde koş -> uçta sıçra
var main: Node


func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/limb_%s.png" % n)


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	while main.loading != null:
		await get_tree().process_frame
	await get_tree().create_timer(1.0).timeout
	Hud.close_dialog()
	WorldDay.auto = false
	Game.world.env.time_of_day = 0.45
	var pl = main.player
	pl.max_chakra = 500.0
	pl.chakra = 500.0
	var v = Game.village("konoha")
	var R = float(v["r"])
	var best = null
	for spot in [Vector2(-300, -R - 600), Vector2(-700, -R - 500), Vector2(-900, -R - 200), Vector2(0, -R - 420)]:
		pl.respawn(Game.from_map(Vector2(v["x"], v["y"]) + spot))
		await get_tree().create_timer(6.0).timeout
		var bd := 1e9
		for sb in Game.world.vegetation.bodies:
			if sb.position.y < -1000.0:
				continue
			for ch in sb.get_children():
				if not ch.has_meta("limb") or ch.disabled:
					continue
				var gx: Transform3D = ch.global_transform
				var u: Vector3 = gx.basis.y.normalized()
				var c: Vector3 = gx.origin
				var hh: float = c.y - Game.ground_height(c.x, c.z)
				if absf(u.y) > 0.75 or hh < 4.5 or hh > 25.0 or (ch.shape as CapsuleShape3D).height < 2.0:
					continue
				var dd: float = c.distance_to(pl.global_position)
				if dd < bd:
					bd = dd
					best = ch
		var nl := 0
		for sb in Game.world.vegetation.bodies:
			for ch in sb.get_children():
				if ch.has_meta("limb") and not ch.disabled:
					nl += 1
		print("LIMB nokta limb sayisi=", nl, " govde=", Game.world.vegetation.bodies.filter(func(b): return b.position.y > -1000.0).size())
		if best != null:
			break
	if best == null:
		print("LIMB dal bulunamadi")
		get_tree().quit()
		return
	var gx2: Transform3D = best.global_transform
	var c2: Vector3 = gx2.origin
	print("LIMB dal: yukseklik %.1f boy %.1f yaricap %.2f" % [c2.y - Game.ground_height(c2.x, c2.z), best.shape.height, best.shape.radius])
	# dalın altından yukarı fırlat
	pl.global_position = c2 - Vector3.UP * 2.6
	pl.velocity = Vector3.UP * 14.0
	pl.grounded = false
	var t := 0.0
	while t < 1.5 and not pl.limb_on:
		await get_tree().physics_frame
		t += 1.0 / 60.0
	print("LIMB yapisti=%s sure=%.2f normal=%s" % [pl.limb_on, t, str(pl.wall_n)])
	if not pl.limb_on:
		await _shot("yok")
		get_tree().quit()
		return
	var cam = Camera3D.new()
	main.add_child(cam)
	var side: Vector3 = pl.limb_u.cross(Vector3.UP).normalized()
	var look = func():
		cam.global_position = pl.global_position + side * 3.2 + Vector3.UP * 0.3 - pl.limb_u * 0.8
		cam.look_at(pl.global_position, Vector3.UP)
		cam.current = true
	look.call()
	await get_tree().create_timer(0.4).timeout
	await _shot("1_alt")
	# kamera yönüne göre ileri: dal ekseni boyunca
	var t0: float = pl.limb_t
	pl.yaw = rad_to_deg(atan2(-pl.limb_u.x, -pl.limb_u.z)) + 180.0
	Input.action_press("forward")
	await get_tree().create_timer(0.35).timeout
	Input.action_release("forward")
	look.call()
	print("LIMB ileri: t %.2f -> %.2f limb=%s" % [t0, pl.limb_t, pl.limb_on])
	await _shot("2_ileri")
	# yana: dalın çevresinde dön
	var n0: Vector3 = pl.wall_n
	Input.action_press("left")
	await get_tree().create_timer(0.25).timeout
	Input.action_release("left")
	look.call()
	print("LIMB yana: normal %s -> %s limb=%s" % [str(n0.snapped(Vector3.ONE * 0.01)), str(pl.wall_n.snapped(Vector3.ONE * 0.01)), pl.limb_on])
	await _shot("3_yan")
	Input.action_press("left")
	await get_tree().create_timer(0.25).timeout
	Input.action_release("left")
	look.call()
	print("LIMB yana2: normal %s limb=%s" % [str(pl.wall_n.snapped(Vector3.ONE * 0.01)), pl.limb_on])
	await _shot("4_ust")
	# uca koş
	Input.action_press("forward")
	var tt := 0.0
	while tt < 3.0 and pl.limb_on:
		await get_tree().physics_frame
		tt += 1.0 / 60.0
	Input.action_release("forward")
	print("LIMB uc: limb=%s hiz=%s sure=%.2f" % [pl.limb_on, str(pl.velocity.snapped(Vector3.ONE * 0.1)), tt])
	# gövdeden tırman: dalın altına varınca dala geçiyor mu
	var la: Vector3 = pl.limb_a
	var dirh := Vector3(pl.limb_u.x, 0, pl.limb_u.z).normalized()
	pl._leave_wall()
	var trunk: Vector3 = pl.limb_tree
	var start: Vector3 = Vector3(la.x, 0, la.z) + dirh * 1.2
	start.y = Game.ground_height(start.x, start.z) + 0.2
	pl.global_position = start
	pl.velocity = Vector3.ZERO
	pl.yaw = rad_to_deg(atan2(dirh.x, dirh.z))
	await get_tree().create_timer(0.3).timeout
	Input.action_press("forward")
	var t3 := 0.0
	var walled := false
	while t3 < 6.0 and not pl.limb_on:
		await get_tree().physics_frame
		t3 += 1.0 / 60.0
		walled = walled or pl.wall_n != Vector3.ZERO
		if pl.wall_n != Vector3.ZERO and not pl.limb_on:
			pl.yaw = rad_to_deg(atan2(pl.wall_n.x, pl.wall_n.z))   # oyuncu gibi kamerayı gövdeye çevir
		if int(t3 * 60.0) % 20 == 0:
			print("LIMB iz t=%.1f y=%.1f duvar=%s stall=%.2f hiz=%s" % [t3, pl.global_position.y - start.y, str(pl.wall_n.snapped(Vector3.ONE * 0.1)), pl.wall_stall, str(pl.velocity.snapped(Vector3.ONE * 0.1))])
	Input.action_release("forward")
	print("LIMB govdeden: duvar=%s dal=%s sure=%.1f y=%.1f dal_y=%.1f" % [walled, pl.limb_on, t3, pl.global_position.y - start.y, la.y - start.y])
	if pl.limb_on:
		await get_tree().create_timer(0.3).timeout
		look.call()
		await _shot("5_govdeden")
	get_tree().quit()
