extends Node
## Kusa uzun çimende saklanma: çimen noktası bul, düşman 15 m'den kaybediyor mu, 5 m'de görüyor mu; görüntüde çimen var mı
var main: Node


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "kusa", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.3, 0.35, 0.28), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	await _w(4.0)
	Hud.close_dialog()
	Cheats.set_on("god", true)
	var pl = main.player
	var v: Dictionary = Game.village("kusa")
	var c := Vector3(float(v["x"]), 0, -float(v["y"]))
	var spot = null
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for k in 4000:
		var a := rng.randf() * TAU
		var r := rng.randf_range(80.0, 400.0)
		var q := c + Vector3(cos(a) * r, 0, sin(a) * r)
		q.y = Game.ground_height(q.x, q.z)
		if Combat.tall_grass_at(q) and Combat.tall_grass_at(q + Vector3(2, 0, 0)) and Combat.tall_grass_at(q - Vector3(2, 0, 0)):
			spot = q
			break
	print("GH nokta=", spot)
	if spot == null:
		get_tree().quit()
		return
	pl.global_position = spot + Vector3.UP * 0.2
	await _w(1.0)
	var a2: Dictionary = Enemy.archetype("rogue", 0)
	a2["respawn"] = false
	var e := Enemy.new()
	e.setup(a2)
	get_tree().current_scene.add_child(e)
	var ep: Vector3 = spot + Vector3(15, 0, 0)
	ep.y = Game.ground_height(ep.x, ep.z) + 0.3
	e.global_position = ep
	e.attack_cd = 999.0
	e.target = pl
	await _w(1.5)
	print("GH 15m: gizli=%s hedef_tutuyor=%s buff=%s" % [Combat.hidden_from(e, pl), e.target == pl, Buffs.has("cimen_gizli")])
	e.global_position = pl.global_position + Vector3(4.5, 0.3, 0)
	await _w(0.3)
	print("GH 4.5m: gizli=%s" % Combat.hidden_from(e, pl))
	e.global_position = ep
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.fov = 55
	cam.current = true
	cam.global_position = spot + Vector3(-5, 2.0, 3)
	cam.look_at(spot + Vector3.UP * 0.8)
	await _w(0.5)
	await main.shot("gh_cimen")
	get_tree().quit()
