extends Node
## Köy jinchūriki'siyle tanışma: ad / canavar / köy korunur, yeniden doğunca aynı dost (oyuncu bildirimi 2026-12-05)
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 95, "name": "Test", "gender": "m", "clan": "nara", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	main._start_new_game()
	while main.loading != null:
		await get_tree().process_frame
	await get_tree().create_timer(2.0).timeout
	if Interiors.inst != null and Interiors.inst.inside != "":
		Interiors.inst.exit()
	var bs: Dictionary = TailedBeasts.beasts()
	var id := "gyuki"
	bs[id] = {"state": "host", "host": {"name": "Raiga Kumo", "village": "konoha", "rogue": false, "level": 120, "gender": "m"}}
	TailedBeasts._host_npcs()
	await get_tree().create_timer(1.0).timeout
	var vg = TailedBeasts.host_npcs.get(id)
	print("JIN npc=", vg != null, " ad=", vg.display_override if vg else "-")
	Friends._meet(vg)
	var fid := String(vg.get_meta("friend_id", ""))
	var f: Dictionary = Friends.all().get(fid, {})
	print("JIN tanis ad=", f.get("name"), " unvan=", f.get("title"), " canavar=", f.get("beast"), " koy=", f.get("village"), " rutbe=", f.get("rank"), " ustad=", vg.display_override)
	# uzaklaşıp geri gelince yeniden kurulur
	vg.queue_free()
	TailedBeasts.host_npcs.erase(id)
	await get_tree().process_frame
	TailedBeasts._host_npcs()
	var vg2 = TailedBeasts.host_npcs.get(id)
	print("JIN yeniden dost_bagli=", String(vg2.get_meta("friend_id", "")) == fid, " secenek=", Friends.options_for(vg2).map(func(o): return o["label"]).slice(0, 3))
	get_tree().quit()
