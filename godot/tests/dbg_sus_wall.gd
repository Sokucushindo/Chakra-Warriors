extends Node
## Susanoo duvarda (2026-12-05 oyuncu: "duvarda yürürken Susanoo yatay kalıyor"): önüne katı duvar, duvara yapış, yukarı yürü;
## SW satırı: Susanoo'nun yukarı ekseni ile duvar normali açısı; sw_*.png yandan / arkadan
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "uchiha", "element": "katon", "hair_style": "dağınık", "hair": Color(0.08, 0.08, 0.1), "top": Color(0.15, 0.2, 0.33), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.1, 0.1, 0.1), "age": "adult"}
	main._start_new_game()
	await _w(9.0)
	Hud.close_dialog()
	if Interiors.inst.inside != "":
		Interiors.inst.exit()
		await _w(3.0)
	print("SW ic=%s" % Interiors.inst.inside)
	var pl = main.player
	var pr = Game.profile
	Gear.grant(pr, "goz_ems", "sag_goz", null, null, {"lvl": 3, "origin": "dogustan"})
	Gear.grant(pr, "goz_ems", "sol_goz", null, null, {"lvl": 3, "origin": "dogustan"})
	Gear.apply_look(pr)
	pl.rebuild_model()
	pl.chakra = 9999999
	pl.max_chakra = 9999999
	Susanoo.config(pr)["mastery"] = 99999.0
	Susanoo.config(pr)["tier_pref"] = int(OS.get_environment("TIER")) if OS.get_environment("TIER") != "" else 2
	await _w(2.5)
	Hud.show_game_hud(false)
	var f: Vector3 = pl.face_dir()
	var wall := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(30, 60, 2)
	cs.shape = bx
	wall.add_child(cs)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = bx.size
	mi.mesh = bm
	wall.add_child(mi)
	main.add_child(wall)
	wall.global_position = pl.global_position + f * 1.5 + Vector3.UP * 29.0
	wall.look_at(wall.global_position + f, Vector3.UP)
	var eyes = pl.combat.modes.eyes
	eyes.toggle()
	await _w(0.4)
	eyes._start_susanoo()
	await _w(1.5)
	var cam0 = Camera3D.new()
	main.add_child(cam0)
	cam0.current = true
	var sd0 = f.cross(Vector3.UP)
	cam0.global_position = pl.global_position + sd0 * 11.0 + Vector3.UP * 3.0
	cam0.look_at(pl.global_position + Vector3.UP * 2.0, Vector3.UP)
	await _w(0.3)
	await main.shot("sw_ground")
	var sn0: Node3D = eyes.susanoo_node
	print("SW yerde sus_pos-model_pos=%s body_pos=%s" % [str((sn0.global_position - pl.model.global_position).snapped(Vector3.ONE * 0.01)), str(sn0.body.position.snapped(Vector3.ONE * 0.01))])
	pl._enter_wall(-f, false)
	Input.action_press("forward")
	for q in 5:
		await _w(0.2)
		print("SWt %d wall=%s y=%.1f" % [q, str(pl.wall_n), pl.global_position.y])
	Input.action_release("forward")
	await _w(0.3)
	var sn: Node3D = eyes.susanoo_node
	print("SW wall=%s sus_up=%s aci=%.1f model_up=%s" % [str(pl.wall_n), str(sn.global_transform.basis.y.normalized().snapped(Vector3.ONE * 0.01)), rad_to_deg(sn.global_transform.basis.y.normalized().angle_to(pl.wall_n)), str(pl.model.global_transform.basis.y.normalized().snapped(Vector3.ONE * 0.01))])
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.current = true
	var sd = f.cross(Vector3.UP)
	var c = pl.model.global_position
	var k := 0
	print("SW duvarda sus_pos-model_pos=%s body_pos=%s" % [str((sn.global_position - pl.model.global_position).snapped(Vector3.ONE * 0.01)), str(sn.body.position.snapped(Vector3.ONE * 0.01))])
	for o in [sd * 11.0 - f * 2.0, sd * 7.0 - f * 6.0]:
		cam.global_position = c + o
		cam.look_at(c, Vector3.UP)
		await _w(0.3)
		await main.shot("sw_%d" % k)
		k += 1
	get_tree().quit()
