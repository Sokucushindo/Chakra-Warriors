extends Node
## KCM + pelerin görünüş (oyunda, yakın): Modlar: sekme, B tuşu (dokun aç / basılı kapat), yuva taşıma, Kyūbi Chakra Modu, Kurama Bağ Modu, Baryon sonu (Kurama ölür), NPC mod jutsusu.
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout
func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("../_tmp/modes_%s.jpg" % n, 0.85)
func _b(hold: bool) -> void:
	var ev := InputEventAction.new()
	ev.action = "gates"
	ev.pressed = true
	Input.parse_input_event(ev)
	await _w(0.6 if hold else 0.1)
	var ev2 := InputEventAction.new()
	ev2.action = "gates"
	ev2.pressed = false
	Input.parse_input_event(ev2)
	await _w(0.4)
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
	var M = LazyFx.g("Modes")
	print("KB has_beast=%s has_sage=%s" % [InputMap.has_action("beast"), InputMap.has_action("sage")])
	TailedBeasts.make_jinchuriki("gyuki", true)
	await _w(0.5)
	TailedBeasts.beasts()["gyuki"]["unbound"] = true
	TailedBeasts.beasts()["gyuki"]["trust"] = 100.0
	pl.max_chakra = 600.0
	pl.chakra = 600.0
	var cl = pl.combat.modes.cloak
	M.select("cloak")
	await _b(false)
	await _w(0.6)
	var l1: int = cl.level
	await _b(false)
	await _w(0.6)
	print("KB cloak tap1=%d tap2=%d" % [l1, cl.level])
	await _b(true)
	await _w(0.6)
	print("KB hold close level=%d" % cl.level)
	M.select("biju_chakra")
	await _b(false)
	await _w(0.6)
	var t1: int = LazyFx.g("BijuModes").tier
	await _b(false)
	await _w(0.6)
	print("KB biju tap1=%d tap2=%d" % [t1, LazyFx.g("BijuModes").tier])
	await _b(true)
	await _w(0.6)
	print("KB biju hold tier=%d any_on=%s" % [LazyFx.g("BijuModes").tier, M.any_on()])
	var ev := InputEventAction.new()
	ev.action = "gates"
	ev.pressed = true
	Input.parse_input_event(ev)
	await _w(1.3)
	var ev2 := InputEventAction.new()
	ev2.action = "gates"
	ev2.pressed = false
	Input.parse_input_event(ev2)
	await _w(3.0)
	print("KB hold closed -> mind=%s" % (TailedBeasts.mind != null))
	Game.profile = {}
	get_tree().quit()
