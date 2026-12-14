extends Node
## Chidori yolu: Chidori Senbon antrenmanı (hedefler görünüyor mu, tekniğin iğneleri sayılıyor mu) + usta duruşu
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
	var LP = LegendPaths.node()
	var L: Array = LegendPaths.lairs["chidori"]
	var c = Vector3(L[0], 0, -L[1])
	c.y = Game.terrain_height(c.x, c.z)
	main.world.env.time_of_day = 0.42
	if Interiors.inst and Interiors.inst.inside != "":
		await Interiors.inst.exit()
	pl.respawn(c + Vector3(0, 1, 24))
	await _w(7.0)
	if not Game.profile.has("mastery"):
		Game.profile["mastery"] = {}
	for k in ["ninjutsu", "chakra", "speed", "taijutsu"]:
		Game.profile["mastery"][k] = 200.0
	Game.profile["learned"] = Game.profile.get("learned", []) + ["raiton_chidori"]
	LP.start_drill("chidori", "chidori_senbon")
	Hud.close_dialog()
	await _w(0.5)
	var ds: Array = LP.drill["dummies"].filter(func(x): return is_instance_valid(x) and x.has_meta("drill"))
	print("CD hedef %d, gereken %d, sure %.0f" % [ds.size(), int(LP.drill["n"]), float(LP.drill["time"])])
	var d0: Node3D = ds[0]
	var fwd: Vector3 = (d0.global_position - LP.drill["center"])
	fwd.y = 0
	fwd = fwd.normalized() if fwd.length() > 0.1 else Vector3.FORWARD
	pl.global_position = d0.global_position - fwd * 11.0 + Vector3(0, 0.0, 0)
	pl.global_position.y = Game.ground_height(pl.global_position.x, pl.global_position.z) + 0.2
	pl.look_at_dir(fwd) if pl.has_method("look_at_dir") else null
	await _w(1.0)
	await main.shot("cd_hedef")
	for i in 4:
		pl.max_chakra = 900.0
		pl.chakra = 900.0
		pl.combat.cooldowns.clear()
		pl.combat.lock_target = d0
		Game.profile["learned"] = Game.profile.get("learned", []) + ["chidori_senbon"]
		pl.combat.begin_cast("chidori_senbon")
		await _w(0.25)
		if i == 0:
			await main.shot("cd_atis")
		await _w(1.6)
		print("CD atis %d: sayac %d / %d (mesaj '%s')" % [i + 1, int(LP.drill.get("c", -1)), int(LP.drill.get("n", 0)), Hud.msg_lbl.text])
	var cam0 = Camera3D.new()
	main.add_child(cam0)
	cam0.current = true
	cam0.global_position = pl.global_position + Vector3.UP * 2.5 - fwd * 2.0
	cam0.look_at(d0.global_position)
	await _w(0.5)
	await main.shot("cd_tahta")
	print("CD yazi: " + Hud.objective_lbl.text if "objective_lbl" in Hud else "")
	var men: Node3D = null
	for m in get_tree().current_scene.find_children("*", "CharacterModel", true, false):
		for ch in m.get_children():
			if ch is Label3D and String(ch.text).begins_with("Raik"):
				men = m
	if men:
		var cam = Camera3D.new()
		main.add_child(cam)
		cam.current = true
		var fw: Vector3 = men.global_transform.basis.z
		for v in [["on", fw * 4.0 + Vector3.UP * 1.4], ["yan", fw.cross(Vector3.UP) * 4.0 + Vector3.UP * 1.2]]:
			cam.global_position = men.global_position + v[1]
			cam.look_at(men.global_position + Vector3.UP * 1.0)
			await _w(0.5)
			await main.shot("cd_usta_" + v[0])
		var gy = Game.ground_height(men.global_position.x, men.global_position.z)
		print("CD usta y %.2f zemin %.2f egim rot %s" % [men.global_position.y, gy, str(men.global_rotation_degrees)])
	get_tree().quit()
