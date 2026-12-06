extends Node
## Chūnin sınavı takımı: genin takımındaki m0 chūnin olunca sınava girmemeli (EXT satırı: takım adları)
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	await main._start_new_game()
	await get_tree().create_timer(2.0).timeout
	Hud.close_dialog()
	var GS = LazyFx.g("GeninSquad")
	Game.profile["rank"] = 1
	GS.ensure_formed()
	GS.register_friends()
	var fs = LazyFx.g("Friends").all()
	var n0 = String(fs[GS.fid("m0")]["name"])
	var n1 = String(fs[GS.fid("m1")]["name"])
	var t1 = Exams.spawn_teammates(Game.player.global_position, 2, 10)
	print("EXT once m0=%s m1=%s takim=%s" % [n0, n1, str(t1.map(func(e): return e.display_name))])
	for e in t1:
		e.queue_free()
	fs[GS.fid("m0")]["rank"] = 1
	var t2 = Exams.spawn_teammates(Game.player.global_position, 2, 10)
	print("EXT sonra takim=%s" % str(t2.map(func(e): return e.display_name)))
	get_tree().quit()
