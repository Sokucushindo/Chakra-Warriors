extends Node
## Konoha sokağında menzildeki modeller ne? Ortak model (mesh) ve üst düğüm adına göre: adet, örnek sayısı, yüzey, üçgen, boyut.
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
	var t_in := Time.get_ticks_msec()
	while Interiors.inst and (Interiors.inst.busy or Interiors.inst.inside == "") and Time.get_ticks_msec() - t_in < 8000:
		await get_tree().process_frame
	if Interiors.inst and Interiors.inst.inside != "":
		await Interiors.inst.exit()
	Hud.close_dialog()
	var v = Game.village("konoha")
	var c = Vector2(v["x"], v["y"])
	var p = Game.from_map(c + Vector2(420, -380))
	p.y = Game.ground_height(p.x, p.z) + 0.1
	pl.respawn(p)
	await _wait(4.0)
	var cam := get_viewport().get_camera_3d()
	var cp := cam.global_position
	print("MM kamera ", cp.round())
	var k: Node = Game.world.get_node("Sites/Konoha")
	var by_parent := {}
	var by_mesh := {}
	var by_range := {}
	for g in k.find_children("*", "GeometryInstance3D", true, false):
		if not g.is_visible_in_tree():
			continue
		var bb: AABB = g.global_transform * g.get_aabb()
		var d := cp.distance_to(cp.clamp(bb.position, bb.end))
		if d > g.visibility_range_end + g.visibility_range_end_margin or d < g.visibility_range_begin:
			continue
		var mesh: Mesh = null
		var inst := 1
		if g is MultiMeshInstance3D and g.multimesh:
			mesh = g.multimesh.mesh
			inst = g.multimesh.instance_count if g.multimesh.visible_instance_count < 0 else g.multimesh.visible_instance_count
		elif g is MeshInstance3D:
			mesh = g.mesh
		if mesh == null:
			continue
		var surf := mesh.get_surface_count()
		var tri := 0
		for s in surf:
			var il: int = mesh.surface_get_array_index_len(s) if mesh is ArrayMesh else 0
			tri += (il if il > 0 else (mesh.surface_get_array_len(s) if mesh is ArrayMesh else 0)) / 3
		var sh := surf if g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF else 0
		var pn := String(g.get_parent().name)
		if pn.begins_with("@"):
			pn = pn.get_slice("@", 1)
		pn += " > " + (String(g.name).get_slice("@", 1) if String(g.name).begins_with("@") else String(g.name).left(12))
		_add(by_parent, pn, [1, inst, surf, sh, tri * inst])
		var mk := "%s ins=%d sz=%s tri=%d mat=%s" % [str(mesh.get_rid().get_id()), inst, str(mesh.get_aabb().size.snapped(Vector3.ONE * 0.1)), tri, _mat_name(g, mesh)]
		_add(by_mesh, str(mesh.get_rid().get_id()), [1, inst, surf, sh, tri * inst, mk])
		_add(by_range, "%d" % int(g.visibility_range_end), [1, inst, surf, sh, tri * inst])
	_dump("UST DUGUM", by_parent, 25)
	_dump("ORTAK MODEL", by_mesh, 25)
	_dump("MENZIL", by_range, 30)
	get_tree().quit()


func _mat_name(g: GeometryInstance3D, m: Mesh) -> String:
	var mat: Material = g.material_override
	if mat == null and m.get_surface_count() > 0:
		mat = m.surface_get_material(0)
	if mat == null:
		return "-"
	if mat is ShaderMaterial and mat.shader:
		return "shader:" + mat.shader.resource_path.get_file()
	if mat is StandardMaterial3D:
		return "std(" + (mat.albedo_texture.resource_path.get_file() if mat.albedo_texture else mat.albedo_color.to_html(false)) + ")"
	return mat.get_class()


func _add(d: Dictionary, key: String, v: Array) -> void:
	var a: Array = d.get(key, [0, 0, 0, 0, 0, ""])
	for i in 5:
		a[i] += v[i]
	if v.size() > 5:
		a[5] = v[5]
	d[key] = a


func _dump(title: String, d: Dictionary, n: int) -> void:
	var arr := []
	for key in d:
		arr.append([d[key][2], key, d[key]])
	arr.sort()
	arr.reverse()
	print("MM == ", title, " (yuzey sirasi)")
	for e in arr.slice(0, n):
		var a: Array = e[2]
		print("MM   %-40s dugum %5d  ornek %7d  yuzey %5d  golge %5d  ucgen %6dk  %s" % [String(e[1]).left(40), a[0], a[1], a[2], a[3], int(a[4] / 1000.0), a[5]])
