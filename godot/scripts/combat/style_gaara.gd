extends RefCounted
## Gaara'nın dövüş tarzı (Sabaku, kum soyu) — kanon parçalar. Yapı taşları kumun kendi kütüphanesinden (SabakuFXA: kum gövde
## shader'ı, top / boru ağları, taneler, zemin izi, dağılma); şekil ve hareket burada.
## Kaynak: refs/styles/text/kazekage_Gaara.txt + refs/styles/sabaku_*.png.
##  Suna no Tate (Mutlak Savunma): kum Gaara'nın isteği dışında saldırının önüne geçer. Zayıflığı (kanon): çok hızlı saldırı
##  (Sekiz Kapı açık Lee) ve delici şimşek (Chidori / Raikiri) kalkanı deler. Oyuncu ve yapay zekâ aynı.
##  Suna no Te: yerden kum eli yükselir, hedefi kavrar, yere çarpar.  Suna Shigure: tepeden sıkıştırılmış kum mermileri yağar.

const SB = preload("res://scripts/combat/fx/sabaku_fx_a.gd")
const SAND := Color(0.86, 0.72, 0.48)
const SHIELD_CD := 1.6
const SHIELD_COST := 6.0


## Bu savaşçı şu an Gaara tarzıyla mı dövüşüyor (silahsız, tarz seçili / NPC'nin tarzı)
static func _uses(who: Node3D) -> bool:
	if who == Game.player:
		var pc = who.get("combat")
		if pc == null:
			return false
		var gq = LazyFx.g("Gear").equipped(Game.profile, "sag")
		if not gq.is_empty() and LazyFx.g("Gear").item(String(gq.get("id", ""))).has("weapon"):
			return false
		return LazyFx.g("FightingStyles").player_key(Game.profile) == "style_sabaku"
	if who.has_method("_keyed_id"):
		return String(who._keyed_id()) == "style_sabaku"
	return false


## Kanon istisnaları: Sekiz Kapı hızı, delici şimşek (Chidori / Raikiri)
static func _pierces(info: Dictionary) -> bool:
	var atk = info.get("attacker")
	if atk is Node3D and is_instance_valid(atk):
		if atk == Game.player and Buffs.has("hachimon"):
			return true
		if int(atk.get_meta("gates", 0)) > 0:
			return true
	var jid := String(info.get("jid", info.get("jutsu", "")))
	return info.get("pierce", false) or jid.contains("chidori") or jid.contains("raikiri") or jid.contains("raiton_no_yoroi")


## Darbe öncesi (Player.take_hit / Enemy.take_hit): kum kendiliğinden önüne geçer — darbe tamamen durur (blok; hasar indirimi değil)
static func sand_shield(who: Node3D, info: Dictionary) -> bool:
	if info.get("sure", false) or info.get("heal", false) or not _uses(who):
		return false
	var atk = info.get("attacker")
	if not (atk is Node3D) or not is_instance_valid(atk) or atk == who:
		return false
	if who.has_method("has_status") and (who.has_status("stun") or who.has_status("bind") or who.has_status("sealed")):
		return false   # sersem / bağlı: kum yönetilemez
	if Game.now() < float(who.get_meta("tate_cd", 0.0)):
		return false
	var ch = who.get("chakra")
	if ch != null and float(ch) < SHIELD_COST:
		return false
	var dirv: Vector3 = (atk as Node3D).global_position - who.global_position
	dirv.y = 0.0
	dirv = dirv.normalized() if dirv.length() > 0.05 else (who.face_dir() if who.has_method("face_dir") else Vector3.FORWARD)
	if _pierces(info):
		_wall(who, dirv, true)
		Combat.popup_text(who.global_position + Vector3.UP * 2.3, "Kum kalkanı delindi!", Color(1.0, 0.6, 0.4))
		who.set_meta("tate_cd", Game.now() + SHIELD_CD)
		return false
	if ch != null:
		who.set("chakra", float(ch) - SHIELD_COST)
	who.set_meta("tate_cd", Game.now() + SHIELD_CD)
	_wall(who, dirv, false)
	Combat.popup_text(who.global_position + Vector3.UP * 2.3, "Suna no Tate", Color(0.95, 0.82, 0.55))
	Sfx.play("earth", who.global_position, 1.4, 0.6)
	return true


## Saldırıyla arasına yerden kum duvarı kalkar: üç sıra kavisli kum kolonu (darbede tozur), sonra dağılır; delinirse ortası patlar
static func _wall(who: Node3D, d: Vector3, broken: bool) -> void:
	var host = who.get_tree().current_scene
	var c: Vector3 = who.global_position + d * 0.9
	var side: Vector3 = d.cross(Vector3.UP).normalized()
	var root = Node3D.new()
	SB._put(host, root, c)
	for row in 3:
		var pts = []
		var rads = []
		for k in 7:
			var u = float(k) / 6.0 - 0.5
			pts.append(side * u * 1.7 - d * (0.35 * (1.0 - 4.0 * u * u)) + Vector3.UP * (0.25 + row * 0.55))
			rads.append(0.3 - 0.04 * row)
		var mi = SB.sand(SB._tube(pts, rads, SAND, 10, 3, true, true), {"tint": SAND, "crack": 0.6})
		root.add_child(mi)
		mi.scale = Vector3(1, 0.05, 1)
		var tw = mi.create_tween()
		tw.tween_interval(row * 0.03)
		tw.tween_property(mi, "scale", Vector3.ONE, 0.09).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	SB.grains(host, c + Vector3.UP * 0.9, {"n": 50 if not broken else 90, "life": 0.6, "r": 0.8, "dir": d, "spread": 70.0, "v0": 1.5, "v1": 5.0 if broken else 3.0, "g": Vector3(0, -8.0, 0)})
	SB.crumble(host, root, 0.35 if broken else 0.55, 0.4)


