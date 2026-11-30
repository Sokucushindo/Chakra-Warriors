extends Node
## Klan turu sırasında takılma: tur tetiklenir, sonraki 6 sn'de en yavaş kare ve 50 ms'yi aşan kare sayısı
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _watch(sec: float) -> Array:
	var worst := 0.0
	var n := 0
	var t := 0.0
	var last := Time.get_ticks_usec()
	while t < sec:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		var ms := float(now - last) / 1000.0
		last = now
		worst = maxf(worst, ms)
		if ms > 50.0:
			n += 1
			print("HT  yavaş kare ", snappedf(ms, 0.1), " ms; köy kuyruğu=", LazyFx.g("ClanPolitics")._q, " ulak ms önce=", Time.get_ticks_msec() - LazyFx.g("ClanIssues")._msg_ms, " sahne düğüm=", get_tree().get_node_count())
		t += ms / 1000.0
	return [worst, n]
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	Game.profile["rank"] = 6
	await _w(10.0)
	print("HT sakin: ", await _watch(6.0))
	for k in 5:
		LazyFx.g("ClanPolitics")._t = 0.0
		var r = await _watch(6.0)
		print("HT klan turu ", k, ": en yavaş kare ms=", snappedf(r[0], 0.1), " 50ms+ kare=", r[1])
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
