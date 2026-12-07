extends Node
## Şifacı dost + hastane süresi (2026-12-08)
var main: Node


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.3, 0.3, 0.35), "eye": Color(0.2, 0.4, 0.9), "skin": Color(0.96, 0.8, 0.66), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	Hud.close_dialog()
	await _w(3.0)
	var v := Villager.new()
	v.role = "nurse"
	get_tree().current_scene.add_child(v)
	v.global_position = main.player.global_position + Vector3(3, 0, 0)
	await _w(1.0)
	Friends._meet(v, "", true)
	var id := String(v.get_meta("friend_id"))
	var f: Dictionary = Friends.all()[id]
	var a: Dictionary = Friends.arch(f)
	var fr = Friends.new()
	var lk: Dictionary = fr._npc_look(id)
	fr.free()
	print("MED şifacı=%s unvan=%s shousen=%s set=%s" % [str(f.get("medic")), f.get("title"), str("shousen" in a.get("jutsu", [])), str(lk.get("set_id", "?"))])
	Friends.injure(id, "test")
	var now := Time.get_unix_time_from_system()
	print("MED hastane dk=%.1f hastanede=%s" % [(float(f["away"]) - now) / 60.0, str(Friends.in_hospital(f))])
	f["away"] = now + 6040.0 * 60.0
	f["inj_away"] = f["away"]
	Friends.available(f)
	print("MED eski kayıt 6040 dk -> %.1f dk hastanede=%s" % [(float(f["away"]) - now) / 60.0, str(Friends.in_hospital(f))])
	get_tree().quit()
