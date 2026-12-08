class_name EnemyArts
extends RefCounted
## Düşmanların "büyük" teknikleri: göz (dōjutsu) sahipleri Genjutsu / Kaiten / Amaterasu / Tsukuyomi kullanır,
## Mangekyō sahipleri can yarıya inince Susanoo (İnsansı) açar; sözleşmeli kaçaklar (meta "contract") zorlanınca çağırma yapar.
## Enemy._physics_process her karede tick() çağırır (yalnız ilgili düşmanlarda maliyet).


static func wants(e: Enemy) -> bool:
	return e.has_meta("eyes") or e.has_meta("contract")


static func tick(e: Enemy, dt: float) -> void:
	if e.dead:
		return
	var cd = float(e.get_meta("ea_cd", 4.0)) - dt
	e.set_meta("ea_cd", cd)
	var t = e.target
	if t == null or not is_instance_valid(t) or t.is_dead() or e.state in ["hitstun", "knockdown", "cast"] or e.has_status("stun") or e.has_status("bind"):
		return
	var d = e.global_position.distance_to(t.global_position)
	# sözleşmeli kaçak: canı %70'in altına inince bir kez çağırma (boss tarzı "kuchiyose" kendi yönetir)
	if e.has_meta("contract") and String(e.arch.get("style", "")) != "kuchiyose" and not e.get_meta("ea_summoned", false) and e.hp < e.max_hp * 0.7 and d < 35.0:
		e.set_meta("ea_summoned", true)
		Combat.popup_text(e.global_position + Vector3.UP * 2.6, "Kuchiyose no Jutsu!", Color(0.85, 0.6, 1.0))
		e.model.play("cast_out", 0.05, 1.0, true)
		Contracts.summon(e, {"id": "kuchiyose"})
		e.set_meta("ea_cd", 4.0)
		return
	if not e.has_meta("eyes"):
		return
	var kind = int(e.get_meta("eyes").get("kind", 0))
	if kind in [4, 5] and not e.has_meta("kamui_user"):
		e.set_meta("kamui_user", ms_style(e) in ["obito", "kakashi"])   # Kamui tarzı Mangekyō: darbeler içinden geçer
	maybe_izanagi(e)
	var eblind = float(e.get_meta("ms_blind", 0.0))
	# Obito tarzı Mangekyō: canı %30'un altına inince Kamui boyutuna kaçar, RETREAT_TIME sonra rakibinin yanında belirir
	# (oyuncunun Kamui Kūkan'ıyla aynı boyut; oyuncu içerideyse orada karşılaşırlar)
	if e.get_meta("kamui_user", false) and kind in [4, 5] and (kind != 4 or eblind < 1.0) and e.hp < e.max_hp * 0.3 			and Game.now() >= float(e.get_meta("kamui_retreat_next", 0.0)) and not e.has_meta("kamui_away"):
		e.set_meta("kamui_retreat_next", Game.now() + KS.RETREAT_CD)
		ms_open(e)
		if kind == 4:
			_ms_strain(e, 0.015)
		KS.retreat(e)
		return
	if kind == 4 and e.has_meta("ea_susanoo") and is_instance_valid(e.get_meta("ea_susanoo")):
		_ms_strain(e, dt * 0.001)   # açık Susanoo düşmanın da gözünü yorar (oyuncuyla aynı kural)
	elif kind == 4 and e.get_meta("ms_open", false):
		_ms_strain(e, dt * 0.0003)   # açık Mangekyō da yorar (oyuncuyla aynı oran)
	# Mangekyō: can yarıya inince Susanoo (kör Mangekyō açamaz)
	# güce takmış kişi beklemez: dövüş ısınınca (can %85) açar. Rinnegan yalnız Ebedi Mangekyō'dan uyandıysa Susanoo verir
	# (kanon: Madara evet, Nagato hayır; oyuncuyla aynı kural Susanoo.max_tier: çift Rinnegan Susanoo açamaz — 2026-12-02 bug)
	var amb = e.has_meta("amb")
	var ems6: bool = kind == 6 and bool(e.get_meta("eyes").get("ems", false))
	if (kind in [4, 5] or ems6) and not e.has_meta("ea_susanoo") and e.hp < e.max_hp * (0.85 if amb else 0.5) and (kind != 4 or eblind < 1.0):
		if kind in [4, 5]:
			ms_open(e)
		_susanoo(e)
	# emrindeki kuyruklu canavarı savaş alanına çağırır (Madara)
	if e.has_meta("amb_ctrl") and e.hp < e.max_hp * 0.9 and float(e.get_meta("amb_sum_cd", 0.0)) <= 0.0 and d < 60.0:
		e.set_meta("amb_sum_cd", 25.0)
		WorldAmbition.summon(e)
	if e.has_meta("amb_sum_cd"):
		e.set_meta("amb_sum_cd", float(e.get_meta("amb_sum_cd")) - dt)
	var sn = e.get_meta("ea_susanoo") if e.has_meta("ea_susanoo") else null
	if sn and is_instance_valid(sn):
		sn.rotation.y = e.facing
		var sc = float(e.get_meta("ea_sus_cd", 2.5)) - dt
		e.set_meta("ea_sus_cd", sc)
		if sc <= 0.0 and sn.tier >= 2 and d < Susanoo.TIER_HEIGHT[sn.tier] * 0.8:   # kaburga: kendi silahıyla dövüşür (oyuncuyla aynı)
			e.set_meta("ea_sus_cd", randf_range(2.5, 4.0))
			var dir = (t.global_position - e.global_position)
			dir.y = 0
			sn.swipe(e, dir.normalized())
	if cd > 0.0:
		return
	match kind:
		1, 3:   # Sharingan / Ketsuryūgan: göz göze gelince genjutsu
			if d < 14.0:
				_gaze(e, t, 1.2, Color(0.9, 0.05, 0.05), "Genjutsu!")
				e.set_meta("ea_cd", randf_range(10.0, 14.0))
		2:   # Byakugan: yakındayken Hakkeshō Kaiten
			if d < 4.5:
				Combat.popup_text(e.global_position + Vector3.UP * 2.4, "Hakkeshō Kaiten!", Color(0.85, 0.9, 1.0))
				FX.ring(e.global_position + Vector3.UP * 1.0, Color(0.85, 0.92, 1.0), 4.5, 0.5)
				var dir = (t.global_position - e.global_position).normalized()
				Combat.hit_sphere(e, e.global_position + Vector3.UP, 3.5, {"dmg": 14.0 * e.power, "knock": 16.0, "launch": 5.0, "kind": "heavy", "dir": dir})
				e.set_meta("ea_cd", randf_range(8.0, 11.0))
		6:   # Rinnegan Tendō (oyuncuyla aynı çekirdek ve aynı 5 sn dolum): yakında Shinra Tensei, uzakta Banshō Ten'in
			if Jutsu.tendo_wait(e) <= 0.0 and String(e.get_meta("pain_path", "tendo")) == "tendo":   # Pein bedeni: yalnız Tendō iter / çeker
				if d < 8.0:
					Combat.popup_text(e.global_position + Vector3.UP * 2.6, "Shinra Tensei!", Color(0.85, 0.97, 0.9))
					Jutsu.j_shinra_tensei(e, t)
					e.set_meta("ea_cd", randf_range(6.0, 9.0))
				elif d < 28.0:
					Combat.popup_text(e.global_position + Vector3.UP * 2.6, "Banshō Ten'in!", Color(0.85, 0.97, 0.9))
					Jutsu.bansho_core(e, t, 30.0)
					e.set_meta("ea_cd", randf_range(6.0, 9.0))
		4, 5:   # Mangekyō: Amaterasu (uzak) / Tsukuyomi (yakın); Mangekyō (Ebedi değil) her kullanımda gözünü yorar
			if kind == 4 and eblind >= 1.0:
				if d < 14.0:
					_gaze(e, t, 1.2, Color(0.9, 0.05, 0.05), "Genjutsu!")   # kör Mangekyō: yalnız sıradan Sharingan genjutsusu
					e.set_meta("ea_cd", randf_range(10.0, 14.0))
				return
			ms_open(e)
			if kind == 4:
				_ms_strain(e, 0.03)
			# göz teknikleri Mangekyō tarzına göre (oyuncuyla aynı Eyes.MS_STYLES; 2026-11-27, kullanıcı: "NPC hem Amaterasu hem Kamui
			# kullanıyor"): Kamui tarzı (Obito / Kakashi) Amaterasu / Tsukuyomi kullanmaz; Amaterasu Itachi + Sasuke, Tsukuyomi Itachi
			var sty = ms_style(e)
			if e.get_meta("kamui_user", false):
				if _kamui_react(e, t, d):
					pass   # Kamui: gelen saldırıyı yuttu / Hōshutsu ile geri çıkardı (oyuncuyla aynı kural ve sayılar)
				elif d < (20.0 if sty == "kakashi" else 7.0) and randf() < 0.4:   # Kakashi'nin Kamui'si uzak menzil
					_kamui_pull(e, t)
					e.set_meta("ea_cd", randf_range(14.0, 18.0))
				return
			if not sty in ["itachi", "sasuke"]:
				if d < 12.0 and randf() < 0.4:   # Madara / Shisui: Sharingan genjutsusu (Shisui'de Kotoamatsukami gücünde)
					_gaze(e, t, 2.2 if sty == "shisui" else 1.6, Color(0.7, 0.0, 0.05), "Kotoamatsukami!" if sty == "shisui" else "Genjutsu!")
					e.set_meta("ea_cd", randf_range(12.0, 16.0))
				return
			if sty == "itachi" and d < 9.0 and randf() < 0.45:
				_gaze(e, t, 2.6, Color(0.6, 0.0, 0.05), "Tsukuyomi!")
				if t == Game.player and Game.world:
					Game.world.env.flash_tint(Color(0.55, 0.0, 0.05, 0.5), 1.2)
				e.set_meta("ea_cd", randf_range(14.0, 18.0))
			elif d < 30.0:
				_amaterasu(e, t)
				e.set_meta("ea_cd", randf_range(12.0, 16.0))


