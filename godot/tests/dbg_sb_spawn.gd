extends Node
## Skilltest F5 x5 (15 düşman) birebir: her basışın kurulum süresi + sonrasında kare süreleri (medyan/p95/p99, >33/>50 ms),
## fizik adımı, düşman sayısı, efekt düğümleri. Satırlar "SS".
var main: Node
var sb


## Hata dinleyicisi: "silinmiş yakalama" ve betik hatalarını yere göre sayar (LAMDBG yolu o anki jutsu yerini verir)
class ErrCount extends Logger:
	var mx := Mutex.new()
	var counts := {}
	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _en: bool, error_type: int, bts: Array[ScriptBacktrace]) -> void:
		var msg := rationale if rationale != "" else code
		var lam := msg.contains("Lambda capture")
		if not lam and error_type != ERROR_TYPE_SCRIPT:
			return
		var where := "%s:%d %s" % [file.get_file(), line, function]
		for bt in bts:
			if bt.get_frame_count() > 0:
				where = "%s:%d %s" % [bt.get_frame_file(0).get_file(), bt.get_frame_line(0), bt.get_frame_function(0)]
				break
		if lam and (where.begins_with("clan_jutsu") or where.begins_with("alet_kit")):
			where += " <- " + str(Engine.get_meta("lam_cur", "?"))
		var key := ("LAMBDA " if lam else "SCRIPT " + msg.substr(0, 60) + " ") + where
		mx.lock()
		counts[key] = int(counts.get(key, 0)) + 1
		mx.unlock()


var errs := ErrCount.new()
var _pfp := {}


func _frames(sec: float, tag: String) -> void:
	var ft: Array = []
	var t0 := Time.get_ticks_usec()
	var last := t0
	var pf0 := Engine.get_physics_frames()
	var gpu := 0.0
	var cpu := 0.0
	var vr = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vr, true)
	var tp := 0.0
	var tf := 0.0
	var slow := 0
	Engine.set_meta("hs_skip", 0.0)
	while (Time.get_ticks_usec() - t0) / 1e6 < sec:
		await get_tree().process_frame
		var n := Time.get_ticks_usec()
		ft.append((n - last) / 1000.0)
		var pfn: Dictionary = (Engine.get_meta("pf") as Dictionary).duplicate() if Engine.has_meta("pf") else {}
		if (n - last) / 1000.0 > 100.0:
			var dd := []
			for kk in pfn:
				var dv = int(pfn[kk]) - int(_pfp.get(kk, 0))
				if dv > 2000:
					dd.append([dv, kk])
			dd.sort_custom(func(a, c): return a[0] > c[0])
			var txt := ""
			for q in dd.slice(0, 6):
				txt += " %s=%.0f" % [q[1], q[0] / 1000.0]
			var pc := "boru hattı çizim %d yüzey %d özelleştirme %d mesh %d" % [Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW), Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE), Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION), Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH)]
			print("SS UZUN %s kare=%d %.0f ms | gpu %.1f rcpu %.1f process %.0f fizik %.0f | %s |%s" % [tag, Engine.get_process_frames(), (n - last) / 1000.0, RenderingServer.viewport_get_measured_render_time_gpu(vr), RenderingServer.viewport_get_measured_render_time_cpu(vr) + RenderingServer.get_frame_setup_time_cpu(), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, pc, txt])
		_pfp = pfn
		last = n
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(vr)
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(vr) + RenderingServer.get_frame_setup_time_cpu()
		tp += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		tf += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		if Engine.time_scale < 0.5:
			slow += 1
	ft.sort()
	var k := ft.size()
	var over33 := ft.filter(func(x): return x > 33.3).size()
	var over50 := ft.filter(func(x): return x > 50.0).size()
	var fighters = get_tree().get_nodes_in_group("fighters").filter(func(x): return is_instance_valid(x) and x is Enemy and x.get("team") != "dummy" and not x.is_dead()).size()
	var parts = 0
	for n in get_tree().current_scene.get_children():
		if n is GPUParticles3D and n.visible:
			parts += 1
	print("SS %-10s kare %d | ort %.0f FPS | medyan %.1f p95 %.1f p99 %.1f en kötü %.0f ms | >33ms %d >50ms %d | gpu %.1f rcpu %.1f | fizik/kare %.2f | düşman %d | parçacık %d | ts %.2f | process %.1f fizik %.1f ms | agir cekim kare %%%.0f | atlanan duraksama %.1f sn" % [tag, k, k / sec,
		ft[k / 2], ft[int(k * 0.95)], ft[int(k * 0.99)], ft[k - 1], over33, over50, gpu / k, cpu / k, float(Engine.get_physics_frames() - pf0) / k, fighters, parts, Engine.time_scale, tp / k, tf / k, 100.0 * slow / k, float(Engine.get_meta("hs_skip", 0.0))])


