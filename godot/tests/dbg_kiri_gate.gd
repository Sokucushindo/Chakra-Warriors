extends Node
## Kiri kapısı: kapının yerini kayalık sur, yol ve sokaklarla birlikte görüntüle (yukarıdan + yoldan) — GATE satırları
var main: Node


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "", "village": "kiri", "element": "suiton", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	await _w(6.0)
	Hud.close_dialog()
	if Interiors.inst.inside != "":
		Interiors.inst.exit()
		while Interiors.inst.busy or Interiors.inst.inside != "":
			await _w(0.3)
	var v = Game.village("kiri")
	var r := float(v["r"])
	print("GATE r=%.0f gates=%s base=%s" % [r, str(v.get("gates", [])), str(v.get("base"))])
	var pl = main.player
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.far = 4000.0
	cam.current = true
	Hud.show_game_hud(false)
	for ga in v.get("gates", []):
		var o := Builder.rot(0.0, r * 0.97 - 72.0, float(ga))
		var ring := Builder.rot(0.0, r * 0.97, float(ga))
		var wp: Vector3 = Game.from_map(Vector2(float(v["x"]) + o.x, float(v["y"]) - o.y))
		var wp2: Vector3 = Game.from_map(Vector2(float(v["x"]) + o.x, float(v["y"]) + o.y))
		# hangi işaret doğru: gerçek kapı kulesi yakınında çarpışma var mı
		var space = get_viewport().get_world_3d().direct_space_state
		pl.respawn(wp2 + Vector3(0, 2, 0))
		await _w(5.0)
		for cand in [wp, wp2]:
			var h = space.intersect_ray(PhysicsRayQueryParameters3D.create(cand + Vector3(20.5, 80, 0), cand + Vector3(20.5, -50, 0), 1))
			print("GATE aday=%s kule_ust=%s" % [str(cand), str(h.get("position", "-"))])
		var gy: float = Game.ground_height(wp2.x, wp2.z)
		var ctr := Vector3(wp2.x, gy, wp2.z)
		cam.global_position = ctr + Vector3(0, 420, 1)
		cam.look_at(ctr, Vector3.FORWARD)
		await _w(2.0)
		await main.shot("kiri_gate_ust_%d" % int(ga))
		var outdir := Vector3(ring.x, 0, ring.y).normalized()
		cam.global_position = ctr + outdir * 160.0 + Vector3(0, 40, 0)
		cam.look_at(ctr + Vector3(0, 10, 0))
		await _w(2.0)
		await main.shot("kiri_gate_dis_%d" % int(ga))
		cam.global_position = ctr - outdir * 120.0 + Vector3(0, 30, 0)
		cam.look_at(ctr + Vector3(0, 10, 0))
		await _w(2.0)
		await main.shot("kiri_gate_ic_%d" % int(ga))
	get_tree().quit()
