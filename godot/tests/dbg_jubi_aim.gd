extends Node
## On Kuyruk tam dönüşüm: kilitsiz atışlar nereye gidiyor (kamera düz / hafif yukarı / aşağı)
var main: Node
var pl: Player
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _process(_dt: float) -> void:
	if pl:
		pl.max_chakra = 9000.0
		pl.chakra = pl.max_chakra
		pl.hp = pl.max_hp
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "hair_style": "diken", "hair": Color(0.3, 0.2, 0.12), "top": Color(0.9, 0.45, 0.12), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.25, 0.45, 0.8)}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	pl = main.player
	var v = Game.village("suna")
	pl.respawn(Game.from_map(Vector2(v["x"], v["y"] + float(v["r"]) + 500)))
	await _w(4.0)
	var id = OS.get_environment("BID") if OS.get_environment("BID") != "" else "jubi"
	TailedBeasts.make_jinchuriki(id)
	TailedBeasts.beasts()[id]["trust"] = 100.0
	var cl: BeastCloak = pl.combat.modes.cloak
	cl.set_level(6)
	await _w(2.0)
	print("JA boy=", snappedf(cl.rig.height_m, 0.1), " ağız y=", snappedf(cl.rig.mouth_pos().y - pl.global_position.y, 0.1), " kamera y=", snappedf(pl.cam.global_position.y - pl.global_position.y, 0.1))
	var techs = LazyFx.g("BijuuArts").techs(id)
	for pitch in [0.0, 12.0, -10.0]:
		pl.pitch = pitch
		await _w(0.4)
		for k in cl.tech_cd.keys():
			cl.tech_cd[k] = 0.0
		var ar = pl.aim_ray()
		var before: Array = get_tree().get_nodes_in_group("projectiles")
		cl._tech(0)
		print("JA atış sonrası: seviye=", cl.level, " gerekli=", cl.tech_need(0, cl.beast_tails(cl.beast_id())), " bekleme=", cl.tech_cd, " canavar=", cl.beast_id(), " chakra=", int(pl.chakra), " mermi sayısı=", get_tree().get_nodes_in_group("projectiles").size())
		var seen := false
		var t := 0.0
		while t < 11.0 and not seen:
			await get_tree().process_frame
			t += get_process_delta_time()
			for pj in get_tree().get_nodes_in_group("projectiles"):
				if not before.has(pj) and is_instance_valid(pj) and pj.get("vel") != null:
					var vv: Vector3 = pj.vel
					print("JA eğim=", pitch, " kamera yönü y=", snappedf(ar[1].y, 0.01), " -> top yönü y=", snappedf(vv.normalized().y, 0.01), " (eksi = aşağı / yere)")
					seen = true
					break
		if not seen:
			print("JA eğim=", pitch, " mermi görülmedi (", techs[0]["key"], ")")
		if pitch == 0.0:
			await _w(0.6)
			get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/jubi_aim.png")
		await _w(4.0)
	Game.delete_slot(96)
	Game.profile = {}
	get_tree().quit()
