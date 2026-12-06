extends Node
## Ame (gerçek dünya): her evin çatı noktasına (Builder.roof_points) yukarıdan ışın; çarpışma çatıda mı (RW satırları)
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "", "village": "ame", "element": "suiton", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await get_tree().create_timer(0.5).timeout
	await get_tree().create_timer(3.0).timeout
	Hud.close_dialog()
	if Interiors.inst.inside != "":
		Interiors.inst.exit()
	await get_tree().create_timer(8.0).timeout
	var keys = Builder.roof_points.keys()
	print("RW anahtarlar=%s" % str(keys))
	var space = get_viewport().get_world_3d().direct_space_state
	var pp: Vector3 = main.player.global_position
	for k in keys:
		if not String(k).to_lower().begins_with("ame"):
			continue
		var pts: Array = Builder.roof_points[k]
		var tot := 0
		var bad := 0
		var ex := []
		for p in pts:
			var q: Vector3 = p
			if Vector2(q.x - pp.x, q.z - pp.z).length() > 700.0:
				continue
			tot += 1
			var hit = space.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3.UP * 30.0, q + Vector3.DOWN * 40.0, 1))
			var hy: float = float(hit["position"].y) if not hit.is_empty() else -999.0
			if hy < q.y - 1.5:
				bad += 1
				if ex.size() < 6:
					ex.append([snappedf(q.x, 0.1), snappedf(q.z, 0.1), snappedf(q.y, 0.1), snappedf(hy, 0.1)])
		print("RW %s ev=%d cati_bos=%d ornek[x,z,cati,carpisma]=%s" % [k, tot, bad, str(ex)])
	get_tree().quit()
