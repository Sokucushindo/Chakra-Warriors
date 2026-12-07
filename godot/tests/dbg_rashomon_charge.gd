extends Node
## Rashōmon kapısında chakra toplama (Discord 2026-12-06 zozozort.png): kapıyı çağır, oyuncuyu kapının yanına / kanadının dibine /
## üst kirişine / kiriş ucuna koy, chakra tuşunu basılı tut: toplanıyor mu, neden toplanmıyor. Çıktı "RC ..." satırları.
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	main._start_new_game()
	await get_tree().create_timer(8.0).timeout
	Hud.close_dialog()
	if Interiors.inst.inside != "":
		Interiors.inst.exit()
		await get_tree().create_timer(2.0).timeout
	var pl = main.player
	var c = ChuninExam.stadium_pos("konoha")
	pl.respawn(Vector3(c.x, Game.ground_height(c.x, c.z) + 0.5, c.z))
	await get_tree().create_timer(3.0).timeout
	var pj = LazyFx.g("PathJutsu").get_pinst()
	var spots := {"kapak_kenar": Vector3(0, 14.0, 1.3), "kapak_kose": Vector3(6.9, 14.0, 1.3), "taban_tasi": Vector3(5.0, 1.5, 0.9), "kiris_kenar": Vector3(6.2, 13.0, 1.0), "yan_yer": Vector3(7.5, 0.2, 0), "kanat_dibi_on": Vector3(3.0, 0.2, -2.5), "ust_kiris": Vector3(0, 14.0, 0), "kiris_ucu": Vector3(6.6, 14.0, 0), "direk_ustu": Vector3(5.0, 14.0, 0.8), "yan_duvar": Vector3(6.05, 4.0, 0)}
	for nm in spots:
		pl.yaw = 0.0
		pl.rotation = Vector3.ZERO
		var base: Vector3 = pl.global_position
		pj.p_kuchiyose_rashomon(pl, null)
		await get_tree().create_timer(1.2).timeout
		var gate: Node3D = null
		for n in get_tree().current_scene.get_children():
			if n is Node3D and n.get_child_count() >= 2 and n.get_children().any(func(x): return x is StaticBody3D) and n.global_position.distance_to(base) < 9.0:
				gate = n
		if gate == null:
			print("RC kapı bulunamadı")
			continue
		var off: Vector3 = spots[nm]
		var wp: Vector3 = gate.global_transform * off
		pl.global_position = wp
		pl.velocity = Vector3.ZERO
		pl.chakra = 10.0
		if nm == "yan_duvar":
			pl._enter_wall((gate.global_transform.basis.x).normalized(), false)
		await get_tree().create_timer(0.8).timeout
		var y0: float = pl.global_position.y
		var c0: float = pl.chakra
		Input.action_press("charge")
		await get_tree().create_timer(1.5).timeout
		print("RC %s y=%.1f (kapı tabanı %.1f) grounded=%s is_on_floor=%s wall=%s action=%s busy=%s chakra %.0f -> %.0f ui=%s" % [nm, pl.global_position.y, gate.global_position.y, pl.grounded, pl.is_on_floor(), str(pl.wall_n.snapped(Vector3.ONE * 0.1)), str(pl.combat.action), str(pl.get("busy_t")), c0, pl.chakra, Game.ui_open])
		Input.action_release("charge")
		await get_tree().create_timer(9.0).timeout
		pl.respawn(base)
		await get_tree().create_timer(1.0).timeout
	get_tree().quit()