## Suna no Te: hedefin altından kum kolu yükselir, avucu kapanıp kavrar, yere çarpar
static func suna_no_te(who: Node3D, tg: Node3D, dmg: float, info: Dictionary) -> void:
	var host = who.get_tree().current_scene
	var g: Vector3 = tg.global_position
	g.y = Game.ground_height(g.x, g.z)
	var root = Node3D.new()
	SB._put(host, root, g)
	var arm = SB.sand(SB._tube([Vector3(0, -0.2, 0), Vector3(0, 0.8, 0.1), Vector3(0, 1.5, 0.05)], [0.42, 0.36, 0.33], SAND, 12, 3, true, false), {"tint": SAND, "flow": 1.0})
	root.add_child(arm)
	var palm = SB.sand(SB._ball(0.25, 7), {"tint": SAND})
	palm.position = Vector3(0, 1.7, 0)
	palm.scale = Vector3(0.55, 0.38, 0.55)
	root.add_child(palm)
	var fingers = []
	for k in 5:
		var a = TAU * k / 5.0
		var base = Vector3(cos(a) * 0.38, 1.85, sin(a) * 0.38)
		var fg = SB.sand(SB._tube([Vector3.ZERO, Vector3(cos(a) * 0.25, 0.45, sin(a) * 0.25), Vector3(cos(a) * 0.3, 0.85, sin(a) * 0.3)], [0.11, 0.09, 0.05], SAND, 8, 2, true, true), {"tint": SAND})
		fg.position = base
		root.add_child(fg)
		fingers.append([fg, a])
	root.scale = Vector3(1, 0.05, 1)
	var tw = root.create_tween()
	tw.tween_property(root, "scale", Vector3.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	SB.grains(host, g + Vector3.UP * 0.2, {"n": 60, "life": 0.7, "r": 0.8, "dir": Vector3.UP, "spread": 45.0, "v0": 2.0, "v1": 5.0, "g": Vector3(0, -9.0, 0)})
	# parmaklar içe kapanır (kavrar)
	for e in fingers:
		var fg: Node3D = e[0]
		var a: float = e[1]
		var ax := Vector3(-sin(a), 0, cos(a))
		var ft = fg.create_tween()
		ft.tween_interval(0.16)
		ft.tween_property(fg, "basis", Basis(ax, -1.25), 0.1)
	if tg.has_method("apply_status"):
		tg.apply_status("bind", 0.45)
	# yere çarpar
	var w = weakref(tg)
	who.get_tree().create_timer(0.32).timeout.connect(func():
		if not is_instance_valid(root):
			return
		var st = root.create_tween()
		st.tween_property(root, "rotation:x", -1.2, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		SB.crumble(host, root, 0.2, 0.4)
		var t2 = w.get_ref()
		var at: Vector3 = (t2.global_position if t2 != null and is_instance_valid(t2) else g)
		SB.ground(host, Vector3(at.x, Game.ground_height(at.x, at.z), at.z), 1.6, 0, 2.0)
		SB.grains(host, at + Vector3.UP * 0.3, {"n": 80, "life": 0.8, "r": 1.0, "dir": Vector3.UP, "spread": 70.0, "v0": 2.0, "v1": 6.0, "g": Vector3(0, -10.0, 0)})
		if is_instance_valid(who):
			Combat.hit_sphere(who, at + Vector3.UP * 0.8, 1.7, info))


## Suna Shigure: hedefin tepesinde kum toplanır, sıkıştırılmış kum mermileri yağar
static func shigure(who: Node3D, tg: Node3D, info: Dictionary) -> void:
	var host = who.get_tree().current_scene
	var p0: Vector3 = tg.global_position
	SB.grains(host, p0 + Vector3.UP * 4.5, {"n": 70, "life": 0.5, "r": 1.4, "dir": Vector3.DOWN, "spread": 30.0, "v0": 0.5, "v1": 1.5, "g": Vector3(0, -2.0, 0)})
	for k in 7:
		var off = Vector3(randf_range(-1.1, 1.1), 0, randf_range(-1.1, 1.1))
		who.get_tree().create_timer(0.12 + k * 0.05).timeout.connect(func():
			if not is_instance_valid(who):
				return
			var b = SB.sand(SB._ball(0.3, 20 + k), {"tint": SAND})
			b.scale = Vector3.ONE * 0.28
			var top: Vector3 = p0 + off + Vector3.UP * 4.3
			SB._put(host, b, top)
			var gy := Game.ground_height(top.x, top.z)
			var bt = b.create_tween()
			bt.tween_property(b, "global_position", Vector3(top.x, gy + 0.15, top.z), 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			bt.tween_callback(func():
				SB.grains(host, b.global_position, {"n": 24, "life": 0.5, "r": 0.3, "dir": Vector3.UP, "spread": 70.0, "v0": 1.5, "v1": 4.0, "g": Vector3(0, -10.0, 0)})
				var inf2: Dictionary = info.duplicate()
				inf2["dmg"] = float(info.get("dmg", 5.0)) / 4.0
				Combat.hit_sphere(who, b.global_position + Vector3.UP * 0.5, 1.0, inf2))
			SB.crumble(host, b, 0.22, 0.3))
