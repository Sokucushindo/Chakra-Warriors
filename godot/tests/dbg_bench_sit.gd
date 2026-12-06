extends Node
## 2026-12-06 kro.png: park bankına oturan yaşlı bankın arkasında tabureye oturuyordu. Köyün bank yerlerine git, oturanı ölç + görüntü.
## env VID (köy, varsayılan suna)
var main: Node
func _ready() -> void:
	await get_tree().process_frame
	var vid := OS.get_environment("VID") if OS.get_environment("VID") != "" else "suna"
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "village": vid, "element": "katon", "hair_style": "diken", "hair": Color(0.2, 0.2, 0.2), "top": Color(0.3, 0.3, 0.4), "pants": Color(0.15, 0.15, 0.2), "skin": Color(0.95, 0.8, 0.66), "eye": Color(0.2, 0.4, 0.9), "age": "adult"}
	main._start_new_game()
	await get_tree().create_timer(6.0).timeout
	while is_instance_valid(main.loading):
		await get_tree().create_timer(0.5).timeout
	await get_tree().create_timer(3.0).timeout
	Hud.close_dialog()
	if Interiors.inst.inside != "":
		Interiors.inst.exit()
		await get_tree().create_timer(3.0).timeout
	var pl = main.player
	var VL = load("res://scripts/world/village_life.gd")
	var bs: Array = (VL.sites.get(vid, []) as Array).filter(func(s): return s.get("type", "") == "bench")
	print("BENCH bank yeri=%d" % bs.size())
	var n := 0
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.fov = 50.0
	for s in bs.slice(0, 4):
		var p: Vector3 = s["pos"]
		pl.respawn(p + Vector3(4, 1, 4))
		await get_tree().create_timer(9.0).timeout
		for v in get_tree().get_nodes_in_group("talkers"):
			if v is Villager and v.role == "sitter" and v.global_position.distance_to(p) < 2.5:
				var hp: Vector3 = v._hips_w()
				print("BENCH oturan tabure=%s oturak_y=%.2f zemin=%.2f kalça-bank yatay=%.2f" % [v._stool != null, v._seat_y - p.y, 0.0, Vector2(hp.x - p.x, hp.z - p.z).length()])
				Hud.visible = false
				cam.current = true
				var fwd: Vector3 = v.model.global_basis.z
				fwd.y = 0.0
				fwd = fwd.normalized()
				var ss = v.get_world_3d().direct_space_state
				for sg in [1.0, -1.0]:
					var q := PhysicsRayQueryParameters3D.create(hp + Vector3.UP * 0.3, hp + Vector3.UP * 0.3 + fwd * sg * 1.2)
					q.exclude = [v.get_rid()]
					var h = ss.intersect_ray(q)
					print("BENCH ışın %s: %s" % ["model+Z" if sg > 0 else "model-Z", "%.2f m" % (h["position"] - hp - Vector3.UP * 0.3).length() if not h.is_empty() else "yok"])
				var q2 := PhysicsRayQueryParameters3D.create(hp + Vector3.UP * 0.5, hp + Vector3.DOWN * 0.3)
				q2.exclude = [v.get_rid()]
				var h2 = ss.intersect_ray(q2)
				var dd: Vector3 = hp - p; print("BENCH seat_off=%s model.pos=%s kalça: ileri(model+Z)=%.2f yan=%.2f  kök-site=%.2f" % [v._seat_off, v.model.position, dd.dot(fwd), dd.dot(fwd.cross(Vector3.UP)), (v.global_position - p).length()]); print("BENCH kalça altı: %s" % (str(snappedf(h2["position"].y - p.y, 0.01)) if not h2.is_empty() else "yok"))
				for vv in [["on", fwd * 2.6 + Vector3.UP * 0.6], ["yan", fwd.cross(Vector3.UP) * 2.6 + Vector3.UP * 0.6]]:
					cam.global_position = hp + vv[1]
					cam.look_at(hp)
					await get_tree().create_timer(0.3).timeout
					get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/bench_%d_%s.png" % [n, vv[0]])
				n += 1
				cam.current = false
				Hud.visible = true
	get_tree().quit()
