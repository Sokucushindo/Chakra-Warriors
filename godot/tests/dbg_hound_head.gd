extends Node
## Bekçi köpeği kafa yakın çekim: önden / 3/4 / yandan (kafa hizasında), kaynakla karşılaştırma için
var main: Node


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	Hud.close_dialog()
	Hud.show_game_hud(false)
	var pl = main.player
	Cheats.set_on("god", true)
	pl.max_chakra = 99999.0; pl.chakra = 99999.0
	var at = Missions.open_ground(pl.global_position + Vector3(0, 0, -600.0), 60.0)
	pl.respawn(at)
	Game.world.env.time_of_day = 0.45
	await _w(1.0)
	Jutsu.execute(pl, "kuchiyose_sototo_kaenken", null)
	await _w(2.0)
	var hd = null
	for s in get_tree().get_nodes_in_group("summons"):
		if String(s.def.get("model", "")) == "hozuki_hound":
			hd = s
	hd.set_physics_process(false)
	if hd.has_node("Bubble"):
		hd.get_node("Bubble").visible = false
	for c in hd.find_children("*", "Label3D", true, false):
		c.visible = false
	await _w(0.5)
	var heads: Array = hd.parts["heads"]
	var mid: Vector3 = ((heads[0] as Node3D).global_position + (heads[1] as Node3D).global_position) * 0.5
	var fw := Vector3(-sin(hd.facing), 0, -cos(hd.facing))
	var rt := fw.cross(Vector3.UP)
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.fov = 40
	cam.current = true
	var views := {"on": fw * 7.0 + Vector3.UP * 0.2, "ucdort": (fw * 5.0 + rt * 5.0) + Vector3.UP * 0.6, "yan": rt * 7.5 + fw * 1.0, "tek": fw * 3.5 + rt * 1.2 + Vector3.UP * 0.1, "yanbas": rt * 4.0 + fw * 0.8 + Vector3.UP * 0.3, "arka": -fw * 4.5 + Vector3.UP * 2.0, "ust": Vector3.UP * 4.5 + fw * 1.5}
	for k in views:
		var look: Vector3 = mid if k != "tek" else (heads[1] as Node3D).global_position
		cam.global_position = look + views[k]
		cam.look_at(look + fw * 0.6)
		await _w(0.3)
		await main.shot("hh_" + k)
	get_tree().quit()
