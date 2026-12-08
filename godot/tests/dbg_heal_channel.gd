extends Node
## On Kuyruk (ve BID ile başka canavar) chakra modları: her kademe önden / arkadan / yandan + koşarken yandan (pelerin, kuyruk)
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout
func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("../_tmp/jm_%s.jpg" % n, 0.85)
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
	pl.max_chakra = 300.0
	pl.chakra = 300.0
	if not Game.profile.has("jutsu"):
		Game.profile["jutsu"] = []
	var slots: Array = Game.profile.get("slots", [])
	while slots.size() < 9:
		slots.append("")
	slots[0] = "shousen"
	Game.profile["slots"] = slots
	if not Game.profile.has("mastery"):
		Game.profile["mastery"] = {}
	Game.profile["mastery"]["iryo"] = 20.0
	pl.hp = pl.max_hp * 0.3
	var ev := InputEventAction.new()
	ev.action = "slot1"
	ev.pressed = true
	Input.action_press("slot1")
	pl.combat.begin_cast("shousen")
	print("HC action=%s msg=%s" % [str(pl.combat.action), Hud.msg_lbl.text])
	await _w(0.2)
	var h0: float = pl.hp
	var c0: float = pl.chakra
	await _w(2.0)
	print("HC 2sn basili: can %.0f -> %.0f / %.0f  chakra %.0f -> %.0f  kanal=%d" % [h0, pl.hp, pl.max_hp, c0, pl.chakra, get_tree().get_nodes_in_group("heal_channel").size()])
	pl.take_hit({"dmg": 3.0, "knock": 0.0, "kind": "light"})
	await _w(0.2)
	print("HC hasar sonrasi: kanal=%d cd=%.1f" % [get_tree().get_nodes_in_group("heal_channel").size(), float(pl.combat.cooldowns.get("shousen", 0.0))])
	Input.action_release("slot1")
	var e: Enemy = ClanWorld.spawn_enemy("none", 20, pl.global_position + Vector3(0, 0, 200))
	e.set_physics_process(false)
	await _w(0.3)
	e.hp = e.max_hp * 0.4
	var eh: float = e.hp
	var ec: float = e.chakra
	Jutsu.execute(e, "shousen", null)
	await _w(2.0)
	print("HC npc: can %.0f -> %.0f / %.0f chakra %.0f -> %.0f kanal=%d" % [eh, e.hp, e.max_hp, ec, e.chakra, get_tree().get_nodes_in_group("heal_channel").size()])
	Game.delete_slot(95); Game.profile = {}
	get_tree().quit()
