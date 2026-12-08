extends Node
## Sürüm 2 pelerininde dört ayak koşu: yandan / önden görüntüler, el yere yakın mı (el kemiği yüksekliği)
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout
func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("../_tmp/%s.jpg" % n, 0.85)
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 95, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "oto", "hair_style": "diken", "hair": Color(0.9, 0.75, 0.2), "top": Color(0.9, 0.45, 0.1), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.4, 0.9)}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	for i in 10:
		if Interiors.inst.inside == "" and not Interiors.inst.busy:
			break
		if Interiors.inst.inside != "" and not Interiors.inst.busy:
			Interiors.inst.exit()
		await _w(1.5)
	var pl = main.player
	var G = LazyFx.g("Gear")
	var pr: Dictionary = Game.profile
	pr["rank"] = 4
	G.grant(pr, "set_anbu", "set")
	G.grant(pr, "set_anbu")
	pr["flags"].erase("anbu_village_fix")
	Progress.ensure_rank_outfit()
	print("ANB starter=%s takili=%s" % [G._starter_set(pr), String(G.equipped(pr, "set").get("id", ""))])
	var cnt = func(): return (pr["gear"] as Array).filter(func(g): return String(G.item(String(g["id"])).get("slot", "")) == "set").map(func(g): return String(g["id"]))
	print("ANB once: %s" % str(cnt.call()))
	for k in 4:
		pr["equip"].erase("set")
		G.ensure(pr)
	print("ANB 4 cikar sonra: %s takili=%s" % [str(cnt.call()), String(G.equipped(pr, "set").get("id", ""))])
	get_tree().quit()