func _ready() -> void:
	OS.add_logger(errs)
	if OS.has_environment("PFALL"):
		Engine.set_meta("pf", {})
	seed(int(OS.get_environment("SS_SEED")) if OS.get_environment("SS_SEED") != "" else 777)
	sb = load("res://scripts/core/sandbox.gd").new()
	sb.set("main", main)
	add_child(sb)
	await get_tree().create_timer(14.0).timeout
	Hud.close_dialog()
	var pl = Game.player
	if Interiors.inst and Interiors.inst.inside != "":
		await Interiors.inst.exit()
	pl.respawn(Vector3(-500, 9, 760))
	await get_tree().create_timer(8.0).timeout
	print("SS ayar fizik %d tps, en çok adım %d, vsync %s, max_fps %d" % [Engine.physics_ticks_per_second, Engine.max_physics_steps_per_frame, str(DisplayServer.window_get_vsync_mode()), Engine.max_fps])
	if OS.get_environment("SS_UNCAP") != "":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = 0
	await _frames(6.0, "taban")
	for i in 5:
		var t0 := Time.get_ticks_usec()
		sb._spawn_foes()
		var t1 := Time.get_ticks_usec()
		print("SS F5 #%d kurulum %.0f ms" % [i + 1, (t1 - t0) / 1000.0])
		await _frames(2.0, "F5_%d" % (i + 1))
	var tw0 := Time.get_ticks_msec()
	while get_tree().get_nodes_in_group("fighters").filter(func(x): return is_instance_valid(x) and x is Enemy and x.get("arch") is Dictionary and float(x.arch.get("hp", 0)) == 2000.0).size() < 15 and Time.get_ticks_msec() - tw0 < 30000:
		await _frames(1.0, "yukleniyor")
	print("SS 15 kişi hazır: son F5'ten %.1f sn sonra" % ((Time.get_ticks_msec() - tw0) / 1000.0))
	var foes = get_tree().get_nodes_in_group("fighters").filter(func(x): return is_instance_valid(x) and x is Enemy and x.get("team") != "dummy" and x.get("arch") is Dictionary and float(x.arch.get("hp", 0)) == 2000.0)
	var ctr := Vector3.ZERO
	for f in foes:
		ctr += f.global_position
	ctr /= maxf(1, foes.size())
	print("SS çağrılan %d" % foes.size())
	await _frames(10.0, "15_bos")
	pl.global_position = ctr + Vector3(0, 1, 0)
	for f in foes:
		f.target = pl
	Engine.set_meta("pf", {})
	var pfs := Engine.get_physics_frames()
	var tt0 := Time.get_ticks_usec()
	await _frames(30.0, "15_savas")
	var d: Dictionary = Engine.get_meta("pf")
	var ks = d.keys()
	ks.sort_custom(func(a, b): return d[a] > d[b])
	var tot := 0.0
	for k in d:
		tot += d[k]
	print("SS PROF toplam %.1f ms/sn (fizik kare %d)" % [tot / 1000.0 / 30.0, Engine.get_physics_frames() - pfs])
	for k in ks:
		if String(k).begins_with("own_") or String(k).begins_with("dg_"):
			print("SS SAY %-40s %.0f /sn" % [k, d[k] / 30.0])
	for k in ks.slice(0, 14):
		print("SS PROF %-36s %.1f ms/sn" % [k, d[k] / 1000.0 / 30.0])
	var sk := 0
	var vis := 0
	for n in get_tree().get_nodes_in_group("fighters") + get_tree().get_nodes_in_group("talkers"):
		if n is Node3D:
			sk += 1
	print("SS kişi (dövüşçü+konuşan) %d" % sk)
	var kg = get_node_or_null("/root/Kage")
	if kg:
		print("SS kage yardim: toplanan %d, sahnedeki muttefik %d" % [(kg.assist.get("rallied", []) as Array).size(), (kg.assist.get("allies", []) as Array).filter(func(x): return is_instance_valid(x) and x.is_inside_tree()).size()])
	print("SS adım fizik %d tps, en çok adım %d" % [Engine.physics_ticks_per_second, Engine.max_physics_steps_per_frame])
	await main.shot("sb15")
	var ek = errs.counts.keys()
	ek.sort_custom(func(a, c): return errs.counts[a] > errs.counts[c])
	for k in ek:
		print("SS HATA %5d %s" % [errs.counts[k], k])
	print("SS BITTI")
	get_tree().quit()
