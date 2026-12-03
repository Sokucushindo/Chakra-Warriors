extends Node
## Tam C++ sallanma (CwDangle) = betik mi: sıfırdan 90 adımlık hareket dizisi (koş, dur, dön), sonda tüm zincir kemikleri karşılaştırılır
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
	var D = load("res://scripts/actors/dangle.gd")
	print("DSEQ tam_cpp_var=", D._nat_full and D._nat != null)
	var m = pl.model
	m.process_mode = Node.PROCESS_MODE_DISABLED
	pl.set_physics_process(false)
	pl.set_process(false)
	await get_tree().process_frame
	var base: Vector3 = pl.global_position
	var base_r: float = pl.rotation.y
	var dl: Array = m._dangles.filter(func(x): return is_instance_valid(x) and not x.chains.is_empty())
	var full0: bool = D._nat_full
	var worst := 0.0
	var nb := 0
	for d in dl:
		var res := []
		for mode in [true, false]:
			D._nat_full = mode
			d._sim = null
			d._live = false
			d._t = 0.0
			d._p.clear(); d._o.clear()
			for ch in d.chains:
				ch.erase("_lq"); ch.erase("_rv"); ch.erase("_ra"); ch.erase("_stv")
			pl.global_position = base
			pl.rotation.y = base_r
			for i in 90:
				var tt := float(i) / 60.0
				var fwd := minf(tt, 0.8) * 5.0
				pl.global_position = base + Vector3(0, 0, -fwd)
				pl.rotation.y = base_r + (0.0 if i < 50 else (i - 50) * 0.04)
				var cols := [[pl.global_position + Vector3(0, 1.45, 0), 0.11, true], [pl.global_position + Vector3(0, 1.1, 0), 0.16, false]]
				d.step(1.0 / 60.0, cols)
			var r := []
			for ch in d.chains:
				for k in (ch["rest"] as PackedVector3Array).size():
					r.append(d.skel.get_bone_pose(int(ch["b0"]) + k))
			res.append(r)
		for i in res[0].size():
			var a: Transform3D = res[0][i]
			var b: Transform3D = res[1][i]
			worst = maxf(worst, a.origin.distance_to(b.origin))
			nb += 1
	D._nat_full = full0
	print("DSEQ %d kemik, en_buyuk_konum_farki=%.4f mm" % [nb, worst * 1000.0])
	m.process_mode = Node.PROCESS_MODE_INHERIT
	get_tree().quit()
