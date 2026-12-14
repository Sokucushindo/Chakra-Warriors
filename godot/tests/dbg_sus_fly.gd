extends Node
## Discord 2026-12-14: tam Susanoo ile uçarken kullanıcının bedeni Susanoo'nun dışında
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
	var pl = main.player
	var pr = Game.profile
	Gear.grant(pr, "goz_ems", "sag_goz", null, null, {"lvl": 3, "origin": "dogustan"})
	Gear.grant(pr, "goz_ems", "sol_goz", null, null, {"lvl": 3, "origin": "dogustan"})
	Gear.apply_look(pr)
	pl.rebuild_model()
	pl.chakra = 9999999
	pl.max_chakra = 9999999
	Susanoo.config(pr)["mastery"] = 99999.0
	Susanoo.config(pr)["tier_pref"] = 5
	await _w(2.5)
	Hud.show_game_hud(false)
	var eyes = pl.combat.modes.eyes
	eyes.toggle()
	await _w(0.4)
	eyes._start_susanoo()
	await _w(2.0)
	pl.global_position += Vector3.UP * 30.0
	pl.velocity = Vector3.ZERO
	pl.grounded = false
	pl.start_flight("susanoo", pl.get_meta("wing_flight", {"speed": 24.0, "lift": 13.0, "drain": 0.0, "name": "Susanoo kanatları"}))
	var f: Vector3 = pl.face_dir()
	var cam0 = Camera3D.new()
	main.add_child(cam0)
	cam0.current = true
	for i in 150:
		pl.velocity = Vector3(f.x, 0, f.z) * 30.0
		await get_tree().process_frame
	Hud.close_dialog()
	var sd0 = f.cross(Vector3.UP)
	var seat: Vector3 = pl.model.global_position
	print("SF ucusta=%s tier=%d lift=%.1f off=%s govde_egim=%.2f" % [str(pl.is_flying()), int(eyes.susanoo_node.tier), pl.model_lift, str(pl.model_seat_off), eyes.susanoo_node.body.rotation.x])
	cam0.global_position = seat + sd0 * 150.0 + Vector3.UP * 5.0
	cam0.look_at(seat, Vector3.UP)
	Hud.close_dialog()
	await _w(0.3)
	await main.shot("sus_fly_side")
	cam0.global_position = seat - f * 90.0 + Vector3.UP * 30.0
	cam0.look_at(seat, Vector3.UP)
	Hud.close_dialog()
	await _w(0.3)
	await main.shot("sus_fly_back")
	get_tree().quit()
