extends Node
## Bir köyün bütün kapıları: gir -> çık -> yerde mi, yürüyebiliyor mu (takılan kapılar konumuyla)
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
	var vid := OS.get_environment("VID") if OS.get_environment("VID") != "" else "tetsu"
	await main.fast_travel(vid)
	await _w(4.0)
	var pl = main.player
	var doors = Interact.items.filter(func(it): return String(it.get("kind", "")) == "enter" and LazyFx.g("VillageFall").vid_at(it["pos"], 1.2) == vid)
	print("DOOR sayisi=", doors.size())
	var bad := 0
	for it in doors:
		pl.global_position = it["pos"] + Vector3.UP * 0.3
		pl.velocity = Vector3.ZERO
		await _w(0.4)
		Interiors.inst.enter(it)
		await _w(2.0)
		var inside = Interiors.inst.inside
		Interiors.inst.exit()
		await _w(1.8)
		var p0: Vector3 = pl.global_position
		var gh: float = Game.ground_height(p0.x, p0.z)
		var moved := 0.0
		for dir in [0.0, 90.0, 180.0, 270.0]:
			pl.yaw = dir
			Input.action_press("forward")
			await _w(0.5)
			Input.action_release("forward")
			moved = maxf(moved, pl.global_position.distance_to(p0))
			pl.global_position = p0
			pl.velocity = Vector3.ZERO
			await _w(0.1)
		var ok: bool = moved > 1.5 and pl.global_position.y > gh - 0.5
		if not ok:
			bad += 1
		print("DOOR %s oda=%s cikis=%s zemin=%.1f yer=%s hareket=%.1f %s" % ["OK " if ok else "TAKILDI", inside, str(p0.snapped(Vector3.ONE * 0.1)), gh, pl.is_on_floor(), moved, String(it.get("label", "")).substr(0, 40)])
	print("DOOR bitti takilan=", bad)
	get_tree().quit()
