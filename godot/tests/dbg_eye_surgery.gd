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
	var E = main.player.combat.modes.eyes
	for iv in [0.0, 50.0, 90.0]:
		if not Game.profile.has("mastery"):
			Game.profile["mastery"] = {}
		Game.profile["mastery"]["iryo"] = iv
		var got := 0
		for k in 10:
			var f := Node3D.new()
			add_child(f)
			f.set_meta("eyes", {"kind": 2, "lvl": 3})
			var before: int = (Game.profile["gear"] as Array).size()
			E._steal(f)
			got += (Game.profile["gear"] as Array).size() - before
			Hud.close_dialog()
			f.queue_free()
		print("ES tıbbi ustalık %d: 20 gözden alınan %d, ustalık sonra %.1f" % [iv, got, float(Game.profile["mastery"]["iryo"])])
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
