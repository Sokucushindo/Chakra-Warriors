extends Node
## Konoha düğümünün doğrudan çocukları türe göre gruplanır; her grup gizlenip tam tur dönüşte draw call / üçgen düşüşü ölçülür.
var main: Node
var pl: Player


func _wait(s: float) -> void:
	var t0 := Time.get_ticks_usec()
	while Time.get_ticks_usec() - t0 < int(s * 1000000.0):
		await get_tree().process_frame


func _spin(_secs: float) -> Vector2:
	# 8 sabit yön: her yönde 4 kare bekle, 4 kare say (dönen kameranın evre gürültüsü yok)
	var calls := 0.0
	var prims := 0.0
	var n := 0
	for i in 8:
		pl.yaw = float(i) * 45.0
		for f in 4:
			await get_tree().process_frame
		for f in 4:
			await get_tree().process_frame
			calls += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
			prims += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
			n += 1
	return Vector2(calls / n, prims / n)


func _cat(g: Node) -> String:
	if not g is GeometryInstance3D:
		if String(g.name).begins_with("Occ_"):
			return "dal:Occ"
		return "dal:" + (String(g.name).get_slice("@", 1) if String(g.name).begins_with("@") else String(g.name)).left(14)
	var gi := g as GeometryInstance3D
	var nm := String(g.name)
	if nm.begins_with("K") and nm.count("_") == 2:
		return "hucre_K" + nm.substr(1, 1)
	if gi is MultiMeshInstance3D:
		var mm: MultiMesh = gi.multimesh
		if mm == null:
			return "mm_bos"
		if not gi.visibility_parent.is_empty():
			return "ev_yakin(kabuk ebeveyn)" if gi.visibility_range_begin == 0.0 else "paket_orta(blok ebeveyn)"
		if gi.material_override != null and gi.visibility_range_end < 200.0:
			return "ev_detay"
		if gi.visibility_range_begin > 0.0:
			return "paket_uzak/blok"
		if gi.material_override != null:
			return "ev_mm_diger"
		return "paket_tek_kademe" if gi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF else "paket_tek_golgesiz"
	if gi.visibility_range_begin > 100.0 and gi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and gi is MeshInstance3D:
		return "ev_kabuk/uzak_mesh"
	return "mesh_diger"


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "hair_style": "diken",
		"hair": Color(0.3, 0.2, 0.12), "top": Color(0.15, 0.2, 0.33), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.25, 0.45, 0.8)}
	main._start_new_game()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	pl = main.player
	await _wait(3.0)
	var t_in := Time.get_ticks_msec()
	while Interiors.inst and (Interiors.inst.busy or Interiors.inst.inside == "") and Time.get_ticks_msec() - t_in < 8000:
		await get_tree().process_frame
	if Interiors.inst and Interiors.inst.inside != "":
		await Interiors.inst.exit()
		await _wait(1.0)
	Hud.close_dialog()
	Game.world.env.weather_t = 999
	Game.profile["kd_wait"] = 99999.0
	var v = Game.village("konoha")
	var c = Vector2(v["x"], v["y"])
	var k: Node = Game.world.get_node("Sites/Konoha")
	var cats := {}

	for ch in k.get_children():
		if not (ch is Node3D) or not ch.visible:
			continue
		var cn := _cat(ch)
		if not cats.has(cn):
			cats[cn] = []
		cats[cn].append(ch)
	for cn in cats:
		print("KC grup %-28s dugum %d" % [cn, cats[cn].size()])
	var only = OS.get_environment("KC_ONLY")
	for s in [["pazar", c + Vector2(0, -60)], ["sokak", c + Vector2(420, -380)], ["disari", c + Vector2(0, -1650)]]:
		if only != "" and not String(s[0]) in only.split(","):
			continue
		Game.world.env.time_of_day = 0.45
		var p = Game.from_map(s[1])
		p.y = Game.ground_height(p.x, p.z) + 0.1
		pl.respawn(p)
		await _wait(4.0)
		var base := await _spin(3.0)
		print("KC %s TEMEL draw call %d ucgen %dk" % [s[0], int(base.x), int(base.y / 1000.0)])
		for cn in cats:
			for n in cats[cn]:
				if is_instance_valid(n):
					n.visible = false
			await _wait(0.2)
			var r := await _spin(2.0)
			for n in cats[cn]:
				if is_instance_valid(n):
					n.visible = true
			var d := base - r
			if d.x > 3 or d.y > 20000:
				print("KC %s GIZLE %-28s -%5d draw call  -%6dk ucgen" % [s[0], cn, int(d.x), int(d.y / 1000.0)])

		for ch in k.get_children():
			if ch is Node3D:
				ch.visible = false
		await _wait(0.2)
		var r2 := await _spin(2.0)
		for ch in k.get_children():
			if ch is Node3D:
				ch.visible = true
		print("KC %s KONOHA TUMU -%d draw call  -%dk ucgen" % [s[0], int(base.x - r2.x), int((base.y - r2.y) / 1000.0)])
	print("KC bitti")
	get_tree().quit()
