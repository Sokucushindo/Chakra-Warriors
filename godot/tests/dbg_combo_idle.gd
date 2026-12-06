extends Node
## Kombodan sonra savaş beklemesinde gövde kayboluyor mu (2026-12-06 ananinaminakoyim.png): SID set, W silah (boş = silahsız).
## Kombo 4 sn, sonra 4 sn bekleme; her 0.25 sn bozuk (NaN / dev) kemik ara -> CI satırları + görüntü
var main: Node
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "kısa", "hair": Color(0.2, 0.15, 0.1), "top": Color(0.9, 0.45, 0.12), "pants": Color(0.15, 0.15, 0.2), "skin": Color(0.95, 0.8, 0.66), "eye": Color(0.2, 0.4, 0.9), "age": "adult"}
	main._start_new_game()
	await get_tree().create_timer(6.0).timeout
	while is_instance_valid(main.loading):
		await get_tree().create_timer(0.5).timeout
	await get_tree().create_timer(2.0).timeout
	Hud.close_dialog()
	WorldDay.auto = false
	if Interiors.inst.inside != "":
		Interiors.inst.exit()
		await get_tree().create_timer(3.0).timeout
	var pl = main.player
	var c = ChuninExam.stadium_pos("konoha")
	c.y = Game.ground_height(c.x, c.z) + 0.3
	pl.respawn(c)
	await get_tree().create_timer(1.0).timeout
	pl.max_hp = 99999.0
	pl.hp = 99999.0
	if OS.get_environment("SID") != "":
		Gear.grant(Game.profile, OS.get_environment("SID"), "set")
	if OS.get_environment("W") != "":
		Gear.grant(Game.profile, OS.get_environment("W"), "sag")
	Gear.apply_look(Game.profile)
	pl.rebuild_model()
	await get_tree().create_timer(2.0).timeout
	if OS.get_environment("W") != "":
		Game.profile["weapon_drawn"] = true
		pl.model.set_drawn(true, false)
	var a = Enemy.archetype("rogue", 0)
	a["respawn"] = false
	var e = Enemy.new()
	e.setup(a)
	get_tree().current_scene.add_child(e)
	e.global_position = pl.global_position + Vector3(0, 0, -1.2)
	e.hp = 99999.0
	e.max_hp = 99999.0
	e.set_physics_process(false)
	pl.combat.lock_target = e
	var cam = Camera3D.new()
	main.add_child(cam)
	var t := 0.0
	var bad_seen := false
	while t < 9.0:
		await get_tree().create_timer(0.05).timeout
		t += 0.05
		if t < 4.0 and pl.combat.action in ["", "attack"]:
			pl.combat.attack()
		if int(t * 20) % 5 == 0:
			var sk: Skeleton3D = pl.model.skel
			var bad := []
			var root: Vector3 = sk.global_position
			for i in sk.get_bone_count():
				var o: Vector3 = (sk.global_transform * sk.get_bone_global_pose(i)).origin
				if not o.is_finite() or o.distance_to(root) > 4.0:
					bad.append(sk.get_bone_name(i))
			var hs: Vector3 = sk.get_bone_global_pose(sk.find_bone("Head")).basis.get_scale()
			var cs: Vector3 = sk.get_bone_global_pose(sk.find_bone("Chest")).basis.get_scale()
			if not bad.is_empty() or hs.length() < 0.5 or cs.length() < 0.5:
				print("CI t=%.2f bozuk=%s baş ölçek=%s göğüs ölçek=%s eylem=%s cur=%s fs=%s id=%s" % [t, str(bad.slice(0, 8)), str(hs), str(cs), pl.combat.action, pl.model.current, str(pl.model.overlay.weights.get("fstance", 0.0)), pl.model.overlay.fstance_id])
				if not bad_seen:
					bad_seen = true
					cam.global_position = pl.global_position + Vector3(2.5, 1.6, 2.5)
					cam.look_at(pl.global_position + Vector3.UP)
					cam.current = true
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/ci_bad.png")
					cam.current = false
	print("CI bitti bozuk görüldü=%s" % str(bad_seen))
	cam.global_position = pl.global_position + Vector3(2.5, 1.6, 2.5)
	cam.look_at(pl.global_position + Vector3.UP)
	cam.current = true
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/ci_end.png")
	get_tree().quit()
