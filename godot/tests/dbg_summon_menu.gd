extends Node
## Kuchiyose ekranı İngilizce: çağrı boyu ◀ ▶ seçici, yazılar çevrili mi (görüntü _tmp/summon_menu.png)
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
	Lang.apply("en")
	Contracts.sign("kurbağa")
	Contracts.sign("yılan")
	Game.profile["level"] = 40
	Game.profile["contracts"]["kurbağa"]["mastery"] = 9999.0
	Menus.ninja_menu(main, "summons")
	await _w(1.0)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/summon_menu.png")
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
