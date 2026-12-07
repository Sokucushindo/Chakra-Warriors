extends Node
## 2026-12-07 (zort.png / YARRAK.png): antrenman sahası ağaçları (yanıp sönme + içinden geçme) ve ormandaki kanal suyu.
## Antrenman sahası: en yakın ağaçların gövdesine yatay ışın (çarpışma var mı) + 3 kare görüntü (titreme).
## Kanal: köy merkezinden en uzak kanal su parçası (köprüden uzak), yanında görüntü + o noktada su mesh'i görünür mü. OUT=klasör
var main: Node
var out := ""


func _shot(nm: String) -> void:
	await get_tree().create_timer(0.4).timeout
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
	var pl = main.player
	# antrenman sahası
	var tr := {}
	for it in Interact.items:
		if String(it.get("kind", "")) == "training":
			if tr.is_empty() or (it["pos"] as Vector3).distance_to(pl.global_position) < (tr["pos"] as Vector3).distance_to(pl.global_position):
				tr = it
	print("AGAC antrenman: ", tr.get("pos", "YOK"))
	if not tr.is_empty():
		var tp: Vector3 = tr["pos"]
		pl.respawn(tp + Vector3(0, 1, 0))
		await get_tree().create_timer(5.0).timeout
		var ss = pl.get_world_3d().direct_space_state
		# çevrede 60 m içinde ışın yelpazesi: çarpan ağaç gövdesi var mı (kapsül şekilli)
		var caps := 0
		var rays := 0
		for r in [8.0, 16.0, 24.0, 32.0, 40.0]:
			for k in 24:
				var a := TAU * k / 24.0
				var o: Vector3 = tp + Vector3(cos(a), 0, sin(a)) * r
				o.y = Game.terrain_height(o.x, o.z) + 1.2
				var q := PhysicsRayQueryParameters3D.create(o, o + Vector3(cos(a + 1.57), 0, sin(a + 1.57)) * 8.0)
				var h = ss.intersect_ray(q)
				rays += 1
				if not h.is_empty() and h["shape"] >= 0:
					var co = h["collider"]
					var sh = co.shape_owner_get_owner(co.shape_find_owner(h["shape"])) if co is CollisionObject3D else null
					if sh is CollisionShape3D and sh.shape is CapsuleShape3D:
						caps += 1
		print("AGAC gövde kapsülüne çarpan ışın: %d / %d" % [caps, rays])
		# gerçek ağaçlar: çizilen ağaç MultiMesh örnekleri (en yakın 8); her birinin gövdesine 3 m'den ışın
		var tl := []
		for mmi in get_tree().current_scene.find_children("*", "MultiMeshInstance3D", true, false):
			var mm: MultiMesh = mmi.multimesh
			if mm == null or mm.mesh == null or not (mm.mesh.has_meta("anime_tree") or mm.mesh.has_meta("trunk")):
				continue
			for i in mm.instance_count:
				var o: Vector3 = mmi.global_transform * mm.get_instance_transform(i).origin
				if o.distance_to(tp) < 90.0:
					tl.append([o.distance_to(tp), o, mmi.visible, mmi.visibility_range_begin, mmi.visibility_range_end, String(mmi.visibility_parent)])
		tl.sort_custom(func(x, y): return x[0] < y[0])
		var seen := {}
		var hit_n := 0
		var tested := 0
		for e in tl:
			var o: Vector3 = e[1]
			var key := str(Vector2i(int(o.x), int(o.z)))
			if seen.has(key):
				continue
			seen[key] = true
			tested += 1
			var from := o + Vector3(3.0, 1.2, 0)
			var h = ss.intersect_ray(PhysicsRayQueryParameters3D.create(from, o + Vector3(-3.0, 1.2, 0)))
			var what := "YOK"
			if not h.is_empty():
				what = "%s %.1fm" % [h["collider"].get_class(), (h["position"] - o).length()]
				hit_n += 1
			if tested <= 8:
				print("AGAC ağaç %s uzak=%.0f gövde ışını=%s menzil=%.0f-%.0f ebeveyn=%s" % [o, e[0], what, e[3], e[4], e[5]])
			if tested >= 30:
				break
		print("AGAC gövdesine çarpan: %d / %d ağaç" % [hit_n, tested])
		if not tl.is_empty():
			var o2: Vector3 = tl[0][1]
			pl.respawn(o2 + Vector3(2.5, 0.5, 2.5))
			await get_tree().create_timer(2.0).timeout
			var c2 := Camera3D.new()
			get_tree().current_scene.add_child(c2)
			c2.global_position = o2 + Vector3(5.0, 2.0, 5.0)
			c2.look_at(o2 + Vector3(0, 2.5, 0))
			c2.current = true
			await _shot("agac_yakin")
			c2.queue_free()
			pl.cam.current = true
		pl.facing = 0.0
		for k in 3:
			await _shot("agac_antrenman_%d" % k)
			pl.global_position += Vector3(0.6, 0, 0)
	# kanal: köy merkezinden 250+ m uzaktaki su parçaları; en uzağı
	var vc: Vector3 = Game.from_map(Vector2(float(Game.village("konoha")["x"]), float(Game.village("konoha")["y"])))
	var best = null
	for e in Game.water_list:
		var c: Vector2 = e[1]
		var sz: Vector2 = e[2]
		if sz.x > 6.0 or sz.y > 6.0:
			continue   # göl / gölet değil, kanal şeridi
		var d := Vector2(c.x - vc.x, c.y - vc.z).length()
		if d > 900.0 and d < 1700.0 and (best == null or d > best[0]):
			best = [d, e]
	if best != null:
		var e: Array = best[1]
		var c: Vector2 = e[1]
		var wy: float = e[4]
		print("AGAC kanal parçası: merkez=%s su y=%.2f zemin=%.2f uzaklık=%.0f görünür=%s menzil=%s" % [c, wy, Game.terrain_height(c.x, c.y), best[0], e[0].visible, e[0].get("visibility_range_end")])
		pl.respawn(Vector3(c.x + 6.0, Game.terrain_height(c.x + 6.0, c.y) + 1.5, c.y + 6.0))
		await get_tree().create_timer(5.0).timeout
		var cam := Camera3D.new()
		get_tree().current_scene.add_child(cam)
		cam.global_position = Vector3(c.x + 5.0, wy + 3.0, c.y + 5.0)
		cam.look_at(Vector3(c.x, wy, c.y))
		cam.current = true
		await _shot("kanal_orman")
	get_tree().quit()
