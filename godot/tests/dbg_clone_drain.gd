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
	var cls := []
	for k in 3:
		var cl = ShadowClone.new()
		cl.team = pl.team
		cl.look = pl.model.look.duplicate()
		get_tree().current_scene.add_child(cl)
		cl.global_position = pl.global_position + Vector3(k * 1.5 - 1.5, 0, 2.0)
		cls.append(cl)
	var e: Enemy = ClanWorld.spawn_enemy("none", 20, pl.global_position + Vector3(0, 0, 200))
	e.set_physics_process(false)
	await _w(0.3)
	var ec = ShadowClone.new()
	ec.team = e.team
	get_tree().current_scene.add_child(ec)
	ec.global_position = e.global_position + Vector3(2, 0, 0)
	var e0: float = e.chakra
	for z in 10:
		await _w(0.5)
		print("CLT %.1f canli=%d pc=%.1f" % [z * 0.5, cls.filter(func(c): return is_instance_valid(c) and not c.dead).size(), pl.chakra])
	print("CL 5sn: oyuncu chakra 300 -> %.1f, sahip=%s, canli=%d | npc chakra %.1f -> %.1f sahip_npc=%s" % [pl.chakra, str(is_instance_valid(cls[0]) and cls[0].owner_f == pl), cls.filter(func(c): return is_instance_valid(c) and not c.dead).size(), e0, e.chakra, str(ec.owner_f == e)])
	pl.chakra = 300.0
	await _w(18.0)
	print("CL 23sn: canli=%d chakra=%.1f" % [cls.filter(func(c): return is_instance_valid(c) and not c.dead).size(), pl.chakra])
	cls[0].take_hit({"dmg": 1.0})
	await _w(0.2)
	print("CL vurulunca: canli=%d" % cls.filter(func(c): return is_instance_valid(c) and not c.dead).size())
	pl.chakra = 2.0
	await _w(1.0)
	print("CL chakra bitince: canli=%d chakra=%.1f" % [cls.filter(func(c): return is_instance_valid(c) and not c.dead).size(), pl.chakra])
	Game.delete_slot(95); Game.profile = {}
	get_tree().quit()
