extends Node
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
	if Interiors.inst.inside != "":
		Interiors.inst.exit()
		await _w(2.0)
	var pl = main.player
	await _w(3.0)
	for k in 5:
		if Interiors.inst.inside == "" and pl.global_position.y < 500.0:
			break
		Interiors.inst.exit()
		await _w(2.5)
	print("WALK iç=", Interiors.inst.inside, " y=", pl.global_position.y)
	pl.global_position = Vector3(-530, 9, 200)
	await _w(4.0)
	Hud.show_game_hud(false)
	var cam := Camera3D.new()
	cam.fov = 60.0
	add_child(cam)
	cam.current = true
	var shots := [[Vector3(-545, 12, 215), Vector3(-520, 8, 185)], [Vector3(-512, 9.6, 195), Vector3(-516, 8.3, 187)], [Vector3(-470, 11, 200), Vector3(-505, 8, 186)]]
	var i := 0
	for s in shots:
		cam.global_position = s[0]
		cam.look_at(s[1], Vector3.UP)
		await _w(1.5)
		get_viewport().get_texture().get_image().save_jpg("../_tmp/plaza_%d.jpg" % i, 0.85)
		i += 1
	# yürüme denemesi: çimden meydana / kaideye doğru koş
	for st in [[Vector3(-520, 8.6, 198), Vector3(0, 0, -1)], [Vector3(-500, 8.6, 200), Vector3(0, 0, -1)], [Vector3(-480, 8.6, 198), Vector3(0, 0, -1)]]:
		pl.global_position = st[0]
		pl.velocity = Vector3.ZERO
		await _w(1.0)
		var p0: Vector3 = pl.global_position
		for f in 220:
			pl.velocity.x = st[1].x * 8.0
			pl.velocity.z = st[1].z * 8.0
			await get_tree().physics_frame
		print("WALK baş=%s son=%s yol=%.1f m (beklenen ~16, kaide içi z<186)" % [p0, pl.global_position, (pl.global_position - p0).length()])
	Game.delete_slot(94); Game.profile = {}
	get_tree().quit()