const KS = preload("res://scripts/world/kamui_space.gd")


## Düşman Kamui: içine çek (oyuncunun "Kamui: içine çek" göz yeteneğiyle aynı kural): 7 m içindeki hedef girdaba çekilir;
## boss / dev / saldırandan güçlü olan direnir (ağır yara), diğeri boyuta yutulur ve orada tutsak kalır. Oyuncu da çekilir.
static func _kamui_pull(e: Enemy, t: Node3D) -> void:
	Combat.popup_text(e.global_position + Vector3.UP * 2.6, "Kamui!", Color(0.75, 0.6, 0.9))
	e.model.play("cast_out", 0.05, 1.0, true)
	var at = KS.touch_point(e, t)   # oyuncunun yutuşuyla aynı: burgaç dokunulan noktada, beden oraya akar
	t.apply_status("stun", 1.3)
	Sfx.play("kamui_in", at, 1.0)
	if t == Game.player:
		MsArts.kamui_vortex(at, MsArts._hh(t) * 1.6, 1.4, {"pull": 0.5})
		var wp = weakref(t)
		e.get_tree().create_timer(1.15).timeout.connect(func():
			var h = wp.get_ref()
			if h == null or not is_instance_valid(e) or e.dead or h.is_dead():
				return
			if MsArts.pull_player(e):
				return
			_kamui_resist(e, h))
		return
	var weak = t is Enemy and not t.has_meta("boss") and not t.has_meta("teammate") and float(t.size) < 2.5 and Combat.execute_ok(e, t)   # oyuncuyla aynı kural
	if weak:
		KS.swallow(e, t, at, 1.1, func():
			Combat.popup_text(at + Vector3.UP, "Kamui boyutuna çekildi", Color(0.7, 0.55, 0.9))
			t.die({"execute": true, "attacker": e, "kamui": true, "dmg": 9999.0})
			if is_instance_valid(t) and t.is_dead():
				KS.capture(e, t))
		return
	MsArts.kamui_vortex(at, MsArts._hh(t) * 1.4, 1.3, {"pull": 0.5})
	KS.twist_into(t, at, 1.1, false, 0.3)   # direnir: burgaca doğru çekilip geri yaylanır
	var wr = weakref(t)
	e.get_tree().create_timer(1.15).timeout.connect(func():
		var h = wr.get_ref()
		if h == null or not is_instance_valid(e) or e.dead or h.is_dead():
			return
		_kamui_resist(e, h))


