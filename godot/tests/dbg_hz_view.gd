extends Node
## Hōzuki-jō görünüş: kıyı hizası (su zemine oturuyor mu), kapı (kapalı mı), kuşbakışı, köprü altı
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	while main.loading != null:
		await get_tree().process_frame
	Hud.close_dialog()
	Hud.show_game_hud(false)
	WorldDay.auto = false
	Game.world.env.time_of_day = 0.42
	var HC = LazyFx.g("HozukiCastle")
	var cp: Vector3 = HC.pos()
	var pl = main.player
	pl.respawn(cp + Vector3(0, Game.ground_height(cp.x, cp.z + 200) - cp.y, 200))
	await get_tree().create_timer(6.0).timeout
	print("HZ su=%.1f merkez zemin=%.1f kiyi zemin (R+6)=%.1f kapi acik=%s" % [Game.hozuki_water, cp.y, Game.terrain_height(cp.x + HC.LAKE_R + 6.0, cp.z), HC._gate_open])
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.current = true
	cam.fov = 60
	var shots = [
		["kiyi", cp + Vector3(70, 0, 80), cp + Vector3(0, 10, 0), 1.6],
		["kapi", HC.gate_pos() + Vector3(0, 4, 40), HC.gate_pos() + Vector3(0, 4, 0), 0.0],
		["kus", cp + Vector3(160, 120, 160), cp + Vector3(0, 15, 0), 0.0],
		["kopru_alti", cp + Vector3(25, 0, 75), cp + Vector3(0, 8, 60), 1.0],
		["kaynak_aci", cp + Vector3(-60, 0, 210), cp + Vector3(0, 30, 0), 2.0],
	]
	for s in shots:
		var p: Vector3 = s[1]
		if float(s[3]) > 0.0:
			p.y = Game.ground_height(p.x, p.z) + float(s[3])
		cam.global_position = p
		cam.look_at(s[2], Vector3.UP)
		await get_tree().create_timer(0.4).timeout
		await main.shot("hzv_" + s[0])
	get_tree().quit()
