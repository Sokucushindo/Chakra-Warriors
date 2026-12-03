extends Node
## Köy sembolleri: alın bandı dokuları dosyaya + Kusa bandlı karakterin yakın görüntüsü
var main: Node


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _ready() -> void:
	await get_tree().process_frame
	for v in ["konoha", "suna", "kiri", "kumo", "iwa", "kusa", "taki", "yu", "shimo", "tani", "ame", "oto"]:
		var t: Texture2D = CharacterModel.symbol_texture(v, false)
		var im := t.get_image()
		var bg := Image.create(im.get_width(), im.get_height(), false, Image.FORMAT_RGBA8)
		bg.fill(Color(0.75, 0.76, 0.78))
		bg.blend_rect(im, Rect2i(0, 0, im.get_width(), im.get_height()), Vector2i.ZERO)
		bg.save_png("D:/Naruto 3D Game/_tmp/sym_%s.png" % v)
	print("SYM tamam")
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "tenro", "element": "katon", "village": "kusa", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.3, 0.35, 0.28), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	await _w(3.0)
	Hud.close_dialog()
	var pl = main.player
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.current = true
	cam.fov = 28
	var vs := (OS.get_environment("VIDS") if OS.get_environment("VIDS") != "" else "kusa").split(",")
	for vid in vs:
		var a: Dictionary = Enemy.archetype("rogue", 0)
		a["respawn"] = false
		a["look"] = Outfits.uniform("chunin", vid)
		a["look"]["band_style"] = "head"
		a["look"]["village"] = vid
		a["name"] = "Bant " + vid
		var e := Enemy.new()
		e.setup(a)
		get_tree().current_scene.add_child(e)
		var at: Vector3 = pl.global_position + Vector3(4, 0, 0)
		at.y = Game.ground_height(at.x, at.z)
		e.global_position = at
		await _w(1.5)
		e.process_mode = Node.PROCESS_MODE_DISABLED
		e.rotation = Vector3.ZERO
		var hp: Vector3 = at + Vector3.UP * 1.62
		var fw: Vector3 = (e.model.global_transform.basis.z).normalized()
		cam.global_position = hp + fw * 1.4 + Vector3(0, 0.05, 0)
		cam.look_at(hp)
		await _w(0.6)
		await main.shot("sym_bant_" + vid)
		cam.global_position = at + Vector3.UP * 1.0 + fw * 4.0
		cam.look_at(at + Vector3.UP * 0.95)
		await _w(0.4)
		await main.shot("sym_govde_" + vid)
		e.queue_free()
	get_tree().quit()
