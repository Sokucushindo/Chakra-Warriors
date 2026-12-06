extends Node
## Ame ev şablonları: görünen yüzey (görsel ağdan üçgen çarpışma, katman 2) ile gerçek çarpışma (katman 1) yüksekliği
## yukarıdan ızgara ışınla karşılaştırılır. ROOF satırı: tür, delik oranı (görünen > çarpışma + 0.8 m), en kötü noktalar.
## env KIT (ame|kiri), STEP (ızgara m)
func _ready() -> void:
	await get_tree().process_frame
	var kit := OS.get_environment("KIT") if OS.get_environment("KIT") != "" else "ame"
	var H = load("res://scripts/world/%s_b/houses.gd" % kit)
	H.ensure()
	var step := float(OS.get_environment("STEP")) if OS.get_environment("STEP") != "" else 0.5
	var space := get_viewport().get_world_3d().direct_space_state
	for ti in H.templates.size():
		var t: Dictionary = H.templates[ti]
		var base := Vector3(ti * 200.0, 0, 0)
		var cb := StaticBody3D.new()
		cb.collision_layer = 1
		add_child(cb)
		cb.global_position = base
		for s in t["shapes"]:
			var cs := CollisionShape3D.new()
			cs.shape = s[0]
			cs.transform = s[1]
			cb.add_child(cs)
		var vb := StaticBody3D.new()
		vb.collision_layer = 2
		add_child(vb)
		vb.global_position = base
		for k in ["walls", "roof", "detail"]:
			var m = t.get(k)
			if m is Mesh:
				var cs2 := CollisionShape3D.new()
				cs2.shape = (m as Mesh).create_trimesh_shape()
				vb.add_child(cs2)
		await get_tree().physics_frame
		await get_tree().physics_frame
		var w := float(t["w"])
		var d := float(t["d"])
		var tot := 0
		var bad := 0
		var worst := []
		var x := -w * 0.5
		while x <= w * 0.5:
			var z := -d * 0.5
			while z <= d * 0.5:
				var top := base + Vector3(x, 60.0, z)
				var bot := base + Vector3(x, -1.0, z)
				var qv := PhysicsRayQueryParameters3D.create(top, bot, 2)
				var hv := space.intersect_ray(qv)
				if not hv.is_empty() and float(hv["position"].y) > 1.5:
					tot += 1
					var qc := PhysicsRayQueryParameters3D.create(top, bot, 1)
					var hc := space.intersect_ray(qc)
					var yc: float = float(hc["position"].y) if not hc.is_empty() else 0.0
					var gap: float = float(hv["position"].y) - yc
					if gap > 0.8:
						bad += 1
						if worst.size() < 4 or gap > float(worst[-1][0]):
							worst.append([snappedf(gap, 0.1), snappedf(x, 0.1), snappedf(z, 0.1), snappedf(float(hv["position"].y), 0.1)])
							worst.sort_custom(func(a, b): return a[0] > b[0])
							worst = worst.slice(0, 4)
				z += step
			x += step
		var cv := space.intersect_ray(PhysicsRayQueryParameters3D.create(base + Vector3(0, 60, 0), base + Vector3(0, -1, 0), 2))
		var cc := space.intersect_ray(PhysicsRayQueryParameters3D.create(base + Vector3(0, 60, 0), base + Vector3(0, -1, 0), 1))
		print("ROOFC sekil=%d %d %s cati_tepe=%.1f orta_gorunen=%.1f orta_carpisma=%.1f" % [(t["shapes"] as Array).size(), ti, str(H.TYPES[ti][0]), float(t["roof_top"]), float(cv["position"].y) if not cv.is_empty() else -1.0, float(cc["position"].y) if not cc.is_empty() else -1.0])
		print("ROOF %d %s w=%.1f d=%.1f h=%.1f nokta=%d delik=%d (%.0f%%) en_kotu[gap,x,z,y]=%s" % [ti, str(H.TYPES[ti][0]), w, d, float(t["h"]), tot, bad, 100.0 * bad / maxf(1.0, tot), str(worst)])
	get_tree().quit()
