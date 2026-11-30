extends Node
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	Game.profile["level"] = 150
	LazyFx.g("PlayerOrg")._create("yohei", "")
	Hud.close_dialog()
	await _w(1.0)
	var hn: Node3D = Orgs._hideout_node
	var m: Vector3 = hn.global_position
	main.player.respawn(m + hn.global_transform.basis.z * 14.0)
	await _w(5.0)
	var fz: Vector3 = hn.global_transform.basis.z.normalized()
	var fx: Vector3 = hn.global_transform.basis.x.normalized()
	print("HL ağız=", m, " zemin=", Game.ground_height(m.x, m.z), " ön zemin=", Game.ground_height(m.x + fz.x * 8, m.z + fz.z * 8))
	var cam := Camera3D.new()
	main.add_child(cam)
	cam.current = true
	Hud.show_game_hud(false)
	var i := 0
	for v in [fz * 20.0 + Vector3(0, 5, 0), fz * 14.0 + fx * 12.0 + Vector3(0, 4, 0), -fz * 18.0 + fx * 6.0 + Vector3(0, 10, 0), fz * 8.0 + Vector3(0, 2.5, 0)]:
		var p: Vector3 = m + v
		p.y = maxf(p.y, Game.ground_height(p.x, p.z) + 2.0)
		cam.global_position = p
		cam.look_at(m + Vector3(0, 2, 0))
		await _w(1.2)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/hl_%d.png" % i)
		i += 1
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
