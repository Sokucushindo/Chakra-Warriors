extends Node
## Zihin dünyası: arka duvardan çıkılamıyor mu, düşünce girişe dönüyor mu, dünyaya düşmüşse zihin kapanıyor mu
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
	Game.profile["jinchuriki"] = "kurama"
	var ground = pl.global_position
	TailedBeasts.enter_mindscape()
	await _w(2.0)
	var m = TailedBeasts.mind
	print("MF girdi: y=", snappedf(pl.global_position.y, 0.1), " zihin=", m != null, " ortam=", pl.cam.environment != null)
	pl.set_physics_process(false)
	for k in 2:
		pl.cam.global_position = m.global_position + Vector3(0, 3.0 + k * 4.0, 34.0 - k * 50.0 + (0.0 if k == 0 else 50.0))
		pl.cam.look_at(m.global_position + Vector3(0, 8.0, -48.0))
		await _w(0.4)
		await RenderingServer.frame_post_draw
		var im: Image = get_viewport().get_texture().get_image()
		im.resize(960, 518)
		im.save_png("D:/Naruto 3D Game/_tmp/mind_%d.png" % k)
	pl.set_physics_process(true)
	# arka duvara doğru yürü (+Z)
	for i in 200:
		pl.velocity = Vector3(0, pl.velocity.y - 0.5, 12.0)
		pl.move_and_slide()
		await get_tree().physics_frame
	var lz = pl.global_position.z - m.global_position.z
	print("MF arka duvar: yerel z=", snappedf(lz, 0.1), " (duvar 65.5) y farkı=", snappedf(pl.global_position.y - m.global_position.y, 0.1))
	# koridorun altına düşür
	pl.global_position = m.global_position + Vector3(0, -20, 0)
	await _w(1.2)
	print("MF düşünce: yerel y=", snappedf(pl.global_position.y - m.global_position.y, 0.1), " (girişe döndü mü: ~1)")
	# dünyaya düşmüş gibi
	pl.respawn(ground)
	await _w(1.2)
	print("MF dünyaya düşünce: zihin kapandı=", TailedBeasts.mind == null, " ortam geri=", pl.cam.environment == null)
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
