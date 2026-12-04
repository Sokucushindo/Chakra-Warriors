extends Node
## Köy yürüme hattı engel taraması (2026-12-04): VID=köy, PATH="x,n;x,n;..." (köy yereli). Her parça boyunca 0.6 / 1.2 m
## yükseklikten zemini izleyerek 2 m adımla yatay ışın atar; çarpan her şeyi (şekil, gövde adı, konum) "PR" satırıyla yazar.
## Ayrıca WALK=1: oyuncuyu hat boyunca gerçekten yürütür (hedefe doğru hız), takıldığı yerleri "PW" ile yazar.
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	var vid := OS.get_environment("VID") if OS.get_environment("VID") != "" else "konoha"
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "none", "village": vid, "element": "katon", "hair_style": "diken", "hair": Color(0.85, 0.3, 0.12), "top": Color(0.9, 0.45, 0.12), "eye": Color(0.2, 0.4, 0.9), "skin": Color(0.96, 0.8, 0.66)}
	await main._start_new_game()
	await get_tree().create_timer(2.0).timeout
	Hud.close_dialog()
	if Interiors.inst.inside != "":
		Interiors.inst.exit()
		await get_tree().create_timer(3.0).timeout
	var v = Game.village(vid)
	var c = Game.from_map(Vector2(v["x"], v["y"]))
	var pts: Array = []
	var ps := OS.get_environment("PATH_PTS")
	if ps == "" and not v.get("gates", []).is_empty():   # ana kapıdan Kage kapısına
		var ga := deg_to_rad(float(v["gates"][0]))
		var rr := float(v["r"])
		ps = "%f,%f;%f,%f;%f,%f;0,-75" % [sin(ga) * rr * 0.9, cos(ga) * rr * 0.9, sin(ga) * rr * 0.5, cos(ga) * rr * 0.5, sin(ga) * 130.0, cos(ga) * 130.0]
		print("PR hat ", ps)
	for s in ps.split(";", false):
		var f = s.split_floats(",")
		pts.append(Vector3(c.x + f[0], 0, c.z - f[1]))
	main.player.respawn(pts[0] + Vector3(0, Game.terrain_height(pts[0].x, pts[0].z) + 1.0, 0))
	await get_tree().create_timer(float(OS.get_environment("WAIT")) if OS.get_environment("WAIT") != "" else 40.0).timeout
	var space = main.player.get_world_3d().direct_space_state
	var hits := 0
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var e: Vector3 = pts[i + 1]
		var L := Vector2(e.x - a.x, e.z - a.z).length()
		var d := 0.0
		while d < L:
			var p0 := a.lerp(e, d / L)
			var p1 := a.lerp(e, minf(d + 2.0, L) / L)
			for hh in [0.6, 1.4]:
				var y0: float = _ground(space, p0) + hh
				var y1: float = _ground(space, p1) + hh
				var q := PhysicsRayQueryParameters3D.create(Vector3(p0.x, y0, p0.z), Vector3(p1.x, y1, p1.z))
				q.exclude = [main.player.get_rid()]
				var r = space.intersect_ray(q)
				if not r.is_empty():
					var col = r["collider"]
					hits += 1
					if hits < 60:
						print("PR parca %d d %.0f h %.1f carpti %s (%s) yer %s" % [i, d, hh, col.name if col else "?", col.get_parent().name if col and col.get_parent() else "", str(r["position"] - c).replace(" ", "")])
					break
			d += 2.0
	print("PR toplam carpma %d" % hits)
	if OS.get_environment("WALK") != "":
		var pl = main.player
		for i in range(1, pts.size()):
			var tgt: Vector3 = pts[i]
			var t := 0.0
			var last: Vector3 = pl.global_position
			var stuck := 0.0
			while Vector2(pl.global_position.x - tgt.x, pl.global_position.z - tgt.z).length() > 3.0 and t < 120.0:
				var dir := Vector3(tgt.x - pl.global_position.x, 0, tgt.z - pl.global_position.z).normalized()
				pl.velocity.x = dir.x * 9.0
				pl.velocity.z = dir.z * 9.0
				await get_tree().physics_frame
				t += get_physics_process_delta_time()
				if fmod(t, 1.0) < get_physics_process_delta_time():
					if pl.global_position.distance_to(last) < 1.0:
						stuck += 1.0
						print("PW takildi parca %d konum %s" % [i, str(pl.global_position - c).replace(" ", "")])
						if stuck > 4.0:
							pl.global_position = Vector3(tgt.x, pl.global_position.y + 4.0, tgt.z)   # sonraki parçaya geç
							break
					last = pl.global_position
			print("PW parca %d vardi=%s sure %.0f sn" % [i, Vector2(pl.global_position.x - tgt.x, pl.global_position.z - tgt.z).length() <= 3.0, t])
	get_tree().quit()


func _ground(space, p: Vector3) -> float:
	var gt: float = Game.terrain_height(p.x, p.z)
	var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, gt + 2.5, p.z), Vector3(p.x, gt - 3.0, p.z))
	q.exclude = [main.player.get_rid()]
	var r = space.intersect_ray(q)
	return float(r["position"].y) if not r.is_empty() else gt
