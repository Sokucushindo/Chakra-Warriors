extends Node
## Kusa merkezi: yol uzaklık haritası (yerel x, n; 10 m adım) + kuşbakışı görüntü (meclis için yer seçimi)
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
	var v: Dictionary = Game.village("kusa")
	var c: Vector3 = Game.from_map(Vector2(float(v["x"]), float(v["y"])))
	main.player.global_position = c + Vector3(0, 30, 40)
	await _w(4.0)
	var sp = get_viewport().world_3d.direct_space_state
	for nn in range(80, -90, -10):
		var row := "%4d " % nn
		for xx in range(-80, 90, 10):
			var q: Vector3 = Game.from_map(Vector2(float(v["x"]) + xx, float(v["y"]) + nn))
			var g: float = Game.ground_height(q.x, q.z)
			var hit: Dictionary = sp.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(q.x, g + 80.0, q.z), Vector3(q.x, g - 1.0, q.z)))
			var tall: bool = not hit.is_empty() and float(hit["position"].y) > g + 2.0
			var rd: float = Game.road_dist(q.x, q.z)
			row += "#" if tall else ("=" if rd < 6.0 else ".")
		print("KC ", row)
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.current = true
	cam.fov = 60
	cam.global_position = c + Vector3(0, 150, 60)
	cam.look_at(c)
	await _w(0.6)
	await main.shot("kc_merkez")
	get_tree().quit()
