extends Node
## Ironman: dövüşürken öl (mirasçı yok) -> menü; ekranda oyun arayüzü kalıyor mu; ardından başka kaydı yükle (çökme?)
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _new(slot: int, nm: String, iron: bool) -> void:
	main.creator_state = {"slot": slot, "name": nm, "gender": "m", "clan": "none", "element": "katon", "hair_style": "diken", "hair": Color(0.3, 0.2, 0.12), "top": Color(0.9, 0.4, 0.1), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "village": "konoha", "age": "adult", "ironman": iron}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
func _vis(n: Node, out: Array, depth := 0) -> void:
	for ch in n.get_children():
		if ch is CanvasItem and ch.visible and depth < 2:
			out.append(String(ch.name))
		if ch is CanvasLayer and ch.visible:
			_vis(ch, out, depth + 1)
func _ready() -> void:
	await get_tree().process_frame
	await _new(97, "Normal", false)
	await _w(3.0)
	Game.save_game()
	main.to_main_menu()
	await _w(1.5)
	await _new(96, "Demir", true)
	await _w(6.0)
	var pl = main.player
	# dövüş hâli: yanına düşman, kilitlen, birkaç darbe al
	var a = Enemy.archetype("kumo", 0)
	a["respawn"] = false
	var e = Enemy.new()
	e.setup(a)
	main.add_child(e)
	e.global_position = pl.global_position + pl.face_dir() * 4.0
	await _w(2.5)
	if pl.combat and "lock_target" in pl.combat:
		pl.combat.lock_target = e
	pl.take_hit({"dmg": 5.0, "attacker": e})
	await _w(1.0)
	pl.take_hit({"dmg": 1e9, "attacker": e, "sure": true})
	await _w(0.5)
	if not pl.is_dead():
		pl.hp = 0.0
		Progress.on_player_died()
	var t := 0.0
	while t < 30.0 and not Game.profile.is_empty():
		await _w(0.5)
		t += 0.5
	await _w(3.0)
	var vis: Array = []
	_vis(Hud, vis)
	print("IM2 menüde: profil boş=", Game.profile.is_empty(), " süre=", t, " kip=", main.mode, " Hud görünenler=", vis)
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/im2_menu.png")
	print("IM2 kayıt 96 var mı=", FileAccess.file_exists(Game.save_path(96)), " 97 var mı=", FileAccess.file_exists(Game.save_path(97)))
	main.load_slot(97)
	await _w(8.0)
	while main.loading != null:
		await _w(0.5)
	await _w(6.0)
	print("IM2 yükleme sonrası: ad=", Game.profile.get("name", "-"), " oyuncu var=", main.player != null, " kip=", main.mode, " can=", main.player.hp if main.player else -1)
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/im2_load.png")
	Game.delete_slot(97)
	Game.delete_slot(96)
	Game.profile = {}
	get_tree().quit()
