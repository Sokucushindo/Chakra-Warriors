extends Node
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "uchiha", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.3, 0.35, 0.28), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	await _w(3.0)
	Hud.close_dialog()
	var cr = null
	for t in 30:
		for n in get_tree().get_nodes_in_group("talkers"):
			if n is ClanResident and n.look.get("age", "adult") != "child":
				cr = n
				break
		if cr:
			break
		main.player.respawn(main.player.global_position + Vector3(60, 0, 30))
		await _w(1.0)
	print("CL bulundu=", cr != null, " klan=", cr.clan if cr else "")
	if cr:
		Game.profile["clan"] = cr.clan
	if cr:
		cr._lesson()
		await _w(1.0)
		print("CL ders1 tamam")
		Game.profile["flags"]["clan_lesson_t"] = 0.0
		cr._lesson()
		await _w(1.0)
		print("CL ders2 tamam")
		main.player.global_position = cr.global_position + Vector3(1.2, 0, 0)
		cr.set_physics_process(false)
		await _w(0.2)
		print("CL canli_secilir=", Hud._near_talker(main.player) == cr)
		cr.set_meta("corpse", true)
		print("CL ceset_secilir=", Hud._near_talker(main.player) == cr)
	get_tree().quit()
