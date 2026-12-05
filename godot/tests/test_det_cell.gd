extends Node
## Ev detay hücresi: her ev örneğinin 20 m önündeki kameradan detay düğümü menzil dışı mı (görüş 0.7 / 1.0 / 1.3), düğüm sayısı


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _ready() -> void:
	await get_tree().process_frame
	while Builder.dressing > 0 or Builder.resting > 0:
		await _w(1.0)
	await _w(3.0)
	var k: Node = Game.world.get_node("Sites/Konoha")
	var dets := []
	for n in k.find_children("*", "MultiMeshInstance3D", true, false):
		if n.material_override is ShaderMaterial and n.visibility_parent.is_empty() and not (n.material_override.get_shader_parameter("roof_by_uv") == true):
			dets.append(n)
	print("DC hucre=", HouseKit.DET_CELL, " detay dugumu=", dets.size())
	for vw in [0.7, 1.0, 1.3]:
		var cnt := 0
		var total := 0
		for n in dets:
			var mm: MultiMesh = n.multimesh
			var ct: Vector3 = (n.global_transform * n.get_aabb()).get_center()
			var lim: float = HouseKit.DET_VIEW * vw
			for i in mm.instance_count:
				var p: Vector3 = n.global_transform * mm.get_instance_transform(i).origin
				var aw := Vector3(p.x - ct.x, 0, p.z - ct.z).normalized()
				total += 1
				if (p + aw * 20.0 + Vector3(0, 6, 0)).distance_to(ct) > lim:
					cnt += 1
		print("DC gorus %.1f: 20 m bakista menzil disi %d / %d" % [vw, cnt, total])
	print("DC done")
	get_tree().quit()
