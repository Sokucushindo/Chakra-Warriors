extends Node
## Kukla tutma / çekme tekniklerinde yerinden oynuyor mu (2026-12-08): çekme sırasında çizimden hemen önce en büyük kayma
var main: Node
var maxd := 0.0
var d0 := Vector3.ZERO
var dm: Node3D


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _pre() -> void:
	if is_instance_valid(dm):
		maxd = maxf(maxd, dm.global_position.distance_to(d0))


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.3, 0.3, 0.35), "eye": Color(0.2, 0.4, 0.9), "skin": Color(0.96, 0.8, 0.66), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	Hud.close_dialog()
	await _w(3.0)
	for k in 4:
		if Interiors.inst and Interiors.inst.inside != "":
			Interiors.inst.exit()
		await _w(2.5)
	var pl = main.player
	dm = LazyFx.g("TrainingDummy").new()
	get_tree().current_scene.add_child(dm)
	var p: Vector3 = pl.global_position + pl.face_dir() * 8.0
	dm.global_position = Vector3(p.x, Game.ground_height(p.x, p.z), p.z)
	await _w(1.0)
	d0 = dm.global_position
	RenderingServer.frame_pre_draw.connect(_pre)
	var pj = LazyFx.g("PathJutsu").get_pinst()
	pj.pull_to(pl, dm, 0.8)
	await _w(1.5)
	for k in 30:   # doğrudan konum yazan teknik taklidi (her kare)
		dm.global_position = d0 + Vector3(0.5, 0.3, 0.2)
		await get_tree().process_frame
	await _w(0.3)
	print("DMY kayma: en büyük (çizimde)=%.3f m  son=%.3f m" % [maxd, dm.global_position.distance_to(d0)])
	get_tree().quit()
