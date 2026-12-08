extends Node
## Mod açıkken düz vuruş kombosu modun tarzına döner mi (oyuncu + NPC): pelerin -> canavar tarzı, Kapılar -> Gōken, kapalı -> temel
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout
func _atk() -> void:
	for i in 4:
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
	get_viewport().get_texture().get_image().save_jpg("../_tmp/mcombo_%s.jpg" % n, 0.85)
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
	var pc = pl.combat
	pc._combo_base(0)
	print("MC kapali stil='%s'" % pc.style_id)
	for bid in ["kurama", "gyuki", "matatabi"]:
		TailedBeasts.make_jinchuriki(bid, true)
		await _w(0.5)
		pc.modes.cloak.set_level(2)
		await _w(0.6)
		pc._combo_base(0)
		print("MC pelerin %s stil='%s' mod='%s'" % [bid, pc.style_id, M.player_style()])
		pl.yaw = 200.0
		await _atk()
		await _shot(bid)
		pc.modes.cloak.set_level(0)
		await _w(0.6)
		TailedBeasts.extract_from_player()
		await _w(0.3)
	pc.modes.next_gate()
	await _w(0.3)
	pc._combo_base(0)
	print("MC kapilar gate=%d stil='%s'" % [pc.modes.gates, pc.style_id])
	# NPC: en yakın düşman / kişi, pelerin seviyesi 2 -> canavar tarzı
	var e = null
	for f in get_tree().get_nodes_in_group("fighters"):
		if f is Enemy and is_instance_valid(f):
			e = f
			break
	if e:
		print("MC npc once='%s'" % e._keyed_id0())
		e.arch["beast"] = "son_goku"
		e.set_meta("jin_lvl", 2)
		print("MC npc pelerin='%s'" % e._keyed_id0())
		e.set_meta("jin_lvl", 0)
		e.arch.erase("beast")
		e.buffs["raiton_chakura_modo"] = 10.0
		print("MC npc raiton='%s'" % e._keyed_id0())
		e.buffs.erase("raiton_chakura_modo")
	else:
		print("MC npc yok")
	Game.profile = {}
	get_tree().quit()
