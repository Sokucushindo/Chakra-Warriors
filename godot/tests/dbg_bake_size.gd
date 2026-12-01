extends Node
var main: Node
func _stat(path: String) -> void:
	var ps = ResourceLoader.load(path)
	if ps == null:
		print("BS yüklenemedi ", path)
		return
	var root: Node = ps.instantiate()
	var by := {}
	for c in root.get_children():
		var nm := String(c.name).split("@")[0].rstrip("0123456789_")
		var v := 0
		var mm := 0
		for n in [c] + c.find_children("*", "", true, false):
			if n is MeshInstance3D and n.mesh:
				for si in n.mesh.get_surface_count():
					v += (n.mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
			elif n is MultiMeshInstance3D and n.multimesh:
				mm += n.multimesh.instance_count
				if n.multimesh.mesh:
					for si in n.multimesh.mesh.get_surface_count():
						v += (n.multimesh.mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		if not by.has(nm):
			by[nm] = [0, 0, 0]
		by[nm][0] += 1
		by[nm][1] += v
		by[nm][2] += mm
	var ks := by.keys()
	ks.sort_custom(func(a, b): return by[a][1] > by[b][1])
	print("BS ", path.get_file(), " çocuk=", root.get_child_count())
	var cs := 0
	var faces := 0
	var boxes := 0
	var lods := 0
	var shadow := 0
	for n in root.find_children("*", "", true, false):
		if n is CollisionShape3D and n.shape:
			cs += 1
			if n.shape is ConcavePolygonShape3D:
				faces += (n.shape.get_faces() as PackedVector3Array).size() / 3
			elif n.shape is BoxShape3D:
				boxes += 1
		elif n is MeshInstance3D and n.mesh is ArrayMesh:
			for si in n.mesh.get_surface_count():
				if n.mesh.has_method("surface_get_lods") or true:
					pass
			if n.mesh.shadow_mesh:
				shadow += 1
	var uniq := {}
	var refs := 0
	var uv := 0
	for n in root.find_children("*", "", true, false):
		var m = null
		if n is MeshInstance3D:
			m = n.mesh
		elif n is MultiMeshInstance3D and n.multimesh:
			m = n.multimesh.mesh
		if m:
			refs += 1
			if not uniq.has(m.get_instance_id()):
				uniq[m.get_instance_id()] = true
				for si in m.get_surface_count():
					uv += (m.surface_get_arrays(si)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	print("BS   kafes başvurusu=%d farklı kafes=%d farklı köşe=%d" % [refs, uniq.size(), uv])
	print("BS   çarpışma=%d üçgen-yüz=%d kutu=%d gölge_mesh=%d" % [cs, faces, boxes, shadow])
	for k in ks.slice(0, 12):
		print("BS   %s x%d köşe=%d çoklu=%d" % [k, by[k][0], by[k][1], by[k][2]])
	root.free()
func _ready() -> void:
	await get_tree().process_frame
	_stat("D:/Naruto 3D Game/_tmp/bake_dev/suna_331ca41c5392.scn")
	_stat("res://data/bake/suna_0914f1b206fc.scn")
	get_tree().quit()
