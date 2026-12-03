extends Node
## Saç / kumaş sallanması C++ = betik mi: koşan karakterin gerçek sallanma durumu kopyalanır, aynı adım iki yolla hesaplanır,
## zincir noktaları ve kemik pozları karşılaştırılır (en büyük fark mm).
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
	var nat = D._nat
	print("DCMP native=", nat != null)
	Input.action_press("move_forward")
	var worst := 0.0
	var worst_q := 0.0
	var n_ch := 0
	for trial in 12:
		await _w(0.18)
		if trial == 6:
			Input.action_release("move_forward")
		var m = pl.model
		var dl: Array = m._dangles.filter(func(x): return is_instance_valid(x) and x._live and not x.chains.is_empty())
		if dl.is_empty():
			continue
		m.process_mode = Node.PROCESS_MODE_DISABLED
		await get_tree().process_frame
		for d in dl:
			var cols := [[pl.global_position + Vector3(0, 1.45, 0), 0.11, true], [pl.global_position + Vector3(0, 1.1, 0), 0.16, false]]
			var sp = d._p.duplicate(true)
			var so = d._o.duplicate(true)
			var sc = d.chains.duplicate(true)
			var st = d._t
			var bones := {}
			D._nat = nat
			d.step(0.016, cols)
			var pn = d._p.duplicate(true)
			var bn := []
			for ch in d.chains:
				for k in (ch["rest"] as PackedVector3Array).size():
					bn.append(d.skel.get_bone_pose(int(ch["b0"]) + k))
			d._p = sp; d._o = so; d.chains = sc; d._t = st
			D._nat = null
			d.step(0.016, cols)
			D._nat = nat
			var i := 0
			for ci in pn.size():
				n_ch += 1
				for k in (pn[ci] as PackedVector3Array).size():
					worst = maxf(worst, (pn[ci][k] as Vector3).distance_to(d._p[ci][k]))
			for ch in d.chains:
				for k in (ch["rest"] as PackedVector3Array).size():
					var bs: Transform3D = d.skel.get_bone_pose(int(ch["b0"]) + k)
					worst_q = maxf(worst_q, bs.origin.distance_to((bn[i] as Transform3D).origin))
					worst_q = maxf(worst_q, (bs.basis.get_rotation_quaternion().angle_to((bn[i] as Transform3D).basis.get_rotation_quaternion())))
					i += 1
		m.process_mode = Node.PROCESS_MODE_INHERIT
	print("DCMP zincir=%d en_buyuk_nokta_farki=%.4f mm kemik_farki=%.5f" % [n_ch, worst * 1000.0, worst_q])
	get_tree().quit()
