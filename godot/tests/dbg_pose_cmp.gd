extends Node
## Duruş katmanı C++ = betik mi: aynı başlangıç pozundan birkaç poz ağırlığıyla katman iki yolla işlenir, tüm kemikler karşılaştırılır
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.3, 0.35, 0.28), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	await _w(2.0)
	Hud.close_dialog()
	var pl = main.player
	var P = load("res://scripts/actors/pose_overlay.gd")
	var nat = P._nat
	var ov = pl.model.overlay
	var sk: Skeleton3D = pl.model.skel
	print("PCMP native=", nat != null)
	var worst := 0.0
	var sets := [{"ninja_run": 1.0}, {"seal": 1.0}, {"guard": 1.0}, {"bow": 0.7, "ninja_run": 0.4}, {"kick": 1.0}, {"seal": 0.5, "guard": 0.5}]
	for st in sets:
		pl.model.process_mode = Node.PROCESS_MODE_DISABLED
		await get_tree().process_frame
		var base := []
		for b in sk.get_bone_count():
			base.append([sk.get_bone_pose_position(b), sk.get_bone_pose_rotation(b)])
		var saved_w: Dictionary = ov.weights.duplicate()
		var saved_t: Dictionary = ov.targets.duplicate()
		var t0 = ov._t
		var res := []
		for pass_i in 2:
			P._nat = nat if (pass_i == 0 or OS.get_environment("PCMP_SAME") == "nat") and OS.get_environment("PCMP_SAME") != "scr" else null
			for b in sk.get_bone_count():
				sk.set_bone_pose_position(b, base[b][0])
				sk.set_bone_pose_rotation(b, base[b][1])
			ov.weights = saved_w.duplicate()
			ov.targets = saved_t.duplicate()
			ov._t = t0
			for k in st:
				ov.weights[k] = st[k]
				ov.targets[k] = st[k]
			ov._process_modification()
			var r := []
			for b in sk.get_bone_count():
				r.append(sk.get_bone_pose_rotation(b))
			res.append(r)
		P._nat = nat
		var wd := 0.0
		var wb := -1
		for b in sk.get_bone_count():
			var a: float = (res[0][b] as Quaternion).angle_to(res[1][b])
			if a > wd:
				wd = a
				wb = b
		if wb >= 0:
			print("PCMP   en farkli kemik: %s" % sk.get_bone_name(wb))
		print("PCMP %s en_buyuk_kemik_farki=%.6f rad" % [str(st), wd])
		worst = maxf(worst, wd)
		ov.weights = saved_w
		ov.targets = saved_t
		pl.model.process_mode = Node.PROCESS_MODE_INHERIT
	print("PCMP SONUC en_buyuk=%.6f rad (%.4f derece)" % [worst, rad_to_deg(worst)])
	get_tree().quit()
