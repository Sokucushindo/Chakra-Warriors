extends Node
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _us(f: Callable) -> int:
	var t0 := Time.get_ticks_usec()
	f.call()
	return Time.get_ticks_usec() - t0
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	await _w(2.0)
	var CP = LazyFx.g("ClanPolitics")
	var CI = LazyFx.g("ClanIssues")
	var CT = LazyFx.g("ClanTopics")
	for rep in 4:
		print("TC3 tam köy turu ", rep, " µs=", _us(func(): CP._village_tick("konoha")), " kiri=", _us(func(): CP._village_tick("kiri")))
	for rep in 0:
		var vid := "konoha"
		var parts := {"grievance": 0, "plot": 0, "scan": 0, "council": 0}
		var worst := ["", 0]
		for c in CP.clans_of(vid):
			var r = CP.rec(vid, c)
			parts["grievance"] += _us(func(): CP._grievance(vid, c, Kage.kage_clan(vid)))
			parts["plot"] += _us(func(): CP._plot_tick(vid, c, r))
			var s := _us(func(): CI.scan(vid, c))
			parts["scan"] += s
			if s > int(worst[1]):
				worst = [c, s]
		parts["council"] = _us(func(): LazyFx.g("ClanCouncil").tick(vid))
		print("TC3 tur ", rep, " ", parts, " en yavaş scan=", worst, " topics.eligible(nara)=", _us(func(): CT.eligible(vid, "nara")), " tags=", _us(func(): CT._tags(vid, "nara")))
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