## Yapay zekâ Kamui tepkisi (oyuncunun "içine çek" + Kamui: Hōshutsu kurallarıyla aynı): 3 m içinde hedef yokken 8 m içindeki
## düşman mermisini yutar (her mermi için bir kez %60 zar; bekleme çekişle ortak); yuttuğu saldırı ya da kendi tutsağı varsa
## Hōshutsu ile hedefinin üstüne çıkarır (25 chakra, 10 sn). true = bir şey yaptı
static func _kamui_react(e: Enemy, t: Node3D, d: float) -> bool:
	if d > 3.0:
		for pr in e.get_tree().get_nodes_in_group("projectiles"):
			if not is_instance_valid(pr) or pr.get("dead") or pr.get("shooter") == e or pr.has_meta("kamui_roll_%d" % e.get_instance_id()):
				continue
			if pr.global_position.distance_to(e.global_position + Vector3.UP) > 8.0:
				continue
			var sh = pr.get("shooter")
			if sh == null or not is_instance_valid(sh) or not Combat.hostile(e, sh):
				continue
			pr.set_meta("kamui_roll_%d" % e.get_instance_id(), true)
			if randf() < 0.6 and KS.absorb_projectile(e):
				e.model.play("cast_out", 0.05, 1.0, true)
				e.set_meta("ea_cd", randf_range(5.0, 7.0))
				return true
	if Game.now() < float(e.get_meta("kamui_out_next", 0.0)) or e.chakra < 25.0 or d > 25.0 or randf() > 0.35:
		return false
	if KS.release_out(e, t):
		e.chakra -= 25.0
		e.set_meta("kamui_out_next", Game.now() + 10.0)
		e.model.play("cast_out", 0.05, 1.0, true)
		Combat.popup_text(e.global_position + Vector3.UP * 2.6, "Kamui: Hōshutsu!", Color(0.75, 0.6, 0.95))
		e.set_meta("ea_cd", randf_range(6.0, 9.0))
		return true
	return false


