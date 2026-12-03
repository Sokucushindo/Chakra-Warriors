extends Node
## Kannabi / Tenchi köprüleri: yarık derinliği, güvertede yürüme (bırakılan oyuncu güverteye oturuyor mu), bölge adı, görüntüler
var main: Node


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "kusa", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.3, 0.35, 0.28), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	await _w(3.0)
	Hud.close_dialog()
	Cheats.set_on("god", true)
	var pl = main.player
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.fov = 60
	for rv in Game.ravines:
		var c: Vector2 = rv["c"]
		var dir: Vector2 = rv["dir"]
		var perp := Vector2(-dir.y, dir.x)
		var cw: Vector3 = Vector3(c.x, float(rv["y"]), -c.y)
		print("BR %s c=%s y=%.1f ya=%.1f yb=%.1f dip=%.1f bolge=%s" % [rv["id"], c, rv["y"], rv["ya"], rv["yb"], Game.terrain_height(c.x + perp.x * 3.0, -(c.y + perp.y * 3.0)), Game.region_name(cw)])
		pl.global_position = cw + Vector3(0, 3, 0)
		await _w(5.0)
		var span: float = float(rv["hw"]) + 16.0
		var ys := []
		for k in 9:
			var u: float = -span + 2.0 * span * k / 8.0
			var q := c + dir * u
			pl.global_position = Vector3(q.x, float(rv["y"]) + float(rv["arch"]) * sin(PI * k / 8.0) + 2.0, -q.y)
			pl.velocity = Vector3.ZERO
			await _w(0.7)
			ys.append(snappedf(pl.global_position.y - float(rv["y"]), 0.1))
		print("BR %s guverte_y_ofset=%s" % [rv["id"], ys])
		var rd = Game.roads.filter(func(r): return r.has("ys") and (r["pts"] as PackedVector2Array).size() > 0 and Vector2(r["pts"][0]).distance_to(c) < 99999 and (r["ys"] as Array).filter(func(x): return not is_nan(float(x))).size() > 0)
		print("BR yol ys sayisi=", rd.map(func(r): return "%s-%s:%d" % [r["a"], r["b"], (r["ys"] as Array).filter(func(x): return not is_nan(float(x))).size()]))
		cam.current = true
		var shots = [["yan", cw + Vector3(perp.x, 0, -perp.y) * 90.0 + Vector3(0, 6, 0), cw + Vector3(0, -12, 0)],
			["ust", cw + Vector3(-dir.x, 0, dir.y) * (span + 25.0) + Vector3(0, 4, 0), cw + Vector3(dir.x, 0, -dir.y) * 20.0],
			["dip", cw + Vector3(perp.x, 0, -perp.y) * 45.0 + Vector3(0, -float(rv["depth"]) + 6.0, 0), cw + Vector3(0, 2, 0)]]
		for s in shots:
			cam.global_position = s[1]
			cam.look_at(s[2])
			await _w(0.8)
			await main.shot("br_%s_%s" % [String(rv["id"]).left(4), s[0]])
		cam.current = false
	get_tree().quit()
