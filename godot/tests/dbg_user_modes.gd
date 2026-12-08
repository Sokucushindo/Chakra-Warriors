extends Node
## Kullanıcının kaydının KOPYASI (yuva 95) ile Kurama modlarını aç: hangi mesajla reddediliyor
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.load_slot(95)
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
	await _w(1.0)
	var pl = main.player
	var M = LazyFx.g("Modes")
	var J := OS.get_environment("JIN")
	if J != "":
		TailedBeasts.set_active(J)
		await _w(0.5)
	if OS.get_environment("CHEAT") == "1":
		Cheats.full_bond()
	print("UM liste=%s" % str(M.all_ids()))
	print("UM jin=%s bound=%s trust=%.0f power=%s" % [TailedBeasts.player_jinchuriki(), str(TailedBeasts.bound("kurama")), TailedBeasts.trust("kurama"), str(Mastery.power(Game.profile))])
	for id in M.all_ids():
		print("UM3 %s guc_sarti=%d kilit='%s'" % [M.name_of(id), M.power_need(id), M.lock_reason(id)])
	M.select("biju_link")
	M.tap()
	await _w(1.0)
	print("UM3 bag modu basildi -> acik=%s mesaj='%s'" % [str(M.is_on("biju_link")), Hud.msg_lbl.text])
	Game.delete_slot(95); Game.profile = {}
	get_tree().quit()
