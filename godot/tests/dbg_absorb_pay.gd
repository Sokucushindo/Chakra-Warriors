extends Node
## 2026-12-10: klan sığınmasına parça parça ödeme
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 94, "name": "Kage", "gender": "m", "clan": "none", "element": "katon", "hair_style": "diken", "hair": Color(0.3, 0.2, 0.12), "top": Color(0.9, 0.4, 0.1), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "village": "konoha", "age": "adult", "ironman": false}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	var KO = LazyFx.g("KageOrders")
	var k: Dictionary = Kage.st()
	var fr := ""
	var c := ""
	var best := -1
	var CP = LazyFx.g("ClanPolitics")
	for v in ["suna", "kiri", "kumo", "iwa", "konoha"]:
		for cc in CP.clans_of(v):
			if CP.pop(v, cc) > best:
				best = CP.pop(v, cc)
				fr = v
				c = cc
	var cost: int = KO.absorb_cost(fr, c)
	k["funds"] = 100000
	Game.profile["ryo"] = 50000
	KO._absorb_pay("konoha", fr, c, true)
	Hud.close_dialog()
	KO._absorb_pay("konoha", fr, c, false)
	Hud.close_dialog()
	print("AP bedel=%d odenen=%d hazine=%d cep=%d" % [cost, KO.absorb_paid(fr, c), int(k["funds"]), int(Game.profile["ryo"])])
	k["funds"] = cost
	KO._absorb_pay("konoha", fr, c, true)
	await _w(0.5)
	print("AP tamam sonra odenen=%d hazine=%d" % [KO.absorb_paid(fr, c), int(k["funds"])])
	Game.delete_slot(94)
	Game.profile = {}
	get_tree().quit()