static func _kamui_resist(e: Enemy, h: Node3D) -> void:
	Combat.popup_text(h.global_position + Vector3.UP * 2.2, "Direndi!", Color(1, 0.6, 0.5))
	var dir = h.global_position - e.global_position
	dir.y = 0.0
	h.take_hit({"dmg": float(h.get("max_hp")) * 0.25, "kind": "heavy", "knock": 10.0, "attacker": e, "dir": dir.normalized()})


## Düşman Mangekyō'yu açar (oyuncuyla aynı kural: Mangekyō sahibi önce 3 tomoe Sharingan'la dövüşür, Mangekyō tekniği ya da
## Susanoo gerektiğinde gözü döner; açık kaldıkça körlük birikir, kör olunca Sharingan'a döner)
static func ms_open(e: Enemy) -> void:
	if e.get_meta("ms_open", false) or not e.has_meta("eyes"):
		return
	var ey: Dictionary = e.get_meta("eyes")
	var kind = int(ey.get("kind", 0))
	if not kind in [4, 5]:
		return
	e.set_meta("ms_open", true)
	if e.get("model") and e.model.has_method("set_dojutsu_eyes"):
		e.model.set_dojutsu_eyes(kind, int(ey.get("lvl", 3)), kind, int(ey.get("lvl", 3)), false)
	Combat.popup_text(e.global_position + Vector3.UP * 2.7, "Mangekyō!", Color(0.85, 0.05, 0.08))


## Düşman Mangekyō körlüğü (oyuncuyla aynı kural): dolunca Mangekyō teknikleri ve Susanoo kapanır
static func _ms_strain(e: Enemy, amount: float) -> void:
	var b = float(e.get_meta("ms_blind", 0.0))
	var nb = minf(1.0, b + amount)
	e.set_meta("ms_blind", nb)
	if b < 1.0 and nb >= 1.0:
		Combat.popup_text(e.global_position + Vector3.UP * 2.6, "Gözleri karardı!", Color(0.7, 0.2, 0.25))
		e.set_meta("ms_open", false)
		if e.get("model") and e.model.has_method("set_dojutsu_eyes"):
			e.model.set_dojutsu_eyes(1, 3, 1, 3, false)
		var sn = e.get_meta("ea_susanoo") if e.has_meta("ea_susanoo") else null
		if sn and is_instance_valid(sn):
			sn.queue_free()
		e.remove_meta("ea_susanoo")
		e.buffs.erase("susanoo")   # kalkan Susanoo ile söner


