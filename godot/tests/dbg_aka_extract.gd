extends Node
## Jinchūriki oyuncu Akatsuki avcısına yenilir: mağara, çıkarma sahnesi, canavar heykelde, oyuncu uyanır
var main: Node


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.3, 0.35, 0.28), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	await _w(4.0)
	Hud.close_dialog()
	var pl = main.player
	Game.profile["rank"] = 3
	TailedBeasts.make_jinchuriki("kurama", true)
	print("AX jin=%s" % TailedBeasts.player_jinchuriki())
	# örgüt: iki güçlü kaçak
	var ps: Array = WorldPeople.all().values().filter(func(q): return WorldPeople.alive(q) and int(q.get("level", 0)) >= 20).slice(0, 4)
	var d: Dictionary = WorldAkatsuki.D()
	var sl := []
	sl.resize(10)
	sl.fill("")
	for i in 4:
		sl[i] = String(ps[i]["id"])
		ps[i]["level"] = 150
	d["leader"] = sl[0]
	d["slots"] = sl
	d["phase"] = "biju"
	d["assign"] = {}
	d["funds"] = 0
	d["cave"] = WorldAkatsuki._pick_cave()
	d["me"] = {}
	AkatsukiCave.sync()
	print("AX orgut=%s magara=%s" % [WorldAkatsuki.exists(), AkatsukiCave.gate_pos()])
	var h: Enemy = WorldAkatsuki._spawn(ps[2], pl.global_position + pl.face_dir() * 8.0, "enemy")
	WorldAkatsuki.hunters.append(h)
	await _w(1.0)
	pl.hp = 0.0
	Progress.on_player_died()
	var t0 := Time.get_ticks_msec()
	var shots := 0
	for i in 160:
		await _w(0.25)
		var ins: String = Interiors.inst.inside if Interiors.inst else ""
		if ins == "akatsuki_cave" and shots < 5 and i % 10 == 0 and i > 30:
			await main.shot("ax_%d" % shots)
			shots += 1
		if i % 8 == 0:
			print("AX t=%.1f ic=%s cikarma=%s durum=%s" % [(Time.get_ticks_msec() - t0) / 1000.0, ins, d.has("extracting"), String(TailedBeasts.beasts()["kurama"].get("state", ""))])
	print("AX SON jin=%s kurama=%s heykelde=%d oyuncu_can=%.0f ic=%s" % [TailedBeasts.player_jinchuriki(), String(TailedBeasts.beasts()["kurama"].get("state", "")), WorldAkatsuki.sealed_n(), pl.hp, Interiors.inst.inside if Interiors.inst else ""])
	get_tree().quit()
