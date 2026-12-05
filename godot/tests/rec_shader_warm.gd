extends Node
## Gölgelendirici ön derleme listesini kaydeder (scripts/combat/shader_warm.gd): her jutsuyu atar, sahneye eklenen her
## düğümün malzemesinin tarifini toplar, data/shader_warm.json'a ekleyerek yazar (var olanlar korunur).
## SW_FROM / SW_TO: sıralı jutsu listesinde aralık (10 dakikayı aşmasın diye parça parça). SW_RESET=1: dosyayı sıfırdan yaz.
const ShaderWarm = preload("res://scripts/combat/shader_warm.gd")
var main: Node
var items := {}
var pend: Array = []   # [weakref, kare]
var added := 0


func _ctx_mats(n: Node) -> Array:
	var out := []
	if n is GPUParticles3D:
		var gp := n as GPUParticles3D
		if gp.process_material:
			out.append([gp.process_material, "pp", false])
		if gp.material_override:
			out.append([gp.material_override, "p", false])
		for i in gp.draw_passes:
			var dm = gp.get_draw_pass_mesh(i)
			if dm:
				for s in dm.get_surface_count():
					if dm.surface_get_material(s):
						out.append([dm.surface_get_material(s), "p", false])
		return out
	if n is CPUParticles3D or n is MultiMeshInstance3D:
		var mo = (n as GeometryInstance3D).material_override
		if mo:
			out.append([mo, "mm", false])
		var mesh: Mesh = n.mesh if n is CPUParticles3D else (n.multimesh.mesh if n.multimesh else null)
		if mesh:
			for s in mesh.get_surface_count():
				if mesh.surface_get_material(s):
					out.append([mesh.surface_get_material(s), "mm", false])
		return out
	if n is GeometryInstance3D:
		var g := n as GeometryInstance3D
		var vc := false
		if n is MeshInstance3D and (n as MeshInstance3D).mesh:
			var mesh2: Mesh = (n as MeshInstance3D).mesh
			vc = mesh2 is ImmediateMesh or (mesh2 is ArrayMesh and mesh2.get_surface_count() > 0 and (mesh2 as ArrayMesh).surface_get_format(0) & Mesh.ARRAY_FORMAT_COLOR != 0)
			for s in mesh2.get_surface_count():
				var sm = (n as MeshInstance3D).get_surface_override_material(s)
				if sm == null:
					sm = mesh2.surface_get_material(s)
				if sm:
					out.append([sm, "m", vc])
		if g.material_override:
			out.append([g.material_override, "m", vc])
		if g.material_overlay:
			out.append([g.material_overlay, "m", vc])
		return out
	if n is CanvasItem and (n as CanvasItem).material:
		out.append([(n as CanvasItem).material, "c", false])
	return out


func _take(n: Node) -> void:
	if not is_instance_valid(n) or n is SubViewport:
		return
	for e in _ctx_mats(n):
		var m: Material = e[0]
		var depth := 0
		while m != null and depth < 4:
			var d := ShaderWarm.describe(m, e[1])
			if not d.is_empty():
				if e[2]:
					d["vc"] = true
				var key := JSON.stringify(d).sha256_text().substr(0, 20)
				if not items.has(key):
					items[key] = d
					added += 1
			m = m.next_pass
			depth += 1


func _on_added(n: Node) -> void:
	var f := Engine.get_process_frames()
	pend.append([weakref(n), f + 1])
	pend.append([weakref(n), f + 20])   # malzeme bazen birkaç kare sonra takılır


func _process(_dt: float) -> void:
	var f := Engine.get_process_frames()
	var keep := []
	for p in pend:
		if p[1] <= f:
			var n = p[0].get_ref()
			if n != null:
				_take(n)
		else:
			keep.append(p)
	pend = keep


func _save() -> void:
	var keys = items.keys()
	keys.sort()
	var lines := PackedStringArray()
	for k in keys:
		lines.append("\t%s: %s" % [JSON.stringify(k), JSON.stringify(items[k])])
	var f = FileAccess.open(ShaderWarm.DATA, FileAccess.WRITE)
	f.store_string("{\"items\": {\n" + ",\n".join(lines) + "\n}}\n")
	f.close()


func _ready() -> void:
	if OS.get_environment("SW_RESET") != "1" and FileAccess.file_exists(ShaderWarm.DATA):
		var d = JSON.parse_string(FileAccess.get_file_as_string(ShaderWarm.DATA))
		if d is Dictionary:
			items = d.get("items", {})
	print("SW var olan: %d" % items.size())
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.85, 0.3, 0.12), "top": Color(0.9, 0.45, 0.12), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	main._start_new_game()
	await get_tree().create_timer(5.0).timeout
	Hud.close_dialog()
	var pl = main.player
	var v = Game.village("konoha")
	var q = Game.from_map(Vector2(float(v["x"]) + float(v["r"]) + 300.0, float(v["y"])))
	q.y = Game.ground_height(q.x, q.z) + 1.0
	pl.global_position = q
	Game.profile["kd_wait"] = 99999.0
	await get_tree().create_timer(8.0).timeout
	var dummy = preload("res://scripts/actors/dummy.gd").new()
	main.add_child(dummy)
	dummy.global_position = pl.global_position + Vector3(0, 0, -9)
	await get_tree().create_timer(1.0).timeout
	get_tree().node_added.connect(_on_added)
	var ids: Array = []
	for id in Data.jutsu:
		if Data.jutsu[id] is Dictionary:
			ids.append(id)
	ids.sort()
	var a = int(OS.get_environment("SW_FROM")) if OS.get_environment("SW_FROM") != "" else 0
	var b = mini(int(OS.get_environment("SW_TO")) if OS.get_environment("SW_TO") != "" else ids.size(), ids.size())
	print("SW toplam jutsu %d, aralik %d-%d" % [ids.size(), a, b])
	var t0 = Time.get_ticks_msec()
	for i in range(a, b):
		var id = ids[i]
		var before = added
		pl.chakra = 99999.0
		pl.hp = pl.max_hp
		pl.global_position = q
		pl.velocity = Vector3.ZERO
		if not is_instance_valid(dummy):
			dummy = preload("res://scripts/actors/dummy.gd").new()
			main.add_child(dummy)
		dummy.global_position = q + Vector3(0, 0, -9)
		Jutsu.execute(pl, id, dummy)
		await get_tree().create_timer(1.1).timeout
		if added > before:
			print("SW %4d %-30s +%d" % [i, id, added - before])
		if (i - a) % 50 == 49:
			_save()
	await get_tree().create_timer(2.0).timeout
	_process(0.0)
	_save()
	print("SW bitti: toplam tarif %d, bu koşuda yeni %d, %d sn" % [items.size(), added, (Time.get_ticks_msec() - t0) / 1000])
	get_tree().quit()
