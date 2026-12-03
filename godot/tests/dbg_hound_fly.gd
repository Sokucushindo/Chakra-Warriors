extends Node
## Bekçi köpeği saldırırken uçuyor mu: kök yüksekliği (zemine göre), havada mı, saldırı anı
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
	Combat.quiet = true
	var pl = main.player
	Cheats.set_on("god", true)
	pl.max_chakra = 99999.0; pl.chakra = 99999.0
	var at = Missions.open_ground(pl.global_position + Vector3(0, 0, -600.0), 60.0)
	pl.respawn(at)
	await _w(1.0)
	var a: Dictionary = Enemy.archetype("rogue", 0)
	a["respawn"] = false
	var e := Enemy.new()
	e.setup(a)
	get_tree().current_scene.add_child(e)
	e.global_position = pl.global_position + pl.face_dir() * 14.0 + Vector3.UP * 0.3
	e.max_hp = 999999.0; e.hp = 999999.0
	Jutsu.execute(pl, "kuchiyose_sototo_kaenken", e)
	await _w(1.0)
	var hd = null
	for s in get_tree().get_nodes_in_group("summons"):
		if String(s.def.get("model", "")) == "hozuki_hound":
			hd = s
	var mx := 0.0
	var root: Node3D = hd.parts["root"]
	for i in 120:
		await _w(0.05)
		if not is_instance_valid(hd):
			break
		var g: float = Game.jutsu_floor_at(hd.global_position).y
		var dy: float = hd.global_position.y - g
		var ry: float = (root.global_transform * Vector3(0, 0, 2.0)).y - g
		mx = maxf(mx, dy)
		if i % 4 == 0 or dy > 0.5:
			print("HF t=%.2f govde_yer=%.2f kok_rotx=%.2f kok_y=%.2f atak=%.2f hedefe=%.1f" % [i * 0.05, dy, root.rotation.x, root.position.y, hd.attack_anim_t, hd.global_position.distance_to(e.global_position)])
	print("HF en_yuksek=%.2f" % mx)
	get_tree().quit()
