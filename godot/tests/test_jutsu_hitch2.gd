extends Node
## İlk kullanım takılması (geniş örnek): her doğa / kategoriden birkaç jutsu tek tek atılır; her atıştan sonraki 1,5 sn'de
## en uzun kare (ms) + o arada oluşan gölgelendirici boru hattı derlemeleri (yüzey / çizim / 2B) yazılır.
## Sonra en kötü 15'i ikinci kez atılır (ilk-ikinci farkı = ilk kullanım hazırlığı). JH_PER: grup başı jutsu (varsayılan 3)
const ShaderWarm = preload("res://scripts/combat/shader_warm.gd")
var main: Node


func _pc() -> Array:
	return [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_CANVAS)]


func _worst(sec: float) -> float:
	var w = 0
	var t0 = Time.get_ticks_usec()
	var last = t0
	while Time.get_ticks_usec() - t0 < sec * 1000000.0:
		await get_tree().process_frame
		var t = Time.get_ticks_usec()
		w = maxi(w, t - last)
		last = t
	return w / 1000.0


func _cast(pl, id: String, dummy, q: Vector3) -> Array:
	pl.chakra = 99999.0
	pl.global_position = q
	pl.velocity = Vector3.ZERO
	var a = _pc()
	var t0 = Time.get_ticks_usec()
	Jutsu.execute(pl, id, dummy)
	var exec_ms = (Time.get_ticks_usec() - t0) / 1000.0
	var w = await _worst(1.5)
	var b = _pc()
	return [maxf(w, exec_ms), exec_ms, b[0] - a[0], b[1] - a[1], b[2] - a[2]]


func _ready() -> void:
	await get_tree().process_frame
	if OS.get_environment("SW_PRE") == "1":   # menüdeki ön derlemeyi taklit et: oyun başlamadan bitsin
		var tw0 = Time.get_ticks_msec()
		var wf = 0.0
		var last = Time.get_ticks_usec()
		ShaderWarm.start(main)
		while ShaderWarm.busy():
			await get_tree().process_frame
			var t = Time.get_ticks_usec()
			wf = maxf(wf, (t - last) / 1000.0)
			last = t
		print("JH on derleme: %d ms, menude en uzun kare %.1f ms" % [Time.get_ticks_msec() - tw0, wf])
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.85, 0.3, 0.12), "top": Color(0.9, 0.45, 0.12), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	main._start_new_game()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await get_tree().create_timer(5.0).timeout
	Hud.close_dialog()
	var pl = main.player
	var v = Game.village("konoha")
	var q = Game.from_map(Vector2(float(v["x"]) + float(v["r"]) + 300.0, float(v["y"])))
	q.y = Game.ground_height(q.x, q.z) + 1.0
	pl.global_position = q
	Game.profile["kd_wait"] = 99999.0
	# arka plan betik derlemesi (oyuncu birkaç dakika oynadıktan sonraki durum) bitsin
	var tw = Time.get_ticks_msec()
	while LazyFx._bg_i >= 0 and Time.get_ticks_msec() - tw < 150000:
		await get_tree().create_timer(1.0).timeout
	print("JH arka plan derleme bitti mi: %s (%d sn)" % [LazyFx._bg_i < 0, (Time.get_ticks_msec() - tw) / 1000])
	var dummy = preload("res://scripts/actors/dummy.gd").new()
	main.add_child(dummy)
	dummy.global_position = pl.global_position + Vector3(0, 0, -9)
	await get_tree().create_timer(1.5).timeout
	print("JH bos en uzun kare: %.1f ms" % await _worst(3.0))
	var only = OS.get_environment("JH_IDS").split(",", false)
	var per = int(OS.get_environment("JH_PER")) if OS.get_environment("JH_PER") != "" else 3
	var groups := {}
	var ids: Array = []
	var keys = Data.jutsu.keys()
	keys.sort()
	for id in keys:
		var j = Data.jutsu[id]
		if not (j is Dictionary):
			continue
		var g = str(j.get("element", ""))
		if g == "":
			g = str(j.get("clan", "")) if str(j.get("clan", "")) != "" else str(j.get("category", "?"))
		var c = int(groups.get(g, 0))
		if not only.is_empty():
			if id in only:
				ids.append(id)
		elif c < per:
			groups[g] = c + 1
			ids.append(id)
	print("JH %d jutsu, %d grup" % [ids.size(), groups.size()])
	var rows := []
	for id in ids:
		var r = await _cast(pl, id, dummy, q)
		r.push_front(id)
		rows.append(r)
		print("JH1 %-30s en uzun %6.1f ms | execute %6.1f ms | boru hatti yuzey %d cizim %d 2B %d" % r)
		await get_tree().create_timer(0.6).timeout
		for n in main.get_children():   # geride kalan klon / çağrı birikmesin
			if n != pl and n != dummy and n is CharacterBody3D and n.get("is_clone"):
				n.queue_free()
	rows.sort_custom(func(a, b): return a[1] > b[1])
	print("JH --- en kotu 15, ikinci atis ---")
	for i in mini(15, rows.size()):
		var r2 = await _cast(pl, rows[i][0], dummy, q)
		print("JH2 %-30s ilk %6.1f ms -> ikinci %6.1f ms | ikinci boru hatti yuzey %d cizim %d" % [rows[i][0], rows[i][1], r2[0], r2[2], r2[3]])
		await get_tree().create_timer(0.6).timeout
	var n50 = rows.filter(func(r): return r[1] > 50.0).size()
	var n100 = rows.filter(func(r): return r[1] > 100.0).size()
	print("JH ozet: %d jutsu, >50 ms: %d, >100 ms: %d" % [rows.size(), n50, n100])
	print("JH bitti")
	get_tree().quit()
