extends Node
## Bildirim kutusu: kısa mesaj / afiş / haber kayda giriyor mu, tür doğru mu, tekrar birleşiyor mu; küçük + büyük + süzülmüş görüntü
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/notify_%s.png" % n)
func _ready() -> void:
	await get_tree().process_frame
	if OS.get_environment("EN") != "":
		Lang.apply("en")
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "village": "konoha", "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	var n0 = LazyFx.g("NotifyLog").entries.size()
	Hud.msg("Mühürlemek için 70 chakra gerekli! (C basılı: chakra topla)", Color(0.6, 0.8, 1))
	Hud.msg("Görev masasına yeni ilan asıldı: Kayıp kedi", Color(1, 0.9, 0.55))
	Hud.msg("Efsanevi ödül: Kubikiribōchō", Color(1, 0.8, 0.3))
	Hud.msg("Kırdı!", Color(1, 0.5, 0.4))
	Hud.msg("Kırdı!", Color(1, 0.5, 0.4))
	Hud.msg("Kırdı!", Color(1, 0.5, 0.4))
	WorldNews.headline("Kumogakure ile Iwagakure arasında savaş başladı.")
	Hud.banner("MÜHÜRLENDİ", "Gyūki mühür kabına hapsedildi.", Color(1, 0.8, 0.4))
	await _w(1.5)
	for x in LazyFx.g("NotifyLog").entries.slice(n0):
		print("NL [", x["cat"], "] ×", x["n"], " ", x["text"])
	await _shot("small")
	LazyFx.g("NotifyLog").toggle()
	await _w(1.2)
	print("NL büyük=", LazyFx.g("NotifyLog").inst.expanded, " ui_open=", Game.ui_open, " fare=", Input.mouse_mode)
	await _shot("big")
	LazyFx.g("NotifyLog").inst._step(2)   # Savaş
	await _w(1.2)
	await _shot("combat")
	var ev = InputEventAction.new()
	ev.action = "notify_log"
	ev.pressed = true
	Input.parse_input_event(ev)
	await _w(0.6)
	print("NL X ile kapandı=", not LazyFx.g("NotifyLog").inst.expanded, " ui_open=", Game.ui_open)
	LazyFx.g("NotifyLog").inst._step(-2)
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
