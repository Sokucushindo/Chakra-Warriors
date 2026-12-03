extends Node
## Küçük köy yükselişi: göçmen aileler (dünya savaşından), oyuncu kabulü, gizli köy ilanı (unvan + sur), AI eşitliği (Taki)
var main: Node


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "tenro", "element": "katon", "village": "kusa", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.3, 0.35, 0.28), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	await _w(6.0)
	Hud.close_dialog()
	var VR = LazyFx.g("VillageRise")
	var WR = LazyFx.g("WorldRelations")
	Game.profile["rank"] = 6
	Kage.st()["funds"] = 400000
	print("VR kage=%s unvan=%s nüfus kusa=%d taki=%d minors=%s" % [Kage.is_kage(), Progress.kage_title("kusa"), VR.pop("kusa"), VR.pop("taki"), VR.minors()])
	WR.declare_war("konoha", "iwa")
	for i in 12:
		VR._day()
	var wt := {}
	for m in VR.minors():
		wt[m] = VR.waiting(m).size()
	print("VR bekleyen=", wt, " taki_nüfus=", VR.pop("taki"))
	# oyuncu Kusa'da göçmenleri kabul eder
	var before: int = VR.pop("kusa")
	for g in VR.waiting("kusa").duplicate():
		VR.accept("kusa", g)
	print("VR kusa kabul: %d -> %d, aileler=%d" % [before, VR.pop("kusa"), LazyFx.g("ClanFolk").village_pop("kusa")["families"]])
	# eşik: büyük göç dalgası (test için doğrudan aile)
	while VR.pop("kusa") < VR.RISE_POP:
		VR.accept("kusa", {"name": VR._new_name(), "n": 40, "from": "iwa"}, false)
	print("VR kusa nüfus=%d tanıyan=%s can_rise=%s" % [VR.pop("kusa"), VR.recognizers("kusa"), VR.can_rise("kusa")])
	VR.rise("kusa", true)
	print("VR kusa sehir=%s unvan=%s minor_leader=%s walled=%s fon=%d" % [VR.is_city("kusa"), Progress.kage_title("kusa"), Progress.minor_leader("kusa"), BuildSites.walled("kusa"), int(Kage.st()["funds"])])
	# AI eşitliği: Taki (yapay zekâ lideri) eşiğe ulaşınca kendisi ilan eder
	while VR.pop("taki") < VR.RISE_POP:
		VR.accept("taki", {"name": VR._new_name(), "n": 40, "from": "konoha"}, false)
	VR._day()
	print("VR taki sehir=%s unvan=%s" % [VR.is_city("taki"), Progress.kage_title("taki")])
	# Kusa yeniden kuruldu mu: sur parçaları
	var st = Game.world.find_children("VillageStream", "", true, false)
	await _w(1.0)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 90000:
		var bs = st[0].built.get("kusa", {})
		if not bs.is_empty() and bs["done"]:
			break
		await _w(1.0)
	var v: Dictionary = Game.village("kusa")
	var c: Vector3 = Game.from_map(Vector2(float(v["x"]), float(v["y"])))
	var gates: Array = v["gates"]
	var ga := deg_to_rad(float(gates[0]))
	var gp := Vector3(c.x + sin(ga) * float(v["r"]) * 0.95, 0, c.z - cos(ga) * float(v["r"]) * 0.95)
	gp.y = Game.ground_height(gp.x, gp.z)
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.current = true
	cam.fov = 60
	cam.far = 3000
	var outd := Vector3(sin(ga), 0, -cos(ga))
	cam.global_position = gp + outd * 90.0 + Vector3(25, 40, 0)
	cam.look_at(gp + Vector3(0, 8, 0))
	Hud.show_game_hud(false)
	await _w(3.0)
	await main.shot("rise_kusa_sur")
	get_tree().quit()
