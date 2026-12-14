extends Node
## Chidori Eisō: oyuncu kukla hedefe atar; kare kare görüntü + hasar / hata
var main: Node


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "raiton", "hair_style": "diken", "hair": Color(0.2, 0.2, 0.2), "top": Color(0.15, 0.2, 0.33), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	await main._start_new_game()
	await _w(2.0)
	Hud.close_dialog()
	var pl = main.player
	if Interiors.inst and Interiors.inst.inside != "":
		await Interiors.inst.exit()
	var L: Array = LegendPaths.lairs["chidori"]
	var c0 = Vector3(L[0], 0, -L[1])
	c0.y = Game.terrain_height(c0.x, c0.z)
	pl.respawn(c0 + Vector3(0, 1, 4))
	await _w(6.0)
	if not Game.profile.has("mastery"):
		Game.profile["mastery"] = {}
	for k in ["ninjutsu", "chakra", "speed", "taijutsu"]:
		Game.profile["mastery"][k] = 200.0
	var p0: Vector3 = pl.global_position
	var fw: Vector3 = Vector3(0, 0, -1)
	fw.y = 0
	fw = fw.normalized()
	var d = LazyFx.g("TrainingDummy").new()
	d.max_hp = 1e9
	d.hp = 1e9
	get_tree().current_scene.add_child(d)
	d.global_position = p0 + fw * 10.0
	await _w(0.5)
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.current = true
	cam.global_position = p0 + fw * 5.0 + fw.cross(Vector3.UP) * 6.0 + Vector3.UP * 1.8
	cam.look_at(p0 + fw * 5.0 + Vector3.UP)
	Game.profile["learned"] = Game.profile.get("learned", []) + ["chidori_eiso"]
	pl.max_chakra = 900.0
	pl.chakra = 900.0
	pl.combat.lock_target = d
	var hp0 = d.hp
	var r = pl.combat.begin_cast("chidori_eiso")
	print("EI cast donus %s" % str(r))
	var tms = [0.45, 0.52, 0.65, 0.85, 1.05, 1.25]
	var t0 = Time.get_ticks_msec()
	for i in tms.size():
		while (Time.get_ticks_msec() - t0) / 1000.0 < tms[i]:
			await get_tree().process_frame
		await main.shot("eiso_%d" % i)
	await _w(0.5)
	print("EI hasar %.0f" % (hp0 - d.hp))
	cam.current = false
	d.queue_free()
	var LP = LegendPaths.node()
	LP.start_drill("chidori", "chidori_eiso")
	Hud.close_dialog()
	await _w(0.5)
	var ds: Array = LP.drill["dummies"].filter(func(x): return is_instance_valid(x) and x.has_meta("drill"))
	print("EI drill hedef %d gereken %d" % [ds.size(), int(LP.drill["n"])])
	for i in 4:
		var dd: Node3D = ds[i % ds.size()]
		var q = dd.global_position + Vector3(-11.0, 0, 0)
		q.y = Game.ground_height(q.x, q.z) + 0.1
		pl.global_position = q
		pl.velocity = Vector3.ZERO
		await _w(0.4)
		pl.chakra = 900.0
		pl.combat.cooldowns.clear()
		pl.combat.lock_target = dd
		pl.combat.begin_cast("chidori_eiso")
		await _w(0.6)
		if i == 0:
			cam.current = true
			cam.global_position = q + Vector3(5.5, 2.0, 6.0)
			cam.look_at(q + Vector3(5.5, 1.0, 0))
			await main.shot("eiso_drill")
			cam.current = false
		await _w(1.0)
		print("EI drill atis %d sayac %d" % [i + 1, int(LP.drill.get("c", -1))])
	get_tree().quit()
