extends Node
## Eldiven ağırlık ölçümü: kıyafet ağının el bölgesindeki noktaların bağlı olduğu kemikler + el kemiği pozu
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "f", "clan": "none", "element": "katon", "hair_style": "diken", "hair": Color(0.3, 0.2, 0.12), "top": Color(0.9, 0.45, 0.12), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "village": "konoha", "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	var pl = main.player
	for sid in Array(OS.get_environment("SETS").split(",")):
		Gear.grant(Game.profile, sid, "set")
		Gear.apply_look(Game.profile)
		pl.rebuild_model()
		await _w(1.0)
		var m = pl.model
		var sk: Skeleton3D = m.skel
		var hb := sk.find_bone("LeftHand")
		var hd: Vector3 = m._bp("LeftHand")
		var el: Vector3 = m._bp("LeftLowerArm")
		print("GLW set=%s hand=%s elbow=%s" % [sid, hd, el])
		var sknames := {}
		var skn: Skin = m.body_mesh.skin
		for i in skn.get_bind_count():
			sknames[i] = String(skn.get_bind_name(i)) if String(skn.get_bind_name(i)) != "" else sk.get_bone_name(skn.get_bind_bone(i))
		var bm: MeshInstance3D = m.body_mesh
		var ba = bm.mesh.surface_get_arrays(0)
		var BV: PackedVector3Array = ba[Mesh.ARRAY_VERTEX]
		var dd := (hd - el).normalized()
		for hh in [0.0, 0.03, 0.06, 0.09, 0.12]:
			var mn := Vector3(9, 9, 9)
			var mx := -mn
			var cnt := 0
			for q in BV:
				var rel: Vector3 = q - hd
				if absf(rel.dot(dd) - hh) < 0.008 and (rel - dd * rel.dot(dd)).length() < 0.09:
					mn = mn.min(rel)
					mx = mx.max(rel)
					cnt += 1
			print("GLW  body h=%.2f n=%d y=[%.3f %.3f] z=[%.3f %.3f]" % [hh, cnt, mn.y, mx.y, mn.z, mx.z])
		for ch in sk.get_children():
			if ch is MeshInstance3D and ch != m.body_mesh and ch.mesh != null and ch.mesh.get_surface_count() > 0:
				var a = ch.mesh.surface_get_arrays(0)
				var V: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
				print("GLW  child=%s nv=%d aabb=%s mat=%s script=%s" % [ch.name, ch.mesh.get_surface_count(), ch.get_aabb(), ch.material_override, ch.get_meta_list()])
				if a[Mesh.ARRAY_BONES] == null:
					continue
				var B = a[Mesh.ARRAY_BONES]
				var W = a[Mesh.ARRAY_WEIGHTS]
				var per: int = B.size() / max(1, V.size())
				var hist := {}
				var n := 0
				var d := (hd - el).normalized()
				var gmn := Vector3(9, 9, 9)
				var gmx := -gmn
				for i in V.size():
					var rel: Vector3 = V[i] - hd
					var h := rel.dot(d)
					if h > 0.02 and h < 0.06 and (rel - d * h).length() < 0.06:
						n += 1
						gmn = gmn.min(rel)
						gmx = gmx.max(rel)
						for j in per:
							if W[i * per + j] > 0.05:
								var bn = sknames.get(int(B[i * per + j]), "?%d" % B[i * per + j])
								hist[bn] = hist.get(bn, 0.0) + W[i * per + j]
				var c12 := 0
				var cmin := 9.0
				for q in V:
					cmin = minf(cmin, q.distance_to(hd + Vector3(0.04, 0, -0.02)))
					if q.distance_to(hd) < 0.12:
						c12 += 1
				print("GLW  within12cm=%d closest_to_palm=%.3f" % [c12, cmin])
				print("GLW  mesh=%s nv=%d near=%d per=%d hist=%s bb=%s..%s vis=%s" % [ch.name, V.size(), n, per, hist, gmn, gmx, ch.visible])
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
