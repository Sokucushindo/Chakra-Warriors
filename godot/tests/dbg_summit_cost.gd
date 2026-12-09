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
	main.creator_state = {"slot": 95, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.9, 0.75, 0.2), "top": Color(0.9, 0.45, 0.1), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.4, 0.9)}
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
	await _w(3.0)
	var KS = LazyFx.g("KageSummit")
	print("KST en=%s" % str(Lang.is_en()))
	for tx in ["Kage Zirvesi bu kez Kirigakure'de toplanıyor. Gündemde 3 madde var.", "Güç 120/180 • S-rank 10/5 (adaylık)", "Tenketsu kapandı!", "Kagemura Yoshiko'nin DNA'sı arşivden tamamen silinsin mi? Bu bedeni bir daha çağıramazsın."]:
		var q := Time.get_ticks_usec()
		var o := Lang.t(tx)
		print("KST %.1f ms | %s" % [(Time.get_ticks_usec() - q) / 1000.0, o])
	for r in 3:
		var t0 := Time.get_ticks_usec()
		var ms = KS.members()
		var t1 := Time.get_ticks_usec()
		var items = KS.agenda(ms[0])
		var t2 := Time.get_ticks_usec()
		var rc = KS.raid_chance()
		var t3 := Time.get_ticks_usec()
		var rd = KS._raider()
		var t4 := Time.get_ticks_usec()
		var vt := 0
		for it in items:
			for v in ms:
				var a := Time.get_ticks_usec()
				KS.npc_vote(v, it)
				vt += Time.get_ticks_usec() - a
		var t5 := Time.get_ticks_usec()
		var WR = LazyFx.g("WorldRelations")
		var c0 := Time.get_ticks_usec()
		WR.change(ms[0], ms[1], 1)
		var c1 := Time.get_ticks_usec()
		WR._news("test haber", Color.WHITE)
		var c2 := Time.get_ticks_usec()
		print("KS degisim=%.1f haber=%.1f ms" % [(c1-c0)/1000.0, (c2-c1)/1000.0])
		for it in items:
			var vs := {}
			for v in ms:
				vs[v] = true
			var q0 := Time.get_ticks_usec()
			KS._apply(ms[0], it, vs)
			print("KS   madde %s = %.1f ms" % [String(it["t"]), (Time.get_ticks_usec() - q0) / 1000.0])
		KS.D()["next"] = 0.0
		KS.D()["cur"] = {}
		KS.tick(0.1)
		var t6 := Time.get_ticks_usec()
		print("KS uyeler=%.1f gundem=%.1f(%d) baskin_sans=%.1f baskinci=%.1f oy=%.1f tick=%.1f ms" % [(t1-t0)/1000.0, (t2-t1)/1000.0, items.size(), (t3-t2)/1000.0, (t4-t3)/1000.0, vt/1000.0, (t6-t5)/1000.0])
	get_tree().quit()
