extends Node
## Eldiven sızıntısı: kol kaldırılmış pozda elin deri noktaları eldivenin dışına çıkıyor mu (yazılımla deri giydirme)
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout

func _posed(a: Array, skn: Skin, allp: Array, sk: Skeleton3D, filt: Callable) -> Array:
	var V: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var N: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var B = a[Mesh.ARRAY_BONES]
	var W = a[Mesh.ARRAY_WEIGHTS]
	var per: int = B.size() / maxi(1, V.size())
	var mats := []
	for i in skn.get_bind_count():
		var bi: int = skn.get_bind_bone(i)
		if bi < 0:
			bi = sk.find_bone(skn.get_bind_name(i))
		mats.append((allp[bi] as Transform3D) * skn.get_bind_pose(i))
	var out := []   # [i, pos, nrm]
	for i in V.size():
		if not filt.call(V[i]):
			continue
		var p := Vector3.ZERO
		var n := Vector3.ZERO
		for j in per:
			var w: float = W[i * per + j]
			if w <= 0.0:
				continue
			var tm: Transform3D = mats[int(B[i * per + j])]
			p += (tm * V[i]) * w
			n += (tm.basis * N[i]) * w
		out.append([i, p, n.normalized()])
	return out

func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": OS.get_environment("GEN") if OS.get_environment("GEN") != "" else "m", "clan": "none", "element": "katon", "hair_style": "diken", "hair": Color(0.3, 0.2, 0.12), "top": Color(0.9, 0.45, 0.12), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "village": "konoha", "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	var pl = main.player
	var HN := OS.get_environment("HAND") if OS.get_environment("HAND") != "" else "Left"
	for sid in Array(OS.get_environment("SETS").split(",")):
		Gear.grant(Game.profile, sid, "set")
		Gear.apply_look(Game.profile)
		pl.rebuild_model()
		await _w(1.0)
		var m = pl.model
		var sk: Skeleton3D = m.skel
		var md := SkeletonModifier3D.new()
		md.set_script(load("res://tests/arm_lift_mod.gd"))
		md.ang = float(OS.get_environment("LIFT")) if OS.get_environment("LIFT") != "" else 55.0
		sk.add_child(md)
		for f in 6:
			await get_tree().process_frame
		var allp: Array = md.allp
		var stack: Array = [m]
		while not stack.is_empty():
			var nd: Node = stack.pop_back()
			stack.append_array(nd.get_children())
			if nd is MeshInstance3D and nd.mesh != null:
				var cnt := 0
				var hdl: Vector3 = m._bp(HN + "Hand")
				for s2 in nd.mesh.get_surface_count():
					var vv: PackedVector3Array = nd.mesh.surface_get_arrays(s2)[Mesh.ARRAY_VERTEX]
					for q in vv:
						if q.distance_to(hdl) < 0.1:
							cnt += 1
				var mo = nd.material_override
				print("MESHES %s vis=%s nearhand=%d skin=%s mat=%s path=%s" % [nd.name, nd.is_visible_in_tree(), cnt, nd.skin != null, mo, m.get_path_to(nd)])
		var hd: Vector3 = m._bp(HN + "Hand")
		var el: Vector3 = m._bp(HN + "LowerArm")
		var d: Vector3 = (hd - el).normalized()
		var w := (Vector3.BACK - d * d.dot(Vector3.BACK)).normalized()
		var t := d.cross(w).normalized()
		var near := func(v: Vector3) -> bool: return v.distance_to(hd) < 0.2 and (v - hd).dot(d) > -0.03
		var bodyp := []
		var outfit_mi = null
		for ch in sk.get_children():
			if ch is MeshInstance3D and String(ch.name).begins_with("@MeshInstance3D"):
				outfit_mi = ch
		for ch in sk.get_children():
			if not (ch is MeshInstance3D) or ch == outfit_mi or ch.mesh == null or ch.skin == null or not ch.visible:
				continue
			var skn: Skin = ch.skin
			var bnames := {}
			for i in skn.get_bind_count():
				bnames[i] = String(skn.get_bind_name(i)) if String(skn.get_bind_name(i)) != "" else sk.get_bone_name(skn.get_bind_bone(i))
			for s in ch.mesh.get_surface_count():
				var a = ch.mesh.surface_get_arrays(s)
				if a[Mesh.ARRAY_BONES] == null:
					continue
				for e in _posed(a, skn, allp, sk, near):
					var B = a[Mesh.ARRAY_BONES]
					var W = a[Mesh.ARRAY_WEIGHTS]
					var per: int = B.size() / maxi(1, (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
					var best := ""
					var bw := 0.0
					for j in per:
						if float(W[e[0] * per + j]) > bw:
							bw = W[e[0] * per + j]
							best = bnames.get(int(B[e[0] * per + j]), "?")
					var rv: Vector3 = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)[e[0]]
					bodyp.append([e[1], String(ch.name) + ":" + best, rv])
		var glove := []
		for ch in [outfit_mi]:
			if ch != null:
				for s in ch.mesh.get_surface_count():
					var a = ch.mesh.surface_get_arrays(s)
					if a[Mesh.ARRAY_BONES] == null:
						continue
					glove.append_array(_posed(a, ch.skin, allp, sk, func(v: Vector3) -> bool: return v.distance_to(hd) < 0.25))
		var leaks := {}
		var nl := 0
		for b in bodyp:
			var bp: Vector3 = b[0]
			var bd := 9.0
			var bg = null
			for g in glove:
				var dd: float = (g[1] as Vector3).distance_squared_to(bp)
				if dd < bd:
					bd = dd
					bg = g
			if bg == null or sqrt(bd) > 0.03:
				continue
			var outv: float = (bp - (bg[1] as Vector3)).dot(bg[2])
			if outv > 0.0005:
				nl += 1
				var rel: Vector3 = (b[2] as Vector3) - hd
				var key := "%s" % b[1]
				if not leaks.has(key):
					leaks[key] = []
				if (leaks[key] as Array).size() < 4:
					leaks[key].append("h=%.3f x=%.3f y=%.3f out=%.4f" % [rel.dot(d), rel.dot(w), rel.dot(t), outv])
		print("LEAK set=%s hand=%s body=%d glove=%d leaks=%d" % [sid, HN, bodyp.size(), glove.size(), nl])
		for k in leaks:
			print("LEAK   ", k, " ", leaks[k])
		md.queue_free()
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
