extends Node
## Hōzuki-jō: Kusa yolu + bölge adı, efendinin dairesi (Tenrō), kitaplık -> laboratuvar, kutu; görüntüler
var main: Node


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "tenro", "element": "katon", "village": "kusa", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.3, 0.35, 0.28), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	await _w(3.0)
	Hud.close_dialog()
	var H = load("res://scripts/world/hozuki_castle.gd")
	var rd = Game.roads.filter(func(r): return r["b"] == "hozuki")
	print("HK yol=%d nokta=%d bolge=%s izin=%s" % [rd.size(), (rd[0]["pts"] as PackedVector2Array).size() if not rd.is_empty() else 0, Game.region_name(H.pos()), Progress.hozuki_master_ok()])
	print("HK ogrenme=%s" % Progress.can_learn("gokuraku_no_hako"))
	var pl = main.player
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.fov = 60
	# yol: kalenin kara ayağından Kusa'ya bakış
	var sp: Vector3 = H.shore_pos()
	pl.global_position = sp + Vector3(0, 1, 30)
	await _w(5.0)
	cam.current = true
	cam.global_position = sp + Vector3(25, 18, 80)
	cam.look_at(H.pos() + Vector3(0, 20, 0))
	await _w(0.8)
	await main.shot("hk_yol")
	cam.current = false
	var gp: Vector3 = H.gate_pos()
	await Interiors.inst.enter({"kind": "enter", "room": "hozuki_keep", "vid": "kusa", "pos": gp, "out": gp})
	await _w(2.5)
	var IN = Interiors.inst
	print("HK oda=%s kisiler=%s etk=%s" % [IN.inside, IN.npcs.filter(func(n): return is_instance_valid(n)).map(func(n): return n.get("display_override")), IN.items.map(func(it): return it["kind"])])
	cam.current = true
	cam.global_position = IN.L(-6.0, 2.6, 1.0)
	cam.look_at(IN.L(2.0, 1.6, 13.0))
	await _w(0.8)
	await main.shot("hk_daire")
	Progress._hozuki_bookcase({"down": true})
	await _w(1.0)
	var lp: Vector3 = pl.global_position - IN.origin
	print("HK lab_konum=(%.1f,%.1f,%.1f)" % [lp.x, lp.y, -lp.z])
	cam.global_position = IN.L(46.0, 3.8, 1.5)
	cam.look_at(IN.L(40.0, 1.0, 8.0))
	await _w(0.8)
	await main.shot("hk_lab")
	Game.profile["level"] = 95
	Progress._hozuki_box()
	await _w(0.5)
	await main.shot("hk_kutu")
	get_tree().quit()
