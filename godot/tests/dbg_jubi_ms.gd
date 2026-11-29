extends Node
## On Kuyruk: Rinnegan + dokuz canavar yalnız Mangekyō kuchiyose bağlı (mühür kabı boş) → diriltilebiliyor mu
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "uchiha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "village": "konoha", "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	var pl = main.player
	print("JMS önce: dirilir mi=", WorldJubi.can_revive())
	Gear.grant(Game.profile, "goz_rinnegan", "sag_goz", null, null, {"lvl": 3, "origin": "uyanis"})
	Game.profile["beast_ms"] = WorldJubi.NINE.duplicate()
	print("JMS Rinnegan=", Progress.has_eye("rinnegan"), " toplanan=", WorldJubi.gathered().size(), " dirilir mi=", WorldJubi.can_revive())
	var it = {"pos": pl.global_position + Vector3(0, 0, -40), "radius": 60.0, "kind": "jubi_revive"}
	WorldJubi.player_revive(it)
	await _w(3.0)
	print("JMS sonra: aşama=", WorldJubi.stage(), " On Kuyruk=", is_instance_valid(WorldJubi.actor), " emrinde=", WorldJubi.actor.ally_owner == pl if is_instance_valid(WorldJubi.actor) else false, " kuchiyose listesi=", (Game.profile.get("beast_ms", []) as Array).size())
	var a = WorldJubi.actor
	print("JMS form teknik öğrenildi=", "jubi_keitai_henka" in Game.profile["learned"], " başta form=", a.phase)
	pl.chakra = pl.max_chakra
	WorldJubi.form_up(pl)
	await _w(2.0)
	print("JMS 1. büyüme form=", a.phase, " ölçek=", snappedf(a.rig.scale.x, 0.01), " chakra=", snappedf(pl.chakra, 1))
	WorldJubi.form_up(pl)
	await _w(2.0)
	print("JMS 2. büyüme form=", a.phase, " ölçek=", snappedf(a.rig.scale.x, 0.01), " chakra=", snappedf(pl.chakra, 1))
	pl.chakra = 1.0
	await _w(2.0)
	print("JMS chakra bitince form=", a.phase, " ölçek=", snappedf(a.rig.scale.x, 0.01))
	pl.chakra = pl.max_chakra
	for i in 10:
		a = WorldJubi.actor
		if a != null and is_instance_valid(a):
			break
		await _w(0.5)
	print("JMS On Kuyruk yeniden sahnede=", a != null and is_instance_valid(a))
	if a == null or not is_instance_valid(a):
		get_tree().quit()
		return
	WorldJubi.form_up(pl)
	WorldJubi.form_up(pl)
	await _w(2.0)
	print("JMS binmeden önce form=", a.phase)
	pl.global_position = a.global_position + Vector3(6, 0, 6)
	await _w(0.5)
	var ok = TailedBeasts.ride_toggle(pl)
	await _w(2.5)
	var nj := 0
	for b in get_tree().get_nodes_in_group("tailed_beasts"):
		if b.id == "jubi" and not b.dead:
			nj += 1
	print("JMS binerken sahnedeki On Kuyruk sayısı=", nj)
	var cl = pl.combat.modes.cloak if pl.combat and pl.combat.modes else null
	print("JMS biniş=", ok, " ride_id=", cl.ride_id if cl else "yok", " oyuncu yerden yükseklik=", snappedf(pl.global_position.y - Game.ground_height(pl.global_position.x, pl.global_position.z), 0.1))
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.current = true
	cam.fov = 45
	var hp: Vector3 = pl.model.global_position if pl.model else pl.global_position
	cam.global_position = hp + Vector3(14, 6, 14)
	cam.look_at(hp)
	await _w(0.3)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/jubi_ride_0.png")
	cam.global_position = hp + Vector3(170, 30, 170)
	cam.look_at(hp - Vector3.UP * 30)
	await _w(0.3)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/jubi_ride_1.png")
	pl.chakra = pl.max_chakra
	pl.combat.modes.cloak.ride_end()
	await _w(2.0)
	var a2 = WorldJubi.actor
	print("JMS inince: kayıtlı On Kuyruk=", a2 != null and is_instance_valid(a2), " form=", a2.phase if a2 != null and is_instance_valid(a2) else -1, " ölçek=", snappedf(a2.rig.scale.x, 0.01) if a2 != null and is_instance_valid(a2) else -1.0)
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
