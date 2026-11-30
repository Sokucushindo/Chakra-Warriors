extends Node
## Antlaşmalı köyden baskın gelmez: aynı düşmanca ilişkide antlaşma varken / yokken baskın sayısı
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
	Game.profile["rank"] = 6
	var WR = LazyFx.g("WorldRelations")
	for v in ["kiri", "kumo", "iwa", "suna"]:
		WR.D()["pairs"][WR.key("konoha", v)] = -60
		Kage.st()["rel"][v] = -60
	for mode in ["antlaşmasız", "kumo+iwa saldırmazlık"]:
		if mode != "antlaşmasız":
			WR.set_treaty("konoha", "kumo", "saldirmazlik")
			WR.set_treaty("konoha", "iwa", "saldirmazlik")
		var cnt := {}
		for k in 10:
			Kage.raid = {}
			Kage._raid_t = 0.0
			Kage._raid_tick(0.1)
			if not Kage.raid.is_empty():
				var f := String(Kage.raid.get("from", ""))
				cnt[f] = int(cnt.get(f, 0)) + 1
				for n in Kage.raid.get("nodes", []):
					if is_instance_valid(n):
						n.queue_free()
			Kage.raid = {}
		var ev := {}
		for k in 300:
			Kage._gen_event()
			var e: Dictionary = Kage.st()["events"].pop_back()
			if String(e["type"]) == "istila":
				ev[String(e["village"])] = int(ev.get(String(e["village"]), 0)) + 1
		var inc := {}
		for k in 400:
			for v in ["kumo", "iwa", "kiri"]:
				if not WR._treaty_blocks(v, "konoha"):
					inc[v] = int(inc.get(v, 0)) + 1
		print("TR %s: baskın=%s istila=%s sınır olayı geçen=%s antlaşma kumo=%s" % [mode, cnt, ev, inc, WR.treaty("konoha", "kumo")])
		await _w(0.5)
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
