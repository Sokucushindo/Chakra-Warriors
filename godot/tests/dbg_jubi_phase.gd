extends Node
## On Kuyruk boss evreleri: can %66 / %33 altına inince ikinci / son form (büyüme), evre sayısı
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "hair_style": "diken", "hair": Color(0.3, 0.2, 0.12), "top": Color(0.9, 0.45, 0.12), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "village": "konoha", "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	var pl = main.player
	pl.max_hp = 1e9; pl.hp = 1e9
	var j = WorldJubi._spawn_jubi(pl.global_position + Vector3(0, 0, -150))
	await _w(2.0)
	print("JP başta evre=", j.phase, " ölçek=", snappedf(j.rig.scale.x, 0.01))
	await _shots(j, "f1")
	j.hp = j.max_hp * 0.6
	await _w(2.5)
	print("JP %60 evre=", j.phase, " ölçek=", snappedf(j.rig.scale.x, 0.01))
	await _w(1.5)
	await _shots(j, "f2")
	j.hp = j.max_hp * 0.3
	await _w(2.5)
	print("JP %30 evre=", j.phase, " ölçek=", snappedf(j.rig.scale.x, 0.01), " model=", j.rig.get_child_count())
	await _w(1.5)
	await _shots(j, "f3")
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()


func _shots(j, tag: String) -> void:
	j.set_physics_process(false)
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.fov = 40
	cam.far = 4000
	cam.current = true
	var h: float = float(j.height) * j.rig.scale.y
	var f: Vector3 = -j.rig.global_transform.basis.z
	var r: Vector3 = f.cross(Vector3.UP)
	var k := 0
	for off in [f * h * 4.0 + Vector3.UP * h * 0.8, r * h * 4.0 + Vector3.UP * h * 0.8, (f + r).normalized() * h * 4.0 + Vector3.UP * h * 1.0]:
		cam.global_position = j.global_position + off
		cam.look_at(j.global_position + Vector3.UP * h * 1.1)
		await _w(0.3)
		await RenderingServer.frame_post_draw
		var im: Image = get_viewport().get_texture().get_image()
		im.resize(640, 345)
		im.save_png("D:/Naruto 3D Game/_tmp/jform_%s_%d.png" % [tag, k])
		k += 1
	cam.queue_free()
	j.set_physics_process(true)
