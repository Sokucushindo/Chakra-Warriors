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
	var CF = LazyFx.g("ClanFolk")
	for vid in ["konoha", "kiri"]:
		var tot := 0
		for c in CP.clans_of(vid):
			var a := _us(func(): CI.scan(vid, c))
			var b := _us(func(): CF.clan_doors(vid, c))
			var d := _us(func(): CP._plot_tick(vid, c, CP.rec(vid, c)))
			var e := _us(func(): CP.power(vid, c))
			tot += a
			if a > 5000 or b > 5000 or e > 5000:
				print("TC2 ", vid, " ", c, " scan=", a, " doors=", b, " plot=", d, " power=", e)
		print("TC2 ", vid, " scan toplam µs=", tot, " council=", _us(func(): LazyFx.g("ClanCouncil").tick(vid)), " clans_of=", _us(func(): CP.clans_of(vid)), " kage_clan=", _us(func(): Kage.kage_clan(vid)))
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
