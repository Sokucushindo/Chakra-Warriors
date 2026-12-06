extends Node
## Dövüş duruşunda kolların gövdeye girmesi: oyuncu savaşta (düşman karşıda), kol kemik segmentleri gövde kapsülüne karşı
## ölçülür (FC satırları) ve 3 açıdan görüntü (fc_<tarz><n>.png). FSTY=temel,kapi
var main: Node


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _ready() -> void:
	await get_tree().process_frame
	main.shot_dir = "D:/proje/Naruto 3D/_tmp/fc"
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "hair_style": "diken", "hair": Color(0.3, 0.2, 0.12), "top": Color(0.7, 0.45, 0.25), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "village": "konoha", "age": "child"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	if Interiors.inst.inside != "":
		Interiors.inst.exit()
		await _w(3.0)
	Hud.show_game_hud(false)
	var pl = main.player
	var v = Game.village("konoha")
	var c0 = Game.from_map(Vector2(float(v["x"]) + float(v["r"]) + 262.0, float(v["y"]) + 300.0))
	pl.respawn(Vector3(c0.x, Game.terrain_height(c0.x, c0.z) + 1.0, c0.z))
	await _w(4.0)
	Gear.grant(Game.profile, "set_suna", "set", Color("263354"), Color("26262b"))
	Gear.grant(Game.profile, "alin_koruyucu", "kafa")
	Gear.apply_look(Game.profile)
	pl.rebuild_model()
	await _w(1.5)
	var e = Enemy.new()
	var a = Enemy.archetype("rogue", 0)
	a["hp"] = 99999.0
	a["level"] = 40
	e.setup(a)
	get_tree().current_scene.add_child(e)
	e.global_position = pl.global_position + pl.face_dir() * 9.0
	e.home = e.global_position
	e.target = pl
	e.state = "guard"
	e.set_physics_process(false)
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.current = true
	cam.fov = 34
	var stys := (OS.get_environment("FSTY") if OS.get_environment("FSTY") != "" else "temel").split(",", false)
	for sty in stys:
		pl.model.fstyle = sty
		pl.fight_until = Game.now() + 60.0
		await _w(2.5)
		print("FC tarz=", pl.model.fstyle, " savaş=", pl.model.fight_on, " ağırlık=", snappedf(pl.model.overlay.weights.get("fstance", 0.0), 0.01))
		var worst := {}
		for i in 40:
			await _w(0.03)
			var r := _clip(pl)
			for kk in r:
				if not worst.has(kk) or float(r[kk][0]) > float(worst[kk][0]):
					worst[kk] = r[kk]
		for kk in worst:
			print("FC %s %s pen=%.3f %s" % [sty, kk, float(worst[kk][0]), worst[kk][1]])
		await _views(pl, cam, "fc_c_" + sty)
		pl.model.play("block", 0.08)
		pl.model.overlay.set_pose("guard", 1.0)
		await _w(1.0)
		await pl.model.skel.skeleton_updated
		var r2 := _clip(pl)
		var skk: Skeleton3D = pl.model.skel
		var inv := skk.global_transform.affine_inverse()
		for bn in ["Head", "UpperChest", "LeftLowerArm", "LeftHand", "RightLowerArm", "RightHand", "RightUpperArm"]:
			print("FCB %s %s" % [bn, (inv * _bone(skk, bn)).snapped(Vector3.ONE * 0.01)])
		for kk in r2:
			print("FC guard %s pen=%.3f %s" % [kk, float(r2[kk][0]), r2[kk][1]])
		await _views(pl, cam, "fc_g_" + sty)
		pl.model.overlay.set_pose("guard", 0.0)
		break
	get_tree().quit()


func _bone(sk: Skeleton3D, b: String) -> Vector3:
	return (sk.global_transform * sk.get_bone_global_pose(sk.find_bone(b))).origin


## Kol segmentleri (üst kol, ön kol) boyunca noktalar gövde kapsüllerine (kalça-göğüs 0.15, göğüs-boyun 0.14) karşı.
## Kol kalınlığı 0.045 eklenir. Dönüş: {kol_segment: [en derin giriş m, açıklama]}
func _clip(pl) -> Dictionary:
	var sk: Skeleton3D = pl.model.skel
	var segs := [["Hips", "Chest", 0.15], ["Chest", "Neck", 0.14]]
	var arms := [["LeftUpperArm", "LeftLowerArm"], ["LeftLowerArm", "LeftHand"], ["RightUpperArm", "RightLowerArm"], ["RightLowerArm", "RightHand"]]
	var out := {}
	for am in arms:
		var p0 := _bone(sk, am[0])
		var p1 := _bone(sk, am[1])
		var worst := -1.0
		var info := ""
		for s in range(1, 11):
			var pt := p0.lerp(p1, s / 10.0)
			for sg in segs:
				var a := _bone(sk, sg[0])
				var b := _bone(sk, sg[1])
				var ab := b - a
				var u := clampf((pt - a).dot(ab) / maxf(1e-6, ab.length_squared()), 0.0, 1.0)
				var pen: float = float(sg[2]) + 0.045 - pt.distance_to(a + ab * u)
				if pen > worst:
					var lp: Vector3 = sk.global_transform.affine_inverse() * pt
					worst = pen
					info = "%s s=%.1f u=%.2f yerel=%s" % [sg[0], s / 10.0, u, lp.snapped(Vector3.ONE * 0.01)]
		out[am[0] + ">" + am[1]] = [worst, info]
	return out


func _views(pl, cam: Camera3D, nm: String) -> void:
	var sk: Skeleton3D = pl.model.skel
	var hd: Vector3 = _bone(sk, "Head")
	var fw: Vector3 = (sk.global_transform.basis * Vector3(0, 0, 1))
	fw = Vector3(fw.x, 0, fw.z).normalized()
	var sd = fw.cross(Vector3.UP)
	var c = Vector3(pl.global_position.x, hd.y - 0.45, pl.global_position.z)
	var offs := [fw * 3.0, fw * 2.6 - sd * 1.5, fw * 2.6 + sd * 1.5, sd * 3.0, -sd * 3.0]
	for k in offs.size():
		cam.global_position = c + offs[k] + Vector3.UP * 0.2
		cam.look_at(c, Vector3.UP)
		await get_tree().process_frame
		await main.shot("%s%d" % [nm, k])
