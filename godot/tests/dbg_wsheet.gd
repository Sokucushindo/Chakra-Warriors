extends Node
## Silah savaş duruşu kontrol sayfası (2026-12-06): tek açılışta WIDS silahlarını STS duruşlarında, SAVAŞ hâlinde (fight_on idle)
## 3 açıdan (ön 3/4, yan, arka 3/4) çeker -> OUT/wsh_<silah>_<duruş>_<açı>.jpg. FIGHT=0 -> savaş dışı silah çekili bekleme.
var main: Node
var _dbg = null
const DBG = preload("res://tests/dbg_wstance.gd")


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.3, 0.2, 0.12), "top": Color(0.9, 0.45, 0.12), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.25, 0.45, 0.8), "age": "adult"}
	main._start_new_game()
	await get_tree().create_timer(8.0).timeout
	Hud.close_dialog()
	WorldDay.auto = false
	Game.settings["grass"] = 0
	if Interiors.inst.inside != "":
		Interiors.inst.exit()
		await get_tree().create_timer(3.0).timeout
	var pl = main.player
	var c = ChuninExam.stadium_pos("konoha")
	pl.respawn(Vector3(c.x, Game.ground_height(c.x, c.z) + 0.5, c.z))
	await get_tree().create_timer(4.0).timeout
	Hud.show_game_hud(false)
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.current = true
	cam.fov = 30
	var out := OS.get_environment("OUT")
	var fight := OS.get_environment("FIGHT") != "0"
	var wids := OS.get_environment("WIDS").split(",", false)
	var sts := (OS.get_environment("STS") if OS.get_environment("STS") != "" else "hafif,orta,agir").split(",", false)
	for wid in wids:
		Gear.grant(Game.profile, wid, "sag")
		if OS.get_environment("SID") != "":   # SID: kıyafet seti
			Gear.grant(Game.profile, OS.get_environment("SID"), "sag")
		Gear.apply_look(Game.profile)
		pl.rebuild_model()
		await get_tree().create_timer(1.2).timeout
		Game.profile["weapon_drawn"] = OS.get_environment("STOW") == ""
		pl.model.set_drawn(OS.get_environment("STOW") == "", false)   # STOW=1: kında / sırtta
		for st in sts:
			Game.profile["wstance"] = st
			pl.model.wstance = st
			pl.set_physics_process(true)
			pl.rotation = Vector3.ZERO
			pl.model.rotation.y = 0.0
			if fight:
				pl.fight_until = Game.now() + 999.0
				pl.model.fight_on = true
			var an := OS.get_environment("ANIM")   # ANIM=run/walk: hareket hâlinde silah tutuşu (fizik kapalı, poz sabit kalsın)
			if an != "":
				pl.set_physics_process(false)
			pl.model.play(an if an != "" else "idle", 0.1)
			await get_tree().create_timer(1.6 if st != sts[0] else 2.6).timeout
			print("WSH %s %s fam=%s fs=%s w=%s" % [wid, st, load("res://scripts/combat/weapon_bm.gd").family(wid), pl.model.overlay.fstance_id, pl.model.overlay.weights.get("fstance", -1)])
			var sk: Skeleton3D = pl.model.skel
			if _dbg == null:
				_dbg = DBG.new()
			for w in pl.model.weapons:
				if w["side"] == "Right":
					var dz: Vector3 = (sk.global_basis.orthonormalized().inverse() * (w["node"] as Node3D).global_basis.z).normalized()
					var hp: Vector3 = sk.get_bone_global_pose(sk.find_bone("RightHand")).origin
					print("WDIR %s %s uc=%s istenen=%s el=%s" % [wid, st, str(dz.snapped(Vector3.ONE * 0.01)), str(pl.model.overlay.key_blade.snapped(Vector3.ONE * 0.01)), str(hp.snapped(Vector3.ONE * 0.01))])
			print("WCLIP %s %s %s %s tw=%.2f" % [wid, st, str(_dbg._clip(pl)[0]), _dbg._clip(pl)[1], pl.model.rig.two_hand_w])
			var fw: Vector3 = (sk.global_transform.basis * Vector3(0, 0, 1))
			fw = Vector3(fw.x, 0, fw.z).normalized()
			var sd = fw.cross(Vector3.UP)
			var ctr: Vector3 = pl.global_position + Vector3.UP * 1.0
			var offs := [fw * 3.4 - sd * 1.6, -sd * 3.6, sd * 3.6, -fw * 3.0 - sd * 1.8, (fw * 3.4 - sd * 1.6) * 0.42, (fw * 2.0 + sd * 2.6) * 0.42]
			var chest: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Chest")).origin
			for v in offs.size():
				if OS.get_environment("VIEWS") != "" and not (str(v) in OS.get_environment("VIEWS").split(",")):
					continue
				var cc: Vector3 = ctr if v < 4 else chest + Vector3.DOWN * 0.1
				cam.global_position = cc + offs[v] + Vector3.UP * (0.35 if v < 4 else 0.2)
				cam.look_at(cc, Vector3.UP)
				await RenderingServer.frame_post_draw
				var im = get_viewport().get_texture().get_image()
				var w = im.get_width()
				var h = im.get_height()
				im = im.get_region(Rect2i(int(w * 0.33), int(h * 0.02), int(w * 0.34), int(h * 0.96)))
				im.resize(420, int(420.0 * h * 0.96 / (w * 0.34)))
				im.save_jpg(out + "/wsh_%s_%s_%d.jpg" % [wid, st, v], 0.85)
	get_tree().quit()
