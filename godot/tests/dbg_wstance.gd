extends Node
## Silah duruşları (2026-12-05): WIDS silahlarıyla STS duruşlarında bekleme (3 açı), blok (2 açı) ve kombo adımlarının vuruş anı.
## Çıktı: WS satırları (sağ eldeki silahın ucu karakter uzayında: +X sol, +Y yukarı, +Z ön), ws_<silah>_<duruş>_<tür><n>.png
var main: Node
const KEYED = preload("res://scripts/combat/keyed_combos.gd")
const WS = preload("res://scripts/combat/weapon_stance.gd")


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "hair_style": "diken", "hair": Color(0.3, 0.2, 0.12), "top": Color(0.9, 0.45, 0.12), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.25, 0.45, 0.8), "age": "adult"}
	main._start_new_game()
	await get_tree().create_timer(9.0).timeout
	Hud.close_dialog()
	if Interiors.inst.inside != "":
		Interiors.inst.exit()
		await get_tree().create_timer(3.0).timeout
	var pl = main.player
	var v = Game.village("konoha")
	var vc = Game.from_map(Vector2(v["x"], v["y"]))
	var sp := _empty_spot(Vector3(vc.x, 0, vc.z))   # boş açık alan: köylerden, yollardan, sudan uzak, düz
	pl.respawn(Vector3(sp.x, Game.terrain_height(sp.x, sp.z) + 1.0, sp.z))
	await get_tree().create_timer(6.0).timeout
	print("WSP ", pl.global_position)
	Hud.show_game_hud(false)
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.current = true
	cam.fov = 34
	cam.global_position = pl.global_position + Vector3(3, 1.5, 3)   # yakında: uzak kamerada iskelet uyur (poz katmanı işlemez)
	cam.look_at(pl.global_position + Vector3.UP, Vector3.UP)
	var wids := OS.get_environment("WIDS").split(",", false)
	var sts := (OS.get_environment("STS") if OS.get_environment("STS") != "" else "hafif,orta,agir").split(",", false)
	var combo := OS.get_environment("COMBO") != ""
	for wid in wids:
		Gear.grant(Game.profile, wid, "sag")
		Gear.apply_look(Game.profile)
		pl.rebuild_model()
		await get_tree().create_timer(1.5).timeout
		Game.profile["weapon_drawn"] = true
		pl.model.set_drawn(true, false)
		for st in sts:
			Game.profile["wstance"] = st
			pl.model.wstance = st
			pl.set_physics_process(true)
			pl.model.play("idle", 0.1)
			await get_tree().create_timer(2.0).timeout
			pl.set_physics_process(false)
			print("WS %s %s rev=%s k=%.2f pose=%s guard=%s" % [wid, st, pl.model.rev_grip, pl.model._rev_k, pl.model._st_cur, pl.model._ws_guard()])
			pl.model.overlay.guard_dbg = true
			for q in 6:
				await get_tree().process_frame
				print("WSF ", pl.model.overlay.targets.get("w_gyaku"), " ", pl.model.overlay.weights.get("w_gyaku"), " sw=", pl.model.overlay.weights.get("w_sword"), " g=", pl.model.overlay.weights.get("guard"), " id=", pl.model.overlay.get_instance_id(), " act=", pl.model.overlay.active, " inf=", pl.model.overlay.influence)
			await get_tree().create_timer(0.2).timeout
			print("WSA cur=", pl.model.current, " tg=", pl.model.overlay.targets.get("w_gyaku"), " st=", pl.model.stance, " drawn=", pl.model.drawn, " stow=", pl.model._stowed, " kt=", pl.model.overlay.key_t, " run=", pl.model.overlay.weights.get("ninja_run"), " ", pl.model.overlay.guard_dbg_out, " w=", pl.model.overlay.weights.get("w_gyaku", 0.0), " sax=", pl.model.overlay.stance_ax.keys())
			pl.model.overlay.guard_dbg_out.clear()
			_dir(pl, "idle")
			print("CLIP %s %s idle %s" % [wid, st, _clip(pl)])
			await _views(pl, cam, "ws_%s_%s_i" % [wid, st], 3)
			pl.model.play("block", 0.08)
			pl.model.overlay.set_pose("guard", 1.0)
			await get_tree().create_timer(1.2).timeout
			_dir(pl, "guard")
			print("CLIP %s %s guard %s" % [wid, st, _clip(pl)])
			await _views(pl, cam, "ws_%s_%s_g" % [wid, st], 2)
			pl.model.overlay.set_pose("guard", 0.0)
			pl.model.play("idle", 0.1)
			await get_tree().create_timer(0.8).timeout
			if combo:
				var cid := WS.combo_id(wid, st)
				if not KEYED.has(cid):
					continue
				var stp: Array = KEYED.steps(cid)
				for i in stp.size():
					pl.model.overlay.key_mass = KEYED.mass(cid)
					if bool(stp[i].get("two", false)):
						pl.model.rig.two_hand_node = pl.model.weapons[0]["node"]
						pl.model.rig.two_hand_off = -0.12
						pl.model.rig.two_hand_w = 1.0
					pl.model.overlay.play_keys(stp[i], 0.5)
					var ht := float(stp[i]["hit"]) / 0.5
					var worst := [0.0, ""]
					var tt := 0.0
					while tt < float(stp[i]["len"]) / 0.5:
						await get_tree().process_frame
						tt += get_process_delta_time()
						var cc: Array = _clip(pl)
						if float(cc[0]) > float(worst[0]):
							worst = [cc[0], "%s t=%.2f %s" % [cc[1], tt * 0.5, cc[2]]]
					print("CLIP %s %s c%d worst=%.3f %s" % [wid, st, i, float(worst[0]), worst[1]])
					print("LH %s %s c%d %s" % [wid, st, i, _clip(pl)[2]])
					pl.model.overlay.play_keys(stp[i], 0.5)
					await get_tree().create_timer(ht).timeout
					await _views(pl, cam, "ws_%s_%s_c%d" % [wid, st, i], 1, true)
					await get_tree().create_timer(maxf(0.1, float(stp[i]["len"]) / 0.5 - ht)).timeout
					pl.model.overlay.stop_keys()
					await get_tree().create_timer(0.4).timeout
	get_tree().quit()


