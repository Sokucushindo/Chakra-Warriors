extends Node
## Tek bina önizlemesi (Konoha binalarını elle modelleme işi): BLD=<ad> -> res://scripts/world/konoha_b/<ad>.gd içindeki
## static func build(b: Builder, x: float, n: float, dn: float) gökte düz bir plakanın üstünde kurulur (b.yoff = 0, kapı güneye: dn = -1),
## 8 uzak açı + 4 göz hizası yakın + 1 tepe çekilir (--shots=<dizin>, dosya adı p_<ad>_<açı>.png). "BP" satırları: üçgen / çarpışma sayısı.
## İsteğe bağlı CAMS="x,y,n,hx,hy,hn;..." : binaya göre yerel serbest kameralar (p_<ad>_c0...)
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	var bld := OS.get_environment("BLD")
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.85, 0.3, 0.12), "top": Color(0.9, 0.45, 0.12), "eye": Color(0.2, 0.4, 0.9), "skin": Color(0.96, 0.8, 0.66), "age": "adult"}
	await main._start_new_game()
	await get_tree().create_timer(2.0).timeout
	Hud.close_dialog()
	Hud.show_game_hud(false)
	main.world.env.time_of_day = 0.9 if OS.get_environment("NIGHT") != "" else 0.42
	WorldDay.auto = false
	var base: Vector3 = main.player.global_position + Vector3(0, 900, 0)
	var plate := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(160, 0.4, 160)
	plate.mesh = bm
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color(0.42, 0.55, 0.3)
	plate.material_override = pm
	get_tree().current_scene.add_child(plate)
	plate.global_position = base + Vector3(0, -0.2, 0)
	var scr = load(("res://scripts/world/%s.gd" % bld) if "/" in bld else ("res://scripts/world/konoha_b/%s.gd" % bld))
	bld = bld.replace("/", "_")
	if scr == null:
		print("BP betik yok: ", bld)
		get_tree().quit()
		return
	var holder := Node3D.new()
	get_tree().current_scene.add_child(holder)
	var b := Builder.new(holder, base.x, -base.z, base.y, "Onizleme")
	b.yoff = 0.0
	var t0 := Time.get_ticks_msec()
	scr.build(b, 0.0, 0.0, -1.0)
	b.finish()
	await get_tree().create_timer(1.5).timeout
	var tris := 0
	var meshes := 0
	for mi in holder.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh:
			meshes += 1
			for si in mi.mesh.get_surface_count():
				var arr = mi.mesh.surface_get_arrays(si)
				tris += (arr[Mesh.ARRAY_INDEX].size() if arr[Mesh.ARRAY_INDEX] != null else arr[Mesh.ARRAY_VERTEX].size()) / 3
	for mm in holder.find_children("*", "MultiMeshInstance3D", true, false):
		meshes += 1
	var shapes := holder.find_children("*", "CollisionShape3D", true, false).size()
	var bb := AABB()
	var first := true
	for mi in holder.find_children("*", "MeshInstance3D", true, false):
		var a: AABB = mi.global_transform * mi.get_aabb()
		bb = a if first else bb.merge(a)
		first = false
	var sz: Vector3 = bb.size
	print("BP %s kurulum %d ms | ucgen %d | mesh %d | carpisma sekli %d | boyut (en %.1f, yukseklik %.1f, derinlik %.1f)" % [bld, Time.get_ticks_msec() - t0, tris, meshes, shapes, sz.x, sz.y, sz.z])
	var cam := Camera3D.new()
	cam.fov = 50.0
	get_tree().current_scene.add_child(cam)
	main.player.respawn(base + Vector3(70, 2, 70))
	main.player.visible = false
	cam.current = true
	var c: Vector3 = base + Vector3(0, sz.y * 0.45, 0)
	var far := maxf(maxf(sz.x, sz.z) * 1.25, sz.y * 1.6) + 8.0
	for k in 8:   # 0 = ön (güney), saat yönünde
		var a := TAU * k / 8.0
		cam.global_position = c + Vector3(sin(a) * far, far * 0.28, cos(a) * far)
		cam.look_at(c)
		await get_tree().create_timer(0.3).timeout
		await main.shot("p_%s_u%d" % [bld, k])
	for k in 4:   # göz hizası yakın (sokaktan bakış)
		var a := TAU * k / 4.0 + 0.35
		var d := (maxf(sz.x, sz.z) * 0.5 + 9.0)
		cam.global_position = base + Vector3(sin(a) * d, 1.7, cos(a) * d)
		cam.look_at(base + Vector3(0, minf(sz.y * 0.4, 5.0), 0))
		await get_tree().create_timer(0.3).timeout
		await main.shot("p_%s_y%d" % [bld, k])
	cam.global_position = c + Vector3(0.01, far * 1.3, 0.0)
	cam.look_at(c)
	await get_tree().create_timer(0.3).timeout
	await main.shot("p_%s_tepe" % bld)
	var ci := 0
	for cs in OS.get_environment("CAMS").split(";", false):
		var v := cs.split_floats(",")
		if v.size() >= 6:
			cam.global_position = base + Vector3(v[0], v[1], -v[2])
			cam.look_at(base + Vector3(v[3], v[4], -v[5]))
			await get_tree().create_timer(0.3).timeout
			await main.shot("p_%s_c%d" % [bld, ci])
			ci += 1
	print("BP bitti")
	get_tree().quit()
