extends Node
## Mezarlık yerleri (2026-12-05, Discord "the cemetery ......"): her köyde mezarlık düz, köy zemininde, yapısız yerde mi.
## VIDS=köy,... (boşsa hepsi). Çıktı: GY satırları + gy_<köy> görüntüsü (yukarıdan çapraz).
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.85, 0.3, 0.12), "top": Color(0.9, 0.45, 0.12), "eye": Color(0.2, 0.4, 0.9), "skin": Color(0.96, 0.8, 0.66), "age": "adult"}
	await main._start_new_game()
	await get_tree().create_timer(9.0).timeout
	Hud.close_dialog()
	if Interiors.inst.inside != "":
		Interiors.inst.exit()
		await get_tree().create_timer(3.0).timeout
	var pl = main.player
	var vids := []
	if OS.get_environment("VIDS") != "":
		vids = Array(OS.get_environment("VIDS").split(",", false))
	else:
		for v in Game.world_info.get("villages", []):
			vids.append(String(v["id"]))
	var cam = Camera3D.new()
	main.add_child(cam)
	for vid in vids:
		var v = Game.village(vid)
		var c = Game.from_map(Vector2(v["x"], v["y"]))
		pl.respawn(Vector3(c.x, Game.terrain_height(c.x, c.z) + 1.0, c.z))
		pl.set_physics_process(true)
		await get_tree().create_timer(float(OS.get_environment("WAIT")) if OS.get_environment("WAIT") != "" else 16.0).timeout
		if OS.get_environment("WHY") != "":
			var why := {"yol": 0, "su": 0, "egim": 0, "yuks": 0, "alcak": 0, "yapi": 0, "ok": 0}
			var cc := Vector2(v["x"], v["y"])
			var h0 := Graveyard._base_h(c, float(v["r"]))
			for f in [1.08, 1.26, 0.9, 0.74]:
				for k in 24:
					var q: Vector2 = cc + Vector2(sin(k * TAU / 24.0), cos(k * TAU / 24.0)) * float(v["r"]) * f
					var w: Vector3 = Game.from_map(q)
					if Game.road_dist(w.x, w.z) < 6.0:
						why["yol"] += 1; continue
					var lo := 1e9; var hi := -1e9; var wet := false
					for ix in [-16.0, 0.0, 16.0]:
						for iz in [-12.0, 0.0, 12.0]:
							var h := Game.terrain_height(w.x + ix, w.z + iz)
							if Game.ground_height(w.x + ix, w.z + iz) > h + 0.05: wet = true
							lo = minf(lo, h); hi = maxf(hi, h)
					if wet: why["su"] += 1
					elif hi - lo > 3.2: why["egim"] += 1
					elif absf((hi + lo) * 0.5 - h0) > 14.0: why["yuks"] += 1
					elif lo < 0.8: why["alcak"] += 1
					elif not Graveyard._hits(pl.get_world_3d().direct_space_state, Vector3(w.x, hi + 2.2, w.z), Vector3(16, 2, 12)).is_empty(): why["yapi"] += 1
					else: why["ok"] += 1
			print("GYW %s h0=%.1f %s" % [vid, h0, str(why)])
		var gy: Node3D = null
		for ch in get_tree().current_scene.get_children():
			if ch is Graveyard and ch.vid == vid:
				gy = ch
		if gy == null:
			print("GY %s YOK" % vid)
			continue
		var gp: Vector3 = gy.global_position
		var cached = Game.profile.get("flags", {}).get("graveyards4", {}).has(vid)
		var hs := []
		for ix in [-14.0, 0.0, 14.0]:
			for iz in [-10.0, 0.0, 10.0]:
				hs.append(snappedf(Game.terrain_height(gp.x + ix, gp.z + iz) - gp.y, 0.1))
		var blk := Graveyard._hits(pl.get_world_3d().direct_space_state, gp + Vector3(0, 3.0, 0), Vector3(12.0, 1.0, 8.0), 4)
		var names := []
		for b in blk:
			names.append(String(b["collider"].name) + "/" + String(b["collider"].get_parent().name if b["collider"].get_parent() else ""))
		print("GY %s merkez_uzak=%d r=%d kayit=%s yukseklik_farki=%s ust_engel=%s" % [vid, int(Vector2(gp.x - c.x, gp.z - c.z).length()), int(v["r"]), str(cached), str(hs), str(names)])
		pl.respawn(gp + Vector3(0, 1.0, 14.0))
		pl.set_physics_process(false)
		await get_tree().create_timer(2.0).timeout
		var to_c := Vector3(c.x - gp.x, 0, c.z - gp.z).normalized()
		cam.current = true
		cam.global_position = gp - to_c * 30.0 + Vector3.UP * 22.0
		cam.look_at(gp, Vector3.UP)
		await get_tree().create_timer(0.5).timeout
		await main.shot("gy_" + vid)
		Hud.close_dialog()
		for k in 4:   # yerden dört yön (duvarın / tepenin içinde mi)
			var ang := k * TAU / 4.0 + 0.4
			cam.global_position = gp + Vector3(sin(ang), 0, cos(ang)) * 24.0 + Vector3.UP * 2.2
			cam.global_position.y = maxf(cam.global_position.y, Game.terrain_height(cam.global_position.x, cam.global_position.z) + 1.8)
			cam.look_at(gp + Vector3.UP * 0.8, Vector3.UP)
			await get_tree().create_timer(0.4).timeout
			await main.shot("gy_%s_yer%d" % [vid, k])
		# çevrede 40 m içindeki çarpışma gövdeleri (duvar / plato) ve mezarlık kenarına uzaklık
		var near := Graveyard._hits(pl.get_world_3d().direct_space_state, gp + Vector3(0, 3.0, 0), Vector3(22.0, 3.0, 18.0), 16)
		var nn := []
		for b2 in near:
			nn.append(String(b2["collider"].name) + "/" + String(b2["collider"].get_parent().name if b2["collider"].get_parent() else ""))
		print("GY %s cevre_22m=%s" % [vid, str(nn)])
		cam.current = false
		pl.set_physics_process(true)
	get_tree().quit()
