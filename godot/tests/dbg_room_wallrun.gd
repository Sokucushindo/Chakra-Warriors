extends Node
## Odada duvara yürüyünce duvar koşusu / tırmanış odanın dışına (gökteki çatıya) taşıyor mu (Discord 2026-12-13)
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	for w in 40:
		await get_tree().create_timer(0.5).timeout
		if Interiors.inst.inside != "" and not Interiors.inst.busy and w > 6:
			break
	Hud.close_dialog()
	var pl = Game.player
	print("RW oda=", Interiors.inst.inside, " y0=", pl.global_position.y)
	for yaw in [0.0, 90.0, 180.0, 270.0]:
		pl.yaw = yaw
		var y0: float = pl.global_position.y
		var ymax := y0
		Input.action_press("forward")
		for k in 240:
			await get_tree().physics_frame
			ymax = maxf(ymax, pl.global_position.y)
		Input.action_release("forward")
		await get_tree().create_timer(0.5).timeout
		print("RW yaw=%d y0=%.2f ymax=%.2f son=%.2f duvar=%s oda=%s" % [yaw, y0, ymax, pl.global_position.y, pl.wall_n != Vector3.ZERO, Interiors.inst._in_room(pl.global_position, 1.5)])
	get_tree().quit()
