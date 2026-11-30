extends Node
## Diplomasi kararlarının etkisi sayıyla: antlaşma düşmanca olayları keser mi, ticaret geliri, ittifak savaşta taraf tutar mı, Akatsuki cephesi
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _hostile_count(WR, a: String, b: String, n: int) -> int:
	var c := 0
	for i in n:
		var r0: int = WR.rel(a, b)
		WR.D()["pairs"][WR.key(a, b)] = -10
		var h0: int = (WR.recent() as Array).size()
		var first = WR.recent()[0] if not WR.recent().is_empty() else ""
		WR._event(WR.key(a, b))
		if WR.rel(a, b) < -10:
			c += 1
	return c
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	var WR = LazyFx.g("WorldRelations")
	var KS = LazyFx.g("KageSummit")
	var n0 := _hostile_count(WR, "kiri", "kumo", 200)
	WR.set_treaty("kiri", "kumo", "saldirmazlik")
	var n1 := _hostile_count(WR, "kiri", "kumo", 200)
	print("DX 200 olayda düşmanca: antlaşmasız=", n0, " antlaşmalı=", n1, " antlaşma hâlâ=", WR.treaty("kiri", "kumo"))
	Game.profile["rank"] = 6
	var inc0: int = Kage.daily_income()
	WR.D()["pairs"][WR.key("konoha", "suna")] = 50
	(WR.D()["pact"] as Dictionary).erase(WR.key("konoha", "suna"))
	KS._apply("konoha", {"t": "ticaret", "a": "konoha", "b": "suna"}, {"konoha": true, "suna": true})
	print("DX ticaret: gelir ", inc0, "→", Kage.daily_income(), " pakt=", WR.pact("konoha", "suna"))
	WR.D()["pairs"][WR.key("konoha", "kumo")] = 70
	KS._apply("konoha", {"t": "ittifak", "a": "konoha", "b": "kumo"}, {"konoha": true, "kumo": true})
	var r_ik0: int = WR.rel("kumo", "iwa")
	WR.declare_war("konoha", "iwa")
	print("DX ittifak: pakt=", WR.pact("konoha", "kumo"), " Konoha-Iwa savaşında Kumo-Iwa ilişkisi ", r_ik0, "→", WR.rel("kumo", "iwa"))
	KS._apply("konoha", {"t": "akatsuki", "a": "konoha", "b": ""}, {"konoha": true, "suna": true, "kiri": true, "kumo": false, "iwa": false})
	print("DX Akatsuki cephesi=", WR.D().get("akatsuki_front", {}))
	var f0: int = int(Kage.st()["funds"])
	KS._apply("konoha", {"t": "sinav", "a": "konoha", "b": ""}, {"konoha": true, "suna": true, "kiri": true, "kumo": true, "iwa": false})
	print("DX ortak sınav hazine ", f0, "→", Kage.st()["funds"])
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
