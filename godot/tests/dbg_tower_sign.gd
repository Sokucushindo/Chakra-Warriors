extends Node
## Hokage kulesi girişi: "受付" tabelası tezgâhta mı, merdiven boş mu (Discord konoha.PNG)
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 94, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	var pl = main.player
	for k in 5:
		if Interiors.inst.inside == "" and pl.global_position.y < 500.0:
			break
		Interiors.inst.exit()
		await _w(2.5)
	var doors = Interact.items.filter(func(it): return String(it.get("kind", "")) == "enter" and String(it.get("room", "")) == "hokage" and String(it.get("vid", "konoha")) == "konoha")
	if doors.is_empty():
		doors = Interact.items.filter(func(it): return String(it.get("room", "")) == "hokage")
	print("TS kapı=", doors.size(), " iç=", Interiors.inst.inside, " busy=", Interiors.inst.busy)
	for k in 8:
		if Interiors.inst.inside == "" and not Interiors.inst.busy:
			break
		if not Interiors.inst.busy:
			Interiors.inst.exit()
		await _w(2.0)
	print("TS sonra iç=", Interiors.inst.inside)
	pl.global_position = doors[0]["pos"] + Vector3.UP * 0.3
	await _w(0.5)
	Interiors.inst.enter(doors[0])
	await _w(3.5)
	print("TS girilen=", Interiors.inst.inside)
	Hud.show_game_hud(false)
	var I = Interiors.inst
	var cam := Camera3D.new()
	main.add_child(cam)
	cam.fov = 60
	cam.current = true
	var shots := [[I.L(-2.0, 2.6, 4.0), I.L(-7.5, 1.0, 8.5)], [I.L(-4.0, 3.2, 1.5), I.L(-9.0, 1.5, 7.0)]]
	var i := 0
	for s in shots:
		cam.global_position = s[0]
		cam.look_at(s[1], Vector3.UP)
		await _w(1.2)
		get_viewport().get_texture().get_image().save_jpg("../_tmp/tower_%d.jpg" % i, 0.85)
		i += 1
	Game.delete_slot(94); Game.profile = {}
	get_tree().quit()