## NPC'nin Mangekyō tarzı (oyuncunun Eyes.MS_STYLES tarzlarından biri): göz kaydında varsa o, yoksa kişiye sabit (ad + uid)
static func ms_style(e: Node) -> String:
	if e.has_meta("ms_style"):
		return String(e.get_meta("ms_style"))
	var ey: Dictionary = e.get_meta("eyes", {})
	var st = String(ey.get("ms_style", ""))
	if not Eyes.MS_STYLES.has(st):
		var keys = Eyes.MS_STYLES.keys()
		st = keys[absi(hash(String(e.get("display_name")) + str(e.get_instance_id() if not e.has_meta("world_person") else 0) + String(e.get_meta("world_person", "")))) % keys.size()]
	e.set_meta("ms_style", st)
	return st


## Düşman İzanagi (oyuncuyla aynı kural, kanon): Sharingan sahibi düşman canı %35'in altına inince bir kez,
## bu tekniği biliyorsa (%25, can %20 altı) İzanagi'yi ÖNCEDEN açar — 10 sn içinde ölürse yanılsama; süre bitince gözü kararır
static func maybe_izanagi(e: Enemy) -> void:
	if e.get_meta("izanagi_checked", false) or e.hp > e.max_hp * 0.2:   # ölüme yakın (2026-11-27: %35 -> %20)
		return
	if not e.has_meta("eyes") or not int(e.get_meta("eyes").get("kind", 0)) in [1, 4, 5]:
		return
	e.set_meta("izanagi_checked", true)
	if randf() > 0.25:   # nadiren (%40 -> %25)
		return
	Jutsu.execute(e, "izanagi", null)   # oyuncunun İzanagi jutsusuyla aynı kod


## Düşman Kamui geçirgenliği (oyuncuyla aynı kural): darbe gelince 2.5 sn içinden geçer, sonra katılaşır; 6 sn bekleme.
## Geçirgenken saldıramaz; bitişte katılaşma anı açık (vurulabilir). Körlük biriktirir.
static func kamui_phase(e: Enemy) -> bool:
	if not e.get_meta("kamui_user", false) or float(e.get_meta("ms_blind", 0.0)) >= 1.0:
		return false
	var now = Time.get_ticks_msec()
	if now < int(e.get_meta("kamui_until", 0)):
		MsArts.kamui_ripple(e)   # darbe içinden geçti: yalnız geçtiği yerde küçük burkulma (anime)
		return true
	if now < int(e.get_meta("kamui_next", 0)):
		return false
	ms_open(e)
	e.set_meta("kamui_until", now + 2500)
	e.set_meta("kamui_next", now + 8500)
	_ms_strain(e, 0.012)
	Combat.popup_text(e.global_position + Vector3.UP * 2.6, "Kamui!", Color(0.75, 0.6, 0.9))
	MsArts.kamui_ripple(e)
	if e.model:
		for g in e.model.find_children("*", "GeometryInstance3D", true, false):
			(g as GeometryInstance3D).transparency = 0.55
		e.get_tree().create_timer(2.5).timeout.connect(func():
			if is_instance_valid(e) and e.model:
				for g in e.model.find_children("*", "GeometryInstance3D", true, false):
					(g as GeometryInstance3D).transparency = 0.0)
	return true


static func _gaze(e: Enemy, t: Node3D, stun: float, col: Color, label: String) -> void:
	# ortak genjutsu kapısı (oyuncununkiyle aynı): göz teması, Kyō Tenchi-ten yansıtması, Sharingan direnci
	stun *= Eyes.genjutsu_land(e, t, true)
	if stun <= 0.05:
		return
	t.apply_status("stun", stun)
	FX.ring(t.global_position + Vector3.UP * 1.6, col, 1.6, 0.6, false, (e.global_position - t.global_position).normalized())
	Combat.popup_text(t.global_position + Vector3.UP * 2.2, label, col.lightened(0.3))
	Combat.popup_text(e.global_position + Vector3.UP * 2.4, label, col.lightened(0.3))


