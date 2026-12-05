extends Node
## Ormanda (Konoha'dan 2,6 km) kamera far, Konoha / bitki görünürlük mesafeleri ve gerçekten çizilen (menzil içi) model sayısı.
var main: Node


func _wait(s: float) -> void:
	var t0 := Time.get_ticks_usec()
	while Time.get_ticks_usec() - t0 < int(s * 1000000.0):
		await get_tree().process_frame


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "hair_style": "diken",
		"hair": Color(0.3, 0.2, 0.12), "top": Color(0.15, 0.2, 0.33), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.25, 0.45, 0.8)}
	main._start_new_game()
	var pl: Player = main.player
	await _wait(3.0)
	var v = Game.village("konoha")
	var c = Vector2(v["x"], v["y"])
	for sc in [["pazar", c + Vector2(0, -60)], ["orman", c + Vector2(0, -2600)]]:
		var p = Game.from_map(sc[1])
		p.y = Game.ground_height(p.x, p.z) + 0.1
		pl.respawn(p)
		for i in 8:
			await _wait(0.5)
			print("VP   t=", (i + 1) * 0.5, " pl=", pl.global_position.round(), " cam=", get_viewport().get_camera_3d().global_position.round(), " mode=", main.mode)
		var cam := get_viewport().get_camera_3d()
		print("VP ", sc[0], " campos=", cam.global_position.round(), " plpos=", pl.global_position.round())
		print("VP ", sc[0], " cam=", cam.name, " far=", cam.far, " pl.cam.far=", pl.cam.far, " ayni=", cam == pl.cam)
		for path in ["Sites/Konoha", "Vegetation", "WorldStream", "Sites/SonunVadisi"]:
			var root: Node = Game.world.get_node_or_null(path)
			if root == null:
				continue
			var tot := 0; var vis := 0; var norange := 0; var inrange := 0; var inrange_surf := 0
			var ends := {}
			for g in root.find_children("*", "GeometryInstance3D", true, false):
				tot += 1
				if not g.is_visible_in_tree():
					continue
				vis += 1
				var bb: AABB = g.global_transform * g.get_aabb()
				var d := cam.global_position.distance_to(cam.global_position.clamp(bb.position, bb.end))
				var e: float = g.visibility_range_end
				var b := int(snappedf(e, 50.0))
				ends[b] = ends.get(b, 0) + 1
				if e <= 0.0:
					norange += 1
				if d <= cam.far and (e <= 0.0 or d <= e + g.visibility_range_end_margin) and d >= g.visibility_range_begin:
					inrange += 1
					if inrange <= 6:
						print("VP    ornek ", root.get_path_to(g), " d=", int(d), " end=", e, " aabb=", bb.size.round(), " merkez=", bb.get_center().round())
			var ek := ends.keys()
			ek.sort()
			var es := ""
			for k in ek:
				es += "%d:%d " % [k, ends[k]]
			print("VP ", sc[0], " ", path, " toplam=", tot, " gorunur=", vis, " menzilsiz=", norange, " menzilde=", inrange, " | menzil dagilimi(m:adet) ", es)
	get_tree().quit()
