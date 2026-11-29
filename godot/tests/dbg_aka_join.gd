extends Node
## Discord: Akatsuki'ye katılınca ortak gelmiyor + Bingo ödülü kasayı doldurmuyor
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _setup(n: int) -> void:
	var ps = WorldPeople.all().values().filter(func(q): return WorldPeople.alive(q) and String(q.get("kage", "")) == "" and not q.get("missing", false))
	ps.sort_custom(func(a, b): return int(a["level"]) > int(b["level"]))
	var d = WorldAkatsuki.D()
	var sl = []
	sl.resize(10)
	sl.fill("")
	for i in n:
		var p: Dictionary = ps[i]
		if not WorldPeople.is_rogue(p):
			WorldPeople.defect(p, "deneme")
		sl[i] = String(p["id"])
	d["leader"] = sl[0]
	d["slots"] = sl
	d["phase"] = ""
	d["funds"] = 0
	d["me"] = {}
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	WorldAmbition.ensure()
	# 1) tek sayıda üye: eşi dolu boş yüzük var
	_setup(7)
	WorldAkatsuki._join()
	var pid = WorldAkatsuki.partner_of("player")
	print("AJ 1 yüzük=", WorldAkatsuki.slot_of("player"), " ortak=", WorldPeople.get_p(pid).get("name", "YOK") if pid != "" else "YOK")
	# 2) çift sayıda üye: oyuncu eşsiz kalır, ilk yeni üye ortağı olur
	WorldAkatsuki.D()["slots"][WorldAkatsuki.slot_of("player")] = ""
	_setup(8)
	WorldAkatsuki._join()
	print("AJ 2 katılınca ortak=", WorldAkatsuki.partner_of("player"))
	for i in 5:
		WorldAkatsuki._recruit()
		if WorldAkatsuki.partner_of("player") != "":
			break
	pid = WorldAkatsuki.partner_of("player")
	print("AJ 2 alımdan sonra ortak=", WorldPeople.get_p(pid).get("name", "YOK") if pid != "" else "YOK")
	# 3) Bingo ödülü kasaya
	var ryo0 := int(Game.profile.get("ryo", 0))
	var lst: Array = Missions._bingo()["list"]
	var e = null
	for x in lst:
		if String(x["status"]) == "alive":
			e = x
			break
	if e != null:
		var boss := Node3D.new()
		boss.set_meta("bingo_id", int(e["id"]))
		add_child(boss)
		Missions._bingo_killed(boss)
		print("AJ 3 ödül=", int(e["bounty"]), " kasa=", WorldAkatsuki.D()["funds"], " oyuncuya=", int(Game.profile.get("ryo", 0)) - ryo0)
	else:
		print("AJ 3 bingo girdisi yok")
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
