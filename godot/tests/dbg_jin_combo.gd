extends Node
## Mod açıkken düz vuruş kombosu modun tarzına döner mi (oyuncu + NPC): pelerin -> canavar tarzı, Kapılar -> Gōken, kapalı -> temel
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout
func _atk(n := 4) -> void:
	for i in n:
		var ev := InputEventAction.new()
		ev.action = "attack"
		ev.pressed = true
		Input.parse_input_event(ev)
		await _w(0.08)
		var ev2 := InputEventAction.new()
		ev2.action = "attack"
		ev2.pressed = false
		Input.parse_input_event(ev2)
		await _w(0.25)
func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("../_tmp/jcombo_%s.jpg" % n, 0.85)
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 95, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.9, 0.75, 0.2), "top": Color(0.9, 0.45, 0.1), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.4, 0.9)}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	for i in 10:
		if Interiors.inst.inside == "" and not Interiors.inst.busy:
			break
		if Interiors.inst.inside != "" and not Interiors.inst.busy:
			Interiors.inst.exit()
		await _w(1.5)
	var pl = main.player
	var pc = pl.combat
	for bid in ["kurama"]:
		TailedBeasts.make_jinchuriki(bid, true)
		await _w(0.5)
		pc.modes.cloak.set_level(2)
		await _w(0.6)
		pc._combo_base(0)
		var n0 := get_tree().get_nodes_in_group("fighters").size()
		pl.yaw = 200.0
		var cnt := [0]
		await _atk(4)
		print("JC %s 4 vurustan sonra action='%s' step=%s lock=%.2f" % [bid, str(pc.action), str(pc.get("step")), pl.input_locked])
		await _w(0.15)
		await _shot(bid + "_4")
		for q in 20:
			await _atk(1)
			if int(pc.get("step")) >= 5:
				break
		print("JC son step=%s" % str(pc.get("step")))
		await _w(0.55)
		await _shot(bid + "_6")
		print("JC %s stil='%s' savasci once=%d sonra=%d" % [bid, pc.style_id, n0, get_tree().get_nodes_in_group("fighters").size()])
		pc.modes.cloak.set_level(0)
		await _w(0.6)
		TailedBeasts.extract_from_player()
		await _w(0.3)
	Game.profile = {}
	get_tree().quit()
