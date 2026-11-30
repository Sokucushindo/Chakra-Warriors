extends Node
## Yüz yüze diplomasi (Suna kulesinde Kazekage ile) + elçi yolculuğu + menüde hediye yok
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
	var KS = LazyFx.g("KageSummit")
	WR.D()["pairs"][WR.key("konoha", "iwa")] = -30
	# yüz yüze: Iwa kulesi
	var iv: Dictionary = Game.village("iwa")
	var ic: Vector3 = Game.from_map(Vector2(iv["x"], iv["y"]))
	ic.y = Game.ground_height(ic.x, ic.z) + 2.0
	main.player.respawn(ic)
	var dr: Dictionary = {}
	for i in 40:
		await _w(1.0)
		dr = KS.host_door("iwa")
		if not dr.is_empty():
			break
	print("DP Iwa kapısı bulundu=", not dr.is_empty())
	main.player.respawn(dr["pos"])
	await _w(3.0)
	Interiors.inst.enter(dr)
	await _w(5.0)
	var aud = Interact.items.filter(func(it): return String(it.get("kind", "")) == "kage_audience")
	print("DP Iwa kulesinde görüşme noktası=", aud.size(), " ", aud.map(func(it): return String(it.get("label", ""))))
	KS.audience("iwa")
	await _w(0.3)
	print("DP Tsuchikage: ", Hud.last_dialog.substr(0, 120), " | ", Hud.last_options.map(func(o): return String(o["label"])))
	var o0 = Hud.last_options[0]
	o0["cb"].call()
	await _w(0.3)
	print("DP cevap: ", Hud.last_dialog.replace("\n", " ").substr(0, 160), " antlaşma=", WR.treaty("konoha", "iwa"), " ilişki=", WR.rel("konoha", "iwa"))
	KS.audience("iwa")
	await _w(0.3)
	print("DP ikinci ziyaret: ", Hud.last_dialog.substr(0, 100))
	Hud.close_dialog()
	Interiors.inst.exit()
	await _w(3.0)
	# elçi
	KS.send_envoy("suna", "dostluk")
	KS.send_envoy("kumo", "sinav")
	var es: Array = KS._dk()["envoys"]
	print("DP elçiler yolda=", es.map(func(e): return "%s→%s varış %.0f" % [WorldPeople.get_p(String(e["wid"])).get("name", "?"), e["to"], float(e["arrive"]) - Aging.clock()]))
	var r0: int = WR.rel("konoha", "suna")
	for e in es:
		e["arrive"] = Aging.clock() - 1.0
	KS._envoy_tick()
	for e in es:
		e["back"] = Aging.clock() - 1.0
	KS._envoy_tick()
	print("DP dönüş: kalan=", es.size(), " suna ilişki ", r0, "→", WR.rel("konoha", "suna"), " kayıt=", Kage.st()["log"].slice(0, 3))
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