## Kara alev: hedefi sarar, uzun süre yakar (oyuncunun Amaterasu'suyla aynı görsel)
static func _amaterasu(e: Enemy, t: Node3D) -> void:
	Combat.popup_text(e.global_position + Vector3.UP * 2.4, "Amaterasu!", Color(0.9, 0.3, 0.35))
	e.model.play("cast_out", 0.05, 1.2, true)
	t.take_hit({"dmg": 12.0 * e.power, "knock": 0.0, "kind": "light", "dir": e.face_dir(), "element": "katon", "attacker": e})
	# oyuncunun Amaterasu'suyla aynı ortak sistem: yer değiştirme / ani atılmayla sıyrılabilirsin
	Amaterasu.ignite(e, t, t.global_position, 6.0, {"dmg": 1.5 * e.power, "knock": 0.0, "kind": "light", "element": "katon", "attacker": e})


## Düşman Susanoo'su: İnsansı kademe; her düşmanda rengi ve yapısı farklı (renk, zırh, yüz, silah, yoğunluk rastgele;
## NPC başına bir kez zar, jutsularındaki Susanoo da aynı). Hasarı azaltır, aralıklarla dev savuruş yapar.
static func _susanoo(e: Enemy) -> void:
	var pr = random_susanoo(e)
	var col: Array = pr["susanoo"]["color"]
	var sn = Susanoo.new()
	sn.name = "Susanoo"
	e.add_child(sn)
	sn.build(pr, int(e.get_meta("sus_tier", 3)), e.model)
	_susanoo_after(e, sn, col)


## NPC'nin rastgele Susanoo'su (renk, kenar, zırh, yüz, silah, yoğunluk): ilk istekte zar atılır, NPC'de saklanır
## (aynı NPC'nin Susanoo'su ve Susanoo jutsuları hep aynı görünür)
static func random_susanoo(n: Node) -> Dictionary:
	if n.has_meta("sus_pr"):
		return n.get_meta("sus_pr")
	var rng = RandomNumberGenerator.new()
	rng.randomize()
	var col: Array = Susanoo.COLORS[rng.randi() % Susanoo.COLORS.size()].duplicate()
	if rng.randf() < 0.5:   # paletin arasından ara tonlar
		var c2: Array = Susanoo.COLORS[rng.randi() % Susanoo.COLORS.size()]
		var k = rng.randf_range(0.2, 0.5)
		for i in 3:
			col[i] = lerpf(col[i], c2[i], k)
	var rim = Color(col[0], col[1], col[2]).lightened(rng.randf_range(0.2, 0.5))
	var pr = {"susanoo": {"color": col, "rim_color": [rim.r, rim.g, rim.b], "armor": rng.randi() % Susanoo.ARMORS.size(), "face": rng.randi() % Susanoo.FACES.size(),
		"weapon": Susanoo.WEAPONS.keys()[rng.randi() % Susanoo.WEAPONS.size()], "wings": false, "mastery": 999.0, "tier_pref": 3,
		"density": rng.randf_range(0.7, 1.4), "glow": rng.randf_range(0.7, 1.5), "flow": rng.randf_range(0.5, 1.8)}}
	n.set_meta("sus_pr", pr)
	return pr


static func _susanoo_after(e: Enemy, sn: Susanoo, col: Array) -> void:
	e.set_meta("ea_susanoo", sn)
	e.arch["guard"] = 0.7   # Susanoo içinde darbeleri çoğunlukla tutar
	# oyuncunun Susanoo'suyla aynı kalkan (kademeye göre canın %50-140'ı, darbe almadan 3 sn sonra yeniden şekillenir)
	e.add_buff("susanoo", 9999.0, {})
	Combat.set_shield(e, "susanoo", e.max_hp * [0.0, 0.5, 0.7, 0.9, 1.1, 1.4][clampi(int(sn.tier), 0, 5)], true)
	var fs = sn.scale
	sn.scale = fs * 0.1
	sn.create_tween().tween_property(sn, "scale", fs, 0.6).set_trans(Tween.TRANS_BACK)
	Hud.banner(e.display_name, "SUSANOO!", Color(col[0], col[1], col[2]).lightened(0.3))
	Sfx.play("susanoo_open", e.global_position, 1.0, 0.9)
