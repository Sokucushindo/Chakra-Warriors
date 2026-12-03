extends Node
## Takılma avı: _tmp/instr.py ile sarılmış oyunda, açılıştan sonra SEC saniye boyunca 80 ms'yi aşan her karede en pahalı işleri yaz.
## WALK=1: oyuncu Konoha'da düz yürür (yeni bölge açılması). Bitince: python _tmp/instr.py off
var main: Node


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.3, 0.35, 0.28), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	Hud.close_dialog()
	Engine.set_meta("pf", {})
	var sec := float(OS.get_environment("SEC")) if OS.get_environment("SEC") != "" else 25.0
	var prev := {}
	var tl := Time.get_ticks_usec()
	var t0 := Time.get_ticks_msec()
	var f := 0
	var hist := {"0-20": 0, "20-50": 0, "50-100": 0, "100+": 0}
	var walk := OS.get_environment("WALK") != ""
	var pn := 0
	var pr := 0
	while Time.get_ticks_msec() - t0 < sec * 1000.0:
		if walk:
			Input.action_press("move_forward")
		await get_tree().process_frame
		f += 1
		var tn := Time.get_ticks_usec()
		var ms := (tn - tl) / 1000.0
		tl = tn
		hist["0-20" if ms < 20 else ("20-50" if ms < 50 else ("50-100" if ms < 100 else "100+"))] += 1
		var cur: Dictionary = Engine.get_meta("pf")
		if ms > 80.0:
			var ds := []
			for k in cur:
				var dv: int = int(cur[k]) - int(prev.get(k, 0))
				if dv > 3000:
					ds.append([dv, k])
			ds.sort_custom(func(a, b): return a[0] > b[0])
			var top := []
			for e in ds.slice(0, 5):
				top.append("%s %.0f" % [e[1], e[0] / 1000.0])
			print("HITCH t=%.1f kare=%.0f ms | islem %.0f fizik %.0f | dugum %+d kaynak %+d | %s" % [(Time.get_ticks_msec() - t0) / 1000.0, ms,
				Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
				int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)) - pn, int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)) - pr, ", ".join(top)])
		prev = cur.duplicate()
		pn = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		pr = int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT))
	Input.action_release("move_forward")
	print("HIST %s FPS %d" % [hist, Engine.get_frames_per_second()])
	get_tree().quit()
