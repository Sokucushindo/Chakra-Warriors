extends Node
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.3, 0.2, 0.12), "top": Color(0.2, 0.3, 0.6), "pants": Color(0.15, 0.15, 0.2), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.25, 0.25, 0.25), "age": "adult"}
	main._start_new_game()
	while main.loading != null:
		await get_tree().process_frame
	Hud.close_dialog()
	Hud.show_game_hud(false)
	var pl = main.player
	var v = Game.village("suna")
	pl.respawn(Game.from_map(Vector2(v["x"], v["y"] + float(v["r"]) + 500)))
	Game.profile["level"] = 40
	Game.profile["rank"] = 4
	Gear.grant(Game.profile, "chokuto", "sag")
	Game.profile["weapon_drawn"] = false
	Gear.apply_look(Game.profile)
	pl.rebuild_model()
	await get_tree().create_timer(3.0).timeout
	print("SAYA olcum (sirt z, kin z): ", pl.model.get_meta("dbg_lowback", []))
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.fov = 30
	cam.current = true
	var fd: Vector3 = pl.face_dir()
	var sd: Vector3 = fd.cross(Vector3.UP).normalized()
	var mid = pl.global_position + Vector3.UP * 0.95
	for vv in [["yan", -sd * 2.2 - fd * 0.3], ["arka", -fd * 2.4 + Vector3.UP * 0.3], ["ust", -fd * 1.2 + sd * 0.8 + Vector3.UP * 1.4], ["diger_yan", sd * 2.2 - fd * 0.3]]:
		cam.global_position = mid + vv[1]
		cam.look_at(mid)
		await get_tree().create_timer(0.15).timeout
		await main.shot("saya_" + vv[0])
	get_tree().quit()
