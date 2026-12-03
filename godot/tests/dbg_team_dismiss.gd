extends Node
## Köyde saldırı -> muhafızlar yardıma gelir; düşman boşta kalınca dağılırlar mı; Takımı gönder hepsini yollar mı (TD satırları)
var main: Node
func _mates() -> int:
	var n := 0
	for f in get_tree().get_nodes_in_group("fighters"):
		if is_instance_valid(f) and f.get_meta("teammate", false) == true and not f.is_dead():
			n += 1
	return n
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "kusa", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await get_tree().create_timer(4.0).timeout
	Hud.close_dialog()
	var pl = main.player
	pl.max_hp = 1e9; pl.hp = 1e9
	var e = Enemy.new()
	e.setup(Enemy.archetype("rogue", 0))
	e.max_hp = 1e9; e.hp = 1e9
	get_tree().current_scene.add_child(e)
	e.global_position = pl.global_position + pl.face_dir() * 10.0
	e.home = e.global_position
	e.target = pl
	await get_tree().create_timer(6.0).timeout
	print("TD saldiri: takim=%d" % _mates())
	e.set_physics_process(false)
	e.state = "idle"
	e.target = pl
	await get_tree().create_timer(9.0).timeout
	print("TD dusman bosta (hedef hala sen): takim=%d" % _mates())
	e.set_physics_process(true)
	e.state = "chase"
	await get_tree().create_timer(5.0).timeout
	print("TD yeniden saldiri: takim=%d" % _mates())
	var n = Kage.dismiss_team()
	await get_tree().create_timer(1.0).timeout
	e.state = "chase"
	await get_tree().create_timer(4.0).timeout
	print("TD gonder: giden=%d takim=%d (60 sn yeniden gelmez)" % [n, _mates()])
	get_tree().quit()
