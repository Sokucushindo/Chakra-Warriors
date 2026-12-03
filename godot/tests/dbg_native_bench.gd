extends Node
## Mikro ölçüm: duruş katmanı ve sallanma adımı, C++ ile betik yolu (aynı karakter, 2000 tekrar)
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "f", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "f19", "hair": Color(0.85, 0.75, 0.3), "top": Color(0.3, 0.35, 0.28), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	await _w(2.0)
	Hud.close_dialog()
	var pl = main.player
	Input.action_press("move_forward")
	await _w(0.6)
	var P = load("res://scripts/actors/pose_overlay.gd")
	var D = load("res://scripts/actors/dangle.gd")
	var pn = P._nat
	var dn = D._nat
	var ov = pl.model.overlay
	pl.model.process_mode = Node.PROCESS_MODE_DISABLED
	await get_tree().process_frame
	var N := 2000
	for st in [{"ninja_run": 1.0}, {"guard": 1.0, "seal": 0.3}]:
		for k in st:
			ov.weights[k] = st[k]
			ov.targets[k] = st[k]
		for mode in ["C++", "betik"]:
			P._nat = pn if mode == "C++" else null
			var t0 := Time.get_ticks_usec()
			for i in N:
				ov._process_modification()
			print("BENCH duruş %s %s: %.1f µs/çağrı" % [str(st), mode, float(Time.get_ticks_usec() - t0) / N])
		for k in st:
			ov.weights[k] = 0.0
			ov.targets[k] = 0.0
	P._nat = pn
	var dl: Array = pl.model._dangles.filter(func(x): return is_instance_valid(x) and not x.chains.is_empty())
	var cols := [[pl.global_position + Vector3(0, 1.45, 0), 0.11, true], [pl.global_position + Vector3(0, 1.1, 0), 0.16, false]]
	var nch := 0
	for d in dl:
		nch += d.chains.size()
	for mode in ["C++", "betik"]:
		D._nat = dn if mode == "C++" else null
		var t1 := Time.get_ticks_usec()
		for i in N:
			for d in dl:
				d.step(0.016, cols)
		print("BENCH sallanma (%d nesne, %d zincir) %s: %.1f µs/kare" % [dl.size(), nch, mode, float(Time.get_ticks_usec() - t1) / N])
	D._nat = dn
	pl.model.process_mode = Node.PROCESS_MODE_INHERIT
	get_tree().quit()