func _views(pl, cam: Camera3D, nm: String, n: int, quick := false) -> void:
	var sk: Skeleton3D = pl.model.skel
	var hd: Vector3 = (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Head"))).origin
	var fw: Vector3 = (sk.global_transform.basis * Vector3(0, 0, 1)).normalized()
	fw = Vector3(fw.x, 0, fw.z).normalized()
	var sd = fw.cross(Vector3.UP)
	var c = Vector3(pl.global_position.x, hd.y - 0.55, pl.global_position.z)
	var offs := [fw * 3.6 - sd * 1.2, sd * 3.6, -fw * 2.6 - sd * 2.4]
	if quick:
		offs = [fw * 4.0 - sd * 3.0]
	for k in mini(n, offs.size()):
		cam.global_position = c + offs[k] + Vector3.UP * 0.3
		cam.look_at(c, Vector3.UP)
		await get_tree().process_frame
		await main.shot("%s%d" % [nm, k])


func _dir(pl, tag: String) -> void:
	for w in pl.model.weapons:
		if w["side"] == "Right" and pl.model.n_in_hand(w):
			var n: Node3D = w["node"]
			var mb: Basis = pl.model.skel.global_transform.basis.orthonormalized()
			var z: Vector3 = (mb.inverse() * n.global_transform.basis.z).normalized()
			var ax = pl.model._g_axes.get("Right", [])
			var hb = pl.model.skel.find_bone("RightHand")
			var hz := Vector3.ZERO
			if ax.size() > 0:
				hz = (pl.model.skel.get_bone_global_pose(hb).basis.orthonormalized() * (ax[0] as Vector3)).normalized()
			print("WSD %s tip=%s ax_long=%s nb=%s" % [tag, z.snapped(Vector3.ONE * 0.01), hz.snapped(Vector3.ONE * 0.01), n.transform.basis.z.normalized().snapped(Vector3.ONE * 0.01)])


## Boş açık alan: tüm köy merkezlerinden 900 m+, yoldan 40 m+, kara (su yok), çevresi düz (±0.6 m)
func _empty_spot(c: Vector3) -> Vector3:
	var best := c
	var bs := -1.0
	for r in [1200.0, 1600.0, 2000.0, 2500.0]:
		for k in 24:
			var a: float = k * TAU / 24.0
			var q: Vector3 = c + Vector3(cos(a), 0, sin(a)) * r
			var vd: float = 1e9
			for v in Game.world_info["villages"]:
				var vp = Game.from_map(Vector2(v["x"], v["y"]))
				vd = minf(vd, Vector2(vp.x - q.x, vp.z - q.z).length())
			if vd < 900.0 or Game.road_dist(q.x, q.z) < 40.0:
				continue
			var h0: float = Game.terrain_height(q.x, q.z)
			if Game.ground_height(q.x, q.z) > h0 + 0.05:
				continue
			var fl: float = 0.0
			for o in [Vector3(6, 0, 0), Vector3(-6, 0, 0), Vector3(0, 0, 6), Vector3(0, 0, -6)]:
				fl = maxf(fl, absf(Game.terrain_height(q.x + o.x, q.z + o.z) - h0))
			if fl > 0.6:
				continue
			var sc: float = vd - fl * 100.0
			if sc > bs:
				bs = sc
				best = q
		if bs > 0.0:
			break
	print("WSP bos alan uzaklik=%d" % int(bs))
	return best


## Ağzın gövdeye / bacaklara girmesi: ağız boyunca 4 cm'de bir nokta, gövde ekseni (kalça-boyun) 0.15 m, bacaklar 0.085 m yarıçaplı
## kapsül. Dönüş: [en derin giriş m, kemik, sol el - kabza uzaklığı]
func _clip(pl) -> Array:
	var sk: Skeleton3D = pl.model.skel
	var gp = func(b: String) -> Vector3: return _bone_at(sk, b)
	var segs := [["Hips", "Chest", 0.16], ["Chest", "Neck", 0.15], ["LeftUpperLeg", "LeftLowerLeg", 0.085], ["RightUpperLeg", "RightLowerLeg", 0.085], ["LeftLowerLeg", "LeftFoot", 0.06], ["RightLowerLeg", "RightFoot", 0.06], ["Neck", "Head", 0.1]]
	var worst := 0.0
	var wb := ""
	var lh := -1.0
	for w in pl.model.weapons:
		if w["side"] != "Right" or not pl.model.n_in_hand(w):
			continue
		var n: Node3D = w["node"]
		var sc: float = n.transform.basis.get_scale().z
		var z := 0.12
		while z < 0.8:
			var pt: Vector3 = n.global_transform * Vector3(0, 0, z)
			for sg in segs:
				var a: Vector3 = gp.call(sg[0])
				var b: Vector3 = gp.call(sg[1])
				var ab := b - a
				var u := clampf((pt - a).dot(ab) / maxf(1e-6, ab.length_squared()), 0.0, 1.0)
				var d := pt.distance_to(a + ab * u)
				var pen: float = float(sg[2]) - d
				if pen > worst:
					worst = pen
					wb = "%s z=%.2f" % [sg[0], z]
			z += 0.04
		var lhp: Vector3 = gp.call("LeftHand")
		var h0: Vector3 = n.global_transform * Vector3(0, 0, -0.18)
		var h1: Vector3 = n.global_transform * Vector3(0, 0, 0.05)
		var hu := clampf((lhp - h0).dot(h1 - h0) / maxf(1e-6, (h1 - h0).length_squared()), 0.0, 1.0)
		lh = lhp.distance_to(h0 + (h1 - h0) * hu)
		var rhp: Vector3 = gp.call("RightHand")
		var ru := clampf((rhp - h0).dot(h1 - h0) / maxf(1e-6, (h1 - h0).length_squared()), 0.0, 1.0)
		wb += " id=%s org-rh=%.2f org-lh=%.2f" % [w["id"], n.global_position.distance_to(rhp), n.global_position.distance_to(lhp)]
		wb += " rh=%.2f ru=%.2f lu=%.2f L-R=%.2f" % [rhp.distance_to(h0 + (h1 - h0) * ru), ru, hu, lhp.distance_to(rhp)]
	return [snappedf(worst, 0.001), wb, "lh=%.2f sc=%.2f tw=%.2f" % [lh, float(pl.model.weapons[0]["node"].transform.basis.get_scale().z), float(pl.model.rig.two_hand_w)]]


var _ba := {}
## Kemiğin son (poz katmanı uygulanmış) konumu: BoneAttachment3D ile (get_bone_global_pose katman öncesini verir)
func _bone_at(sk: Skeleton3D, b: String) -> Vector3:
	var a = _ba.get(b)
	if a == null or not is_instance_valid(a) or a.get_parent() != sk:
		a = BoneAttachment3D.new()
		a.bone_name = b
		sk.add_child(a)
		_ba[b] = a
	return (a as Node3D).global_position
