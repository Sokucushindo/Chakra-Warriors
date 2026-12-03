extends Node
## Gokuraku no Hako: Satori uzaktaki düşmanı kapıp kutuya atıyor mu (konum + taraf + görüntü)
var main: Node


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	Hud.close_dialog()
	Hud.show_game_hud(false)
	Combat.quiet = true
	var pl = main.player
	Cheats.set_on("god", true)
	pl.max_chakra = 99999.0; pl.chakra = 99999.0
	var at = Missions.open_ground(pl.global_position + Vector3(0, 0, -600.0), 60.0)
	pl.respawn(at)
	pl.facing = 0.0
	await _w(1.0)
	var fw: Vector3 = pl.face_dir()
	var a: Dictionary = Enemy.archetype("rogue", 0)
	a["respawn"] = false
	var e := Enemy.new()
	e.setup(a)
	get_tree().current_scene.add_child(e)
	var bx: Vector3 = pl.global_position + fw * 11.0
	e.global_position = bx + fw.cross(Vector3.UP) * 18.0 + Vector3.UP * 0.3
	e.attack_cd = 999.0
	e.max_hp = 99999.0; e.hp = 99999.0
	Jutsu.execute(pl, "gokuraku_no_hako", e)
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.fov = 60
	cam.current = true
	cam.global_position = bx + fw.cross(Vector3.UP) * 9.0 - fw * 26.0 + Vector3.UP * 12.0
	cam.look_at(bx + fw.cross(Vector3.UP) * 9.0 + Vector3.UP * 4.0)
	var t0 := Time.get_ticks_msec()
	var marks := [1.6, 2.0, 2.3, 2.6, 3.0]
	for m in marks:
		while (Time.get_ticks_msec() - t0) / 1000.0 < m:
			await get_tree().process_frame
		print("SG t=%.1f dusman_kutuya=%.1f gorunur=%s takim=%s" % [m, e.global_position.distance_to(bx), e.visible, e.team])
		await main.shot("sg_%02d" % int(m * 10))
	await _w(2.5)
	print("SG son: takim=%s gorunur=%s" % [e.team, e.visible])
	get_tree().quit()
