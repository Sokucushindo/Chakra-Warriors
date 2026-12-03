extends Node
## A-Un kapısı içindeki havada mavi kutular: kamera noktası çevresindeki yüksekte duran örgüleri listele (BP satırları)
var main: Node
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.85, 0.3, 0.12), "top": Color(0.9, 0.45, 0.12), "eye": Color(0.2, 0.4, 0.9), "skin": Color(0.96, 0.8, 0.66)}
	await main._start_new_game()
	await get_tree().create_timer(3.0).timeout
	var v = Game.village("konoha")
	var c = Game.from_map(Vector2(v["x"], v["y"]))
	var at = c + Vector3(30.0, 0, 1385.0)   # yerel (30, -1385): n eksi -> dünya +z
	var at2 = c + Vector3(30.0, 0, -1385.0)
	for p in [at]:
		var g = Game.ground_height(p.x, p.z)
		var n := 0
		for mi in get_tree().current_scene.find_children("*", "GeometryInstance3D", true, false):
			if not mi.is_visible_in_tree():
				continue
			var ab: AABB = mi.global_transform * mi.get_aabb()
			if mi is MultiMeshInstance3D:
				continue
			var ce = ab.get_center()
			if Vector2(ce.x - p.x, ce.z - p.z).length() < 30.0:
				n += 1
				var mat = mi.material_override if mi.material_override else null
				print("BP %s yol=%s merkez_yuk=%.1f boyut=%s mat=%s" % [mi.name, str(mi.get_path()).right(90), ce.y - g, str(ab.size.snapped(Vector3.ONE * 0.1)), (str(mat.get("albedo_color")) if mat else ("surf:" + str(mi.mesh.surface_get_material(0).get("albedo_color")) if mi is MeshInstance3D and mi.mesh and mi.mesh.get_surface_count() > 0 and mi.mesh.surface_get_material(0) else "-"))])
		print("BP nokta toplam %d" % n)
	get_tree().quit()
