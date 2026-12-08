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
	pl.yaw += 180.0
	for bid in (OS.get_environment("BIDS") if OS.get_environment("BIDS") != "" else "gyuki,kurama").split(","):
		TailedBeasts.make_jinchuriki(bid, true)
		await _w(0.5)
		TailedBeasts.beasts()[bid]["unbound"] = true
		TailedBeasts.beasts()[bid]["trust"] = 100.0
		pl.max_chakra = 900.0
		pl.chakra = 900.0
		M.select("kurama_link" if bid == "kurama" else "biju_link")
		await _b(false)
		await _w(1.0)
		await _b(false)
		await _w(4.0)
		print("AV %s level=%d avatar_rig=%s" % [bid, pl.combat.modes.cloak.level, pl.combat.modes.cloak.rig != null])
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("../_tmp/av_%s.jpg" % bid, 0.85)
		await _b(true)
		await _w(2.0)
		TailedBeasts.extract_from_player()
		await _w(0.5)
	Game.profile = {}
	get_tree().quit()
