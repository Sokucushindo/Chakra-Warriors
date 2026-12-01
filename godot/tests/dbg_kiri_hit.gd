extends Node
## Kirigakure: sis atılır, düşman kaybeder; oyuncu sisin içinden vurur -> düşman hedefi geri alıyor mu
var main: Node


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "suiton", "village": "kiri", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	Hud.close_dialog()
	var pl = main.player
	Cheats.set_on("god", true)
	var at = Missions.open_ground(pl.global_position + Vector3(0, 0, 200.0), 40.0)
	pl.respawn(at)
	await _w(1.0)
	var a: Dictionary = Enemy.archetype("rogue", 0)
	a["respawn"] = false
	var e := Enemy.new()
	e.setup(a)
	get_tree().current_scene.add_child(e)
	e.global_position = at + Vector3(0, 0.2, -6)
	e.max_hp = 1e7; e.hp = 1e7
	e.target = pl
	await _w(1.0)
	print("KR once: hedef=%s" % (e.target == pl))
	LazyFx.g("SuitonFXA").kirigakure_no_jutsu(pl.get_node("Jutsu") if pl.has_node("Jutsu") else Jutsu, pl, null)
	await _w(1.0)
	print("KR sis: hedef=%s kor=%.1f" % [e.target == pl, e.blind_t])
	pl.global_position = e.global_position + Vector3(0, 0, 4.0)
	await _w(0.5)
	e.take_hit({"dmg": 50.0, "attacker": pl, "kind": "light"})
	var seen := 0.0
	for i in 20:
		await _w(0.1)
		if e.target == pl:
			seen += 0.1
	print("KR vurdu: 2 sn icinde hedefte=%.1f sn kor=%.1f" % [seen, e.blind_t])
	await _w(2.5)
	print("KR 4.5 sn sonra (vurmadan): hedef=%s" % (e.target == pl))
	get_tree().quit()
