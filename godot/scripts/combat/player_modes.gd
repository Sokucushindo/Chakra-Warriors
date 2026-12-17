class_name PlayerModes
extends Node
## Oyuncunun özel modları: Dōjutsu (V), Sekiz Kapı (B), Sennin Modu (Z), Kuyruklu Canavar (X),
## Baika boyutu, Suika (su beden) ve mühür örme modu (G basılı + 1..9,0,-,=).

const SEAL_KEYS = [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0, KEY_MINUS, KEY_EQUAL]

var c: PlayerCombat
var p: Player
var dojutsu = false   # eski alan (Eyes.active ile senkron)
var eyes: Eyes
var cloak: BeastCloak   # jinchūriki modları (X)
var gates = 0
var sage = false
var sage_t = 0.0
var beast = false
var beast_t = 0.0
var beast_cd = 0.0
var size = 1.0
var size_t = 0.0
var seal_mode = false
var seal_seq: Array = []
var auras := {}
var markers := {}
var marker_t = 0.0
var training = false
var training_t = 0.0
var sage_kind = ""          # aktif sennin modunun sözleşmesi (kurbağa/yılan/sümüklü)
var train_contract = ""
var train_energy = 0.0      # 0..1.2 doğa enerjisi (0.85-1.0 arası bırakınca denge)
var stone_t = 0.0           # taşa dönüşme süresi
var sage_marks := {}
var sage_mark_t = 0.0
var gather_t = -1.0
var mode_held := -1.0       # B basılı süresi (Modlar)
var base_radius = 0.38
var base_height = 1.8


func setup(combat: PlayerCombat) -> void:
	c = combat
	p = combat.p
	base_radius = p.radius
	base_height = p.height
	Progress.clan_unlocks.call_deferred(false)
	eyes = Eyes.new()
	eyes.name = "Eyes"
	add_child(eyes)
	eyes.setup.call_deferred(combat)
	cloak = BeastCloak.new()
	cloak.name = "BeastCloak"
	add_child(cloak)
	cloak.setup(combat)


func clan() -> String:
	return Game.profile.get("clan", "none")


# ------------------------------------------------------------------ girdi (PlayerCombat'tan çağrılır)
## true dönerse girdi tüketilmiştir
func handle_input(e: InputEvent) -> bool:
	if e.is_action_pressed("seal_mode"):
		seal_mode = true
		seal_seq.clear()
		Hud.msg("MÜHÜR MODU: 1-9, 0, -, = ile mühür yap, G'yi bırakınca jutsu", Color(1, 0.9, 0.6), 2.0)
		return true
	if e.is_action_released("seal_mode") and seal_mode:
		seal_mode = false
		_finish_seals()
		return true
	if seal_mode:
		if e is InputEventKey and e.pressed and not e.echo:
			var i = SEAL_KEYS.find(e.physical_keycode)
			if i >= 0 and i < Data.seals.size():
				seal_seq.append(Data.seals[i])
				Sfx.play("seal", p.global_position, 1.0 + seal_seq.size() * 0.04)
				p.model.overlay.set_pose("seal", 1.0)
				Hud.msg("Mühürler: " + " - ".join(seal_seq), Color(1, 0.9, 0.7), 2.0)
				return true
		return e is InputEventKey
	if eyes and eyes.handle_input(e):
		dojutsu = eyes.active
		return true
	if e.is_action_pressed("gates"):   # B: Modlar sekmesinde seçili mod (dokun: aç / kademe, basılı: kapat)
		mode_held = 0.0
		return true
	if e.is_action_released("gates") and mode_held >= 0.0:
		var h := mode_held
		mode_held = -1.0
		if h < 0.45:
			LazyFx.g("Modes").tap()
		return true
	# 2026-12-08: X (pelerin) ve Z (Sennin) kalktı — ikisi de B'nin (Modlar) kopyasıydı; kademe atlama B'ye dokunarak,
	# zihin dünyası / kusursuz jinchūriki doğrudan dönüşümü mod kapalıyken B basılı
	if cloak and cloak.handle_input(e):
		return true
	return false


# ------------------------------------------------------------------ mühür örme
func _finish_seals() -> void:
	p.model.overlay.set_pose("seal", 0.0)
	if seal_seq.is_empty():
		return
	var pr = Game.profile
	var found = ""
	var known: Array = []   # bu diziyle eşleşen bilinen teknikler
	var learnable = ""
	for jid in Data.jutsu.keys():
		if jid.begins_with("_"):
			continue
		var j: Dictionary = Data.jutsu[jid]
		if j.get("seals", []) == seal_seq:
			if jid in pr["learned"]:
				known.append(jid)
			elif learnable == "" and _can_discover(j):
				learnable = jid
	if known.size() == 1:
		found = known[0]
	elif known.size() > 1:
		# aynı mühür dizisini paylaşan birden çok teknik: çubuğa (yuvalara) takılı olan seçilir, yoksa ilki
		for sj in pr.get("slots", []):
			if sj != null and String(sj) in known:
				found = String(sj)
				break
		if found == "":
			found = known[0]
	if found != "":
		# normal atışla aynı yol: bekleme, şart (sennin modu vb.), kaynak (taijutsu = stamina), ustalık; yalnız bedel %30 indirimli
		c.begin_cast(found, true)
	elif learnable != "":
		Hud.banner("YENİ JUTSU KEŞFETTİN!", Data.jutsu[learnable]["name"], Color(0.6, 1, 0.7))
		Progress.learn(learnable, false)
	else:
		Hud.msg("Mühürler bir şey oluşturmadı... (%s)" % " - ".join(seal_seq), Color(0.8, 0.8, 0.8))
	seal_seq.clear()


func _can_discover(j: Dictionary) -> bool:
	var pr = Game.profile
	if int(pr["level"]) < int(j.get("level", 1)) or LazyFx.g("Gear").eff_rank(pr) < int(j.get("rank", 0)):   # kaçakta Bingo sınıfı eşdeğer (S = Kage)
		return false
	if j.get("clan", "") != "" and j["clan"] != pr.get("clan", ""):
		return false
	var el = j.get("element", "")
	if el != "" and not el in pr.get("elements", []):
		return false
	# görev/hoca ile öğrenilenler mühürle keşfedilemez
	var learn = String(j.get("learn", ""))
	return learn in ["element", "scroll", "academy", "clan"] or learn.begins_with("trainer")


# ------------------------------------------------------------------ Dōjutsu (V)
func toggle_dojutsu() -> void:
	var cl = clan()
	if not cl in ["uchiha", "hyuga"]:
		Hud.msg("Klanının bir göz tekniği (dōjutsu) yok.", Color(0.8, 0.8, 0.8))
		return
	if int(Game.profile["level"]) < 2:
		Hud.msg("Gözlerin henüz uyanmadı (Güç 2).", Color(0.8, 0.8, 0.8))
		return
	dojutsu = not dojutsu
	var base_eye: Array = Data.clans.get(cl, {}).get("eye", [0.2, 0.2, 0.2])
	if dojutsu:
		exclusive("eyes")
		dojutsu = true
		Sfx.play("genjutsu", p.global_position, 1.6, 0.6)
		if cl == "uchiha":
			p.model.set_eye_color(Color(0.9, 0.05, 0.08))
			Combat.base_time_scale = 0.8
			Combat.self_slow = true
			Hud.msg("SHARINGAN: hareketleri yavaş görüyorsun, darbelerden kaçabilirsin", Color(1, 0.4, 0.4))
			if Game.world:
				Game.world.env.set_tint(Color(0.9, 0.1, 0.1, 0.08))
		else:
			p.model.set_eye_color(Color(0.97, 0.97, 1.0))
			Hud.msg("BYAKUGAN: duvarların ardını görüyorsun", Color(0.85, 0.9, 1))
			if Game.world:
				Game.world.env.set_tint(Color(0.6, 0.7, 1.0, 0.1))
	else:
		_end_dojutsu()


func _end_dojutsu() -> void:
	dojutsu = false
	var base_eye: Array = Data.clans.get(clan(), {}).get("eye", [0.2, 0.2, 0.2])
	p.model.set_eye_color(Color(base_eye[0], base_eye[1], base_eye[2]))
	Combat.base_time_scale = 1.0
	Combat.self_slow = false
	if Game.world:
		Game.world.env.set_tint(Color(0, 0, 0, 0))
	for k in markers.keys():
		if is_instance_valid(markers[k]):
			markers[k].queue_free()
	markers.clear()


func _update_byakugan() -> void:
	# duvar arkasından görünen işaretler
	for f in get_tree().get_nodes_in_group("fighters"):
		if not Combat.hostile(p, f) or f.is_dead() or f.get("team") == "dummy":
			continue
		if f.global_position.distance_to(p.global_position) > 90.0:
			continue
		if not markers.has(f.get_instance_id()):
			var l = Label3D.new()
			l.text = "◆"
			l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			l.no_depth_test = true
			l.fixed_size = true
			l.pixel_size = 0.002
			l.font_size = 48
			l.modulate = Color(0.75, 0.85, 1.0, 0.9)
			l.outline_size = 8
			f.add_child(l)
			l.position = Vector3(0, f.height * 0.6, 0)
			markers[f.get_instance_id()] = l



func next_gate() -> void:
	if not LegendPaths.joined("kapi"):
		Hud.msg("Sekiz Kapı'yı açmayı bir usta öğretmeli: Sekiz Kapı Yolu'nu bul (Tab > Yollar, Güç 8+ söylenti).", Color(0.8, 0.8, 0.8))
		return
	if gates == 8:
		return   # Ölüm Kapısı açıldı: geri dönüş yok (kapanmaz)
	if gates == 7:
		# 8. kapı — Ölüm Kapısı (kanon, Guy): açan kırmızı buhar saçar, Kage'leri aşan güç kazanır; süresi dolunca bedeni kül olur
		Hud.dialog("Ölüm Kapısı", "Sekizinci kapı, Ölüm Kapısı. Açarsan kanın buhar olup kaynar, gücün her şeyi aşar: Sekizō ve Yagai yalnız bu kapıda yapılır. Ama kapı bir kez açıldı mı kapanmaz; dövüşün sonunda bedenin kül olur ve ölürsün.", [
			{"label": "Ölüm Kapısı'nı aç", "cb": func(): _open_death_gate()},
			{"label": "Kapıları kapat", "cb": func():
				gates = 0
				Buffs.remove("gates")
				_set_aura("gates", null)
				_gate_look(0)
				Hud.msg("Kapılar kapandı.", Color(0.8, 0.9, 0.8))}])
		return
	gates += 1
	if gates > 7:
		gates = 0
		Buffs.remove("gates")
		_set_aura("gates", null)
		_gate_look(0)
		Hud.msg("Kapılar kapandı.", Color(0.8, 0.9, 0.8))
		return
	var names = ["", "1. Kapı: Açılış Kapısı!", "2. Kapı: Dinlenme Kapısı!", "3. Kapı: Yaşam Kapısı!", "4. Kapı: Acı Kapısı!",
		"5. Kapı: Sınır Kapısı!", "6. Kapı: Görüş Kapısı!", "7. Kapı: Şaşkınlık Kapısı!"]
	var gm = LazyFx.g("Stats").skill(Game.profile, "gates")  # ustalık: daha güçlü kapılar, daha az beden yükü
	if gates == 1:
		exclusive("gates")
	Buffs.add("gates", 9999.0, {"speed": 1.0 + gates * 0.08 * (1.0 + gm), "melee": 1.0 + gates * 0.18 * (1.0 + gm)})
	_gate_look(gates)
	_gate_burst(gates)
	# 2026-12-09 kullanıcı: "animedeki gibi Lee tarzı elle açılış": kollar yüzün önünde çaprazlanır, çökülür, yumruklar sıkılıp
	# kollar yana açılırken bağırılır (Sekiz Kapı jutsusunun koreografisi, CastAnim)
	if p.get("model") and p.combat and p.combat.action in ["", "guard"]:
		CastAnim.play(p, "hachimon_tonko_no_jin")
	# kapı aurası + açılış şok dalgası/halka/moloz (kullanıcının sevdiği asıl kapı efektleri)
	_set_aura("gates", [Color(0.3, 1.0, 0.5), Color(0.4, 0.9, 1.0), Color(0.2, 0.6, 1.0), Color(0.35, 1.0, 0.45), Color(0.3, 0.95, 0.4),
		Color(0.25, 0.9, 0.35), Color(0.4, 0.85, 1.0)][gates - 1], 0.9 + gates * 0.3)
	if gates >= 4:
		VFX.shockwave(p.global_position + Vector3.UP * 0.2, Color(0.4, 1.0, 0.5), 8.0 + gates * 2.0, 0.5, true)
		VFX.debris(p.global_position, Color(0.55, 0.45, 0.35), 10 + gates * 4, 8.0)
		VFX.cracks(p.global_position, 2.0 + gates * 0.6)
	FX.ring(p.global_position + Vector3.UP * 0.2, Color(0.4, 1.0, 0.6), 6.0 + gates * 2.0, 0.4)
	Hud.banner("HACHIMON", names[gates], Color(0.4, 1.0, 0.6))
	if Game.world:
		Game.world.env.add_shake(0.3 * gates)


const DEATH_GATE_TIME := 45.0
var _red_steam: Node3D = null
var _red_t := 0.0


## 8. kapı: kırmızı buhar (Sekizō/Yagai açılır), devasa güç; DEATH_GATE_TIME sonra beden kül olur (ölüm)
func _open_death_gate() -> void:
	gates = 8
	var gm = LazyFx.g("Stats").skill(Game.profile, "gates")
	Buffs.add("gates", 9999.0, {"speed": 2.0 * (1.0 + gm * 0.5), "melee": 3.2 * (1.0 + gm * 0.5), "armor": 0.55})
	_gate_look(8)
	_gate_burst(7)
	_set_aura("gates", Color(1.0, 0.22, 0.15), 3.6)
	p.set_meta("death_gate_until", Time.get_ticks_msec() + int(DEATH_GATE_TIME * 1000.0))
	VFX.shockwave(p.global_position + Vector3.UP * 0.2, Color(1.0, 0.3, 0.2), 26.0, 0.6, true)
	VFX.debris(p.global_position, Color(0.55, 0.45, 0.35), 40, 12.0)
	VFX.cracks(p.global_position, 9.0)
	Hud.banner("HACHIMON", "8. Kapı: Ölüm Kapısı!  — Sekizō ve Yagai açıldı (%d sn)" % int(DEATH_GATE_TIME), Color(1.0, 0.25, 0.2))
	if Game.world:
		Game.world.env.add_shake(2.5)
		Game.world.env.screen_flash(0.4)
	# kızıl buhar (kanon): bedeni saran kırmızı chakra katmanı (duman bulutu DEĞİL — kullanıcı: duman efekti her şeye konmasın)
	if is_instance_valid(_red_steam):
		FX.stop_aura(_red_steam)
	_red_steam = FX.chakra_aura(p, Color(1.0, 0.22, 0.16), 1.0, Color(1.0, 0.62, 0.52))
	var st = {"t": 0.0}
	var tm = Timer.new()
	tm.wait_time = 0.12
	p.add_child(tm)
	tm.timeout.connect(func():
		st["t"] += 0.12
		if not is_instance_valid(p) or p.hp <= 0.0 or gates != 8:
			tm.queue_free()
			return
		if st["t"] >= DEATH_GATE_TIME:
			tm.queue_free()
			_death_gate_end())
	tm.start()


func _death_gate_end() -> void:
	gates = 0
	Buffs.remove("gates")
	_set_aura("gates", null)
	_gate_look(0)
	p.remove_meta("death_gate_until")
	if is_instance_valid(_red_steam):
		FX.stop_aura(_red_steam)
	_red_steam = null
	if not is_instance_valid(p) or p.hp <= 0.0 or Cheats.on("nomodecost") or Cheats.on("god"):
		return
	Hud.banner("ÖLÜM KAPISI", "Bedenin dayanamadı; kül olup dağıldın...", Color(0.7, 0.2, 0.2))
	LazyFx.g("Journal").add("Ölüm Kapısı'nı açtım. Bedenim kül oldu.", "milestone")
	p.hp = 0.0
	if not LazyFx.g("ClanMech").try_extra_life():
		Progress.on_player_died()


## Kapı şartı olan teknikler (kanon): Asakujaku 6., Hirudora 7., Sekizō/Yagai 8. kapı açıkken
const GATE_NEED := {"asakujaku": 6, "hirudora": 7, "sekizo": 8, "yagai": 8}


# ------------------------------------------------------------------ Sennin Modu (Z): sözleşmeye özel
const SAGE_FX := {
	"kurbağa": {"mods": {"melee": 1.3, "jutsu": 1.25, "speed": 1.1, "armor": 0.88, "reach": 1.4}, "col": Color(1.0, 0.6, 0.15), "visual": 1,
		"desc": "Kurbağa Kata: görünmez menzil, güçlü vuruşlar, chakra algısı"},
	"yılan": {"mods": {"melee": 1.2, "jutsu": 1.18, "speed": 1.2, "armor": 0.85}, "col": Color(0.7, 0.4, 0.95), "visual": 2,
		"desc": "Yılan hızı ve yenilenme, zehirli vuruşlar"},
	"sümüklü": {"mods": {"melee": 1.15, "jutsu": 1.2, "armor": 0.8}, "col": Color(0.5, 0.95, 0.6), "visual": 3,
		"desc": "Hızlı iyileşme, chakra yenilenmesi, dayanıklılık"},
}


func sage_contracts() -> Array:
	LazyFx.g("Contracts").ensure()
	var out = []
	for id in Game.profile.get("contracts", {}):
		if Game.profile["contracts"][id].get("sage", false):
			out.append(id)
	if out.is_empty() and "sage" in Game.profile.get("skills", []):
		out.append("kurbağa")
	return out


func toggle_sage() -> void:
	var list = sage_contracts()
	if list.is_empty():
		Hud.msg("Sennin Modu için bir sözleşme diyarında doğa enerjisi eğitimi gerekli (Kurbağa Dağı, Yılan Mağarası, Sümüklüböcek Ormanı).", Color(0.9, 0.8, 0.5))
		return
	if sage:
		_end_sage()
		return
	if c.action != "" or gather_t >= 0.0:
		return
	var a = LazyFx.g("Contracts").active()
	sage_kind = a if a in list else list[0]
	# doğa enerjisini topla: kıpırdamadan bekle (hareket edersen bozulur)
	gather_t = 0.0
	c.action = "cast"
	c.t = -10.0
	p.model.play("crouch", 0.15)
	Hud.msg("Doğa enerjisini topluyorsun... kıpırdama!", SAGE_FX[sage_kind]["col"], 1.5)


## Güç modları ÜST ÜSTE BİNER (kullanıcı 2026-11-05: "sannin ve sharinganı aynı anda açabilelim, ama chakra yesin"):
## açılan mod diğerlerini kapatmaz; aynı anda açık her fazladan mod chakra yer (_stack_tick). Eski çağrılar için boş bırakıldı.
func exclusive(_keep: String) -> void:
	pass


## Açık güç modu sayısı: sennin, göz/dōjutsu, Sekiz Kapı, kuyruklu canavar/örtü, mod jutsuları (Buffs.MODE_GROUP)
func active_modes() -> int:
	var n = 0
	if sage:
		n += 1
	if (eyes and eyes.active) or dojutsu:
		n += 1
	if gates > 0:
		n += 1
	if beast or (cloak != null and cloak.level > 0):
		n += 1
	for k in Buffs.active.keys():
		if k in Buffs.MODE_GROUP:
			n += 1
	return n


## Üst üste binen modların bedeli: fazladan her mod saniyede 3 + azami chakranın %1.5'i; chakra biterse hepsi kapanır
func _stack_tick(dt: float) -> void:
	var n = active_modes()
	if n < 2 or Cheats.on("nomodecost"):
		return
	p.chakra -= (n - 1) * (3.0 + p.max_chakra * 0.015) * dt
	if p.chakra <= 0.0:
		p.chakra = 0.0
		close_all("")
		Hud.msg("Chakra tükendi: üst üste açtığın modlar kapandı.", Color(0.8, 0.8, 1), 3.0)


## Bütün güç modlarını kapat (keep hariç)
func close_all(keep: String) -> void:
	if keep != "jutsu":
		Buffs.clear_modes()
	if keep != "sage" and sage:
		_end_sage()
	if keep != "eyes":
		if eyes and eyes.active:
			eyes.toggle()
		if dojutsu:
			_end_dojutsu()
	if keep != "gates" and gates > 0:
		gates = 0
		Buffs.remove("gates")
		_set_aura("gates", null)
		_gate_look(0)
	if keep != "beast" and beast:
		_end_beast()
	if keep != "beast" and cloak != null and cloak.level > 0 and cloak.has_method("deactivate"):
		cloak.deactivate()


func _enter_sage() -> void:
	exclusive("sage")
	gather_t = -1.0
	c.action = ""
	var fx: Dictionary = SAGE_FX.get(sage_kind, SAGE_FX["kurbağa"])
	var m = LazyFx.g("Contracts").mastery(sage_kind)
	sage = true
	sage_t = 999999.0   # süresiz: tuşa tekrar basılana kadar açık (kullanıcı isteği)
	var mods: Dictionary = fx["mods"].duplicate()
	var sp = LazyFx.g("Stats").skill(Game.profile, "sage_power") + LazyFx.g("Mastery").get_v(Game.profile, "senjutsu") * 0.004   # senjutsu ustalığı: 100'de +%40
	for k in ["melee", "jutsu"]:
		if mods.has(k):
			mods[k] = float(mods[k]) * (1.0 + sp)
	Buffs.add("sage", sage_t, mods)
	_set_aura("sage", fx["col"], 1.2)
	if p.model.has_method("set_sage"):
		p.model.set_sage(fx["visual"])
		p.add_look_hook("sage", func(nm, _om):
			if sage and nm.has_method("set_sage"):
				nm.set_sage(fx["visual"]))
	else:
		p.model.set_eye_color(fx["col"])
	Hud.banner(LazyFx.g("Contracts").DEFS.get(sage_kind, {}).get("sage_name", "SENNIN MODU").to_upper(), "%s (süresiz — kapatmak için tekrar bas)" % fx["desc"], fx["col"])
	Sfx.play("levelup", p.global_position, 0.7)
	FX.ring(p.global_position + Vector3.UP * 0.2, fx["col"], 6.0, 0.6)


func _end_sage() -> void:
	sage = false
	p.remove_look_hook("sage")
	Buffs.remove("sage")
	_set_aura("sage", null)
	if p.model.has_method("set_sage"):
		p.model.set_sage(0)
	var base_eye: Array = Data.clans.get(clan(), {}).get("eye", [0.25, 0.45, 0.8])
	if not dojutsu:
		p.model.set_eye_color(Color(base_eye[0], base_eye[1], base_eye[2]))
	for k in sage_marks.keys():
		if is_instance_valid(sage_marks[k]):
			sage_marks[k].queue_free()
	sage_marks.clear()
	Hud.msg("Sennin Modu sona erdi.", Color(0.9, 0.8, 0.6))


## Sözleşme diyarında eğitim: C basılı + kıpırdama; enerji %85-100 iken C'yi bırak = denge.
## %100'ü aşarsa hayvanlaşıp taşa dönersin (kısa süre). 3 başarılı denge = o sözleşmenin Sennin Modu.
func start_sage_training(contract := "kurbağa") -> void:
	training = true
	training_t = 0.0
	train_contract = contract
	train_energy = 0.0
	Hud.banner("SENNİN EĞİTİMİ", "[C] basılı tut, kıpırdama. Enerji %85-100 arasındayken C'yi bırak! Aşarsan taşa dönersin.", LazyFx.g("Contracts").DEFS.get(contract, {}).get("color", Color(1, 0.75, 0.3)))


func _train(dt: float) -> void:
	if stone_t > 0.0:
		stone_t -= dt
		if stone_t <= 0.0:
			p.model.visible = true
			_stone_visual(false)
			Hud.msg("Taşlaşma çözüldü... Bilge seni kurtardı. Tekrar dene.", Color(0.85, 0.85, 0.8))
		return
	var still = p.velocity.length() < 0.5
	if Input.is_action_pressed("charge") and still:
		train_energy += dt * 0.11
		p.model.play("crouch", 0.2)
		var bar = ""
		for i in 20:
			bar += "▮" if i < int(train_energy * 20.0 / 1.2) else "▯"
		Hud.objective_progress("Doğa enerjisi: %d%%  %s  (%%85-100 arası bırak)" % [int(train_energy * 100.0), bar])
		if train_energy > 1.0:
			# fazla doğa enerjisi: hayvanlaşma ve taşa dönüşme
			stone_t = 4.0
			train_energy = 0.0
			p.input_locked = maxf(p.input_locked, 4.0)
			_stone_visual(true)
			Hud.banner("TAŞA DÖNÜŞÜYORSUN!", "Fazla doğa enerjisi emdin", Color(0.6, 0.6, 0.58))
			Sfx.play("earth", p.global_position, 0.6)
	elif Input.is_action_just_released("charge") and train_energy > 0.05:
		# sayaç kalıcı olmalı: şelaledeki bilge, sözleşmesi imzalanmamış oyuncuyu da eğitir — eskiden kaydı olmayan
		# sözleşmenin geçici boş sözlüğüne yazılıyor, sayaç hep 1/3'te kalıyordu (Discord, 2026-11-29)
		var cons: Dictionary = Game.profile.get("contracts", {})
		var cs: Dictionary
		if cons.has(train_contract):
			cs = cons[train_contract]
		else:
			if not Game.profile.has("sage_free"):
				Game.profile["sage_free"] = {}
			if not Game.profile["sage_free"].has(train_contract):
				Game.profile["sage_free"][train_contract] = {"sage_trials": 0}
			cs = Game.profile["sage_free"][train_contract]
		if train_energy >= 0.85:
			cs["sage_trials"] = int(cs.get("sage_trials", 0)) + 1
			Hud.msg("Denge sağlandı! (%d/3)" % cs["sage_trials"], Color(0.6, 1, 0.6))
			FX.ring(p.global_position + Vector3.UP * 0.2, Color(1, 0.8, 0.3), 4.0, 0.5)
			Sfx.play("seal", p.global_position, 1.2)
			if int(cs["sage_trials"]) >= 3:
				training = false
				cs["sage"] = true
				if not "sage" in Game.profile["skills"]:
					Game.profile["skills"].append("sage")
				if Data.jutsu.has("sennin_modo") and not "sennin_modo" in Game.profile["learned"]:
					Progress.learn("sennin_modo", false)
				Hud.banner(LazyFx.g("Contracts").DEFS[train_contract]["sage_name"].to_upper() + " AÇILDI", "Tab > Modlar'dan seç, [B] ile doğa enerjisini kullan. Bilgeden sennin sanatlarını öğren.", Color(1, 0.75, 0.3))
				Sfx.play("levelup")
				Game.save_game()
		else:
			Hud.msg("Yetersiz doğa enerjisi (%d%%). Tekrar dene." % int(train_energy * 100.0), Color(0.9, 0.8, 0.6))
		train_energy = 0.0
	elif not still:
		train_energy = maxf(0.0, train_energy - dt * 0.4)


func _stone_visual(on: bool) -> void:
	var m = StandardMaterial3D.new()
	m.albedo_color = Color(0.55, 0.55, 0.52)
	m.roughness = 1.0
	for mi in p.model.find_children("*", "MeshInstance3D", true, false):
		if on:
			mi.set_meta("pre_stone", mi.material_override)
			mi.material_override = m
		elif mi.has_meta("pre_stone"):
			mi.material_override = mi.get_meta("pre_stone")
			mi.remove_meta("pre_stone")
	if on:
		p.model.anim.pause()
	else:
		p.model.anim.play()


var _sense_t := 0.0
func _sage_tick(dt: float) -> void:
	if gather_t >= 0.0:
		if p.velocity.length() > 1.0:
			gather_t = -1.0
			c.action = ""
			Hud.msg("Kıpırdadın, doğa enerjisi dağıldı!", Color(1, 0.6, 0.4))
			return
		gather_t += dt
		var need = maxf(0.6, 1.6 - LazyFx.g("Contracts").mastery(sage_kind) / 400.0)
		if gather_t >= need:
			_enter_sage()
		return
	if not sage:
		return
	_sense_t -= dt
	if _sense_t <= 0.0:   # kanon: Bilge Modu algısı, 60 m içindeki düşmanlar işaretlenir
		_sense_t = 1.0
		for e in LazyFx.g("PathJutsu").get_pinst().enemies_near(p, p.global_position, 60.0):
			if e.has_method("apply_status"):
				e.apply_status("marked", 1.3)
	p.chakra = minf(p.max_chakra, p.chakra + (14.0 if sage_kind == "sümüklü" else 6.0) * dt)
	if sage_kind == "yılan":
		p.hp = minf(p.max_hp, p.hp + 6.0 * dt)
	elif sage_kind == "sümüklü":
		p.hp = minf(p.max_hp, p.hp + 12.0 * dt)
	elif sage_kind == "kurbağa":
		# chakra algısı: yakındaki düşmanları işaretle
		sage_mark_t -= dt
		if sage_mark_t <= 0.0:
			sage_mark_t = 0.6
			for f in get_tree().get_nodes_in_group("fighters"):
				if Combat.hostile(p, f) and not f.is_dead() and f.global_position.distance_to(p.global_position) < 80.0 and not sage_marks.has(f.get_instance_id()):
					var l = Label3D.new()
					l.text = "◈"
					l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
					l.no_depth_test = true
					l.fixed_size = true
					l.pixel_size = 0.002
					l.font_size = 44
					l.modulate = Color(1.0, 0.6, 0.15, 0.9)
					f.add_child(l)
					l.position = Vector3(0, f.height * 0.6, 0)
					sage_marks[f.get_instance_id()] = l


# ------------------------------------------------------------------ Kuyruklu Canavar (X)
func beast_key() -> void:
	if not "jinchuriki" in Game.profile.get("skills", []):
		Hud.msg("İçinde mühürlü bir canavar yok... (Raijū'yu yen)", Color(0.7, 0.8, 1))
		return
	if not beast:
		beast = true
		beast_t = 25.0
		exclusive("beast")
		Buffs.add("beast", 25.0, {"melee": 1.45, "speed": 1.2, "armor": 0.75, "jutsu": 1.15})
		_set_aura("beast", Color(0.45, 0.75, 1.0), 1.8)
		p.model.set_eye_color(Color(0.6, 0.9, 1.0))
		Hud.banner("KUYRUKLU CANAVAR MODU", "Raijū'nun chakra pelerini!", Color(0.5, 0.8, 1))
		Sfx.play("roar", p.global_position)
		FX.ring(p.global_position + Vector3.UP * 0.3, Color(0.5, 0.8, 1.0), 14.0, 0.5)
		if Game.world:
			Game.world.env.add_shake(1.0)
		return
	if beast_cd > 0.0:
		Hud.msg("Canavar bombası hazırlanıyor (%.1f)" % beast_cd, Color(0.6, 0.8, 1))
		return
	if p.chakra < 40.0:
		Hud.msg("Yeterli chakra yok!", Color(0.5, 0.8, 1))
		return
	p.chakra -= 40.0
	beast_cd = 6.0
	Jutsu.beast_bomb(p, c._auto_target(40.0))


func _end_beast() -> void:
	beast = false
	Buffs.remove("beast")
	_set_aura("beast", null)
	var base_eye: Array = Data.clans.get(clan(), {}).get("eye", [0.25, 0.45, 0.8])
	if not dojutsu:
		p.model.set_eye_color(Color(base_eye[0], base_eye[1], base_eye[2]))
	Hud.msg("Chakra pelerini söndü.", Color(0.7, 0.8, 1))


# ------------------------------------------------------------------ boyut (Baika): model + kapsül hitbox birlikte
func set_size(s: float, dur: float) -> void:
	size = s
	size_t = dur
	p.model.scale = Vector3.ONE * s * float(p.model.age_scale)   # yaş ölçeği korunur (çocuk karakter Baika bitince yetişkin boyuna dönüyordu)
	p.radius = base_radius * s
	p.height = base_height * s
	var cs: CollisionShape3D = null
	for ch in p.get_children():
		if ch is CollisionShape3D:
			cs = ch
			break
	if cs:
		var cap: CapsuleShape3D = cs.shape
		cap.radius = p.radius
		cap.height = p.height
		cs.position.y = p.height * 0.5
	Combat.fit_body(p)   # fizik kapsülü (iç) + hurtbox (dış) yeni boya
	p.cam_dist = 5.5 * maxf(1.0, s * 0.8)
	p.cam_range = Vector2(2.2 * maxf(1.0, s * 0.6), 14.0 * maxf(1.0, s * 0.8))
	p.cam_giant = s > 3.0


# ------------------------------------------------------------------ hasar kancası: true = darbe tamamen önlendi
func on_player_hit(info: Dictionary) -> bool:
	Combat.larch_counter(p, info)   # Karamatsu: yakın dövüş saldıranı kendini saplar
	# Iburi (kanon): duman hâlindeyken rüzgâr bedeni dağıtır — ölümcül zayıflık
	if String(info.get("element", "")) == "fuuton" and (Buffs.has("kemuri_tai") or p.has_meta("ibushimi")):
		info["dmg"] = float(info.get("dmg", 0.0)) * 4.0 + 30.0
		info["pierce_guard"] = true
		Combat.popup_text(p.global_position + Vector3.UP * 2.4, "Rüzgâr dumanı dağıttı!", Color(0.85, 0.9, 1.0))
	elif Buffs.has("kemuri_tai") and (info.get("melee", false) or info.get("blade", false) or info.get("weapon", false)):   # duman: fiziksel darbe içinden geçer
		return true
	if Jutsu.preta_absorbs(p, info):   # Gakidō: Fūjutsu Kyūin bariyeri ninjutsuyu emer
		return true
	# Shikotsumyaku (kanon yetenek): çelikten sert kemikler — fiziksel darbe azalır (düşman Kaguya da aynı)
	if LazyFx.g("ClanMech").clan() == "kaguya" and String(info.get("element", "")) == "":
		info["dmg"] = float(info.get("dmg", 0.0)) * 0.8
	# Hōzuki (kanon): beden darbe anında kendiliğinden sıvılaşır — fiziksel darbe içinden geçer (su harcar); raiton suyu iletir
	if LazyFx.g("ClanMech").clan() == "hozuki" and not Buffs.has("suika"):
		var hel = String(info.get("element", ""))
		if hel in ["raiton", "ranton", "jinton"]:
			info["dmg"] = float(info.get("dmg", 0.0)) * 1.5
			Combat.popup_text(p.global_position + Vector3.UP * 2.2, "Su beden elektriği iletti!", Color(1, 1, 0.4))
			return false
		var pr = Game.profile
		if hel == "" and float(pr.get("su", LazyFx.g("ClanMech").SU_MAX)) >= LazyFx.g("ClanMech").SUIKA_HIT_COST and not info.get("sealed", false):
			pr["su"] = float(pr.get("su", LazyFx.g("ClanMech").SU_MAX)) - LazyFx.g("ClanMech").SUIKA_HIT_COST
			VFX.splash(p.global_position + Vector3.UP * 1.1, 1.2)
			Jutsu.water_body(p, 0.45, false)   # darbe yeri suya döner (anime)
			Combat.popup_text(p.global_position + Vector3.UP * 2.2, "Suika", Color(0.5, 0.8, 1))
			Sfx.play("water", p.global_position, 1.5, 0.5)
			return true
	if Buffs.has("suika"):
		# su beden: Raiton suyu iletir — iki kat hasar, beden dağılır (zayıflık); ağır darbe yarıya iner; her darbe chakra yer
		var sel = String(info.get("element", ""))
		if sel in ["raiton", "ranton", "jinton"]:
			info["dmg"] = float(info.get("dmg", 0.0)) * 2.0
			Buffs.remove("suika")
			Combat.popup_text(p.global_position + Vector3.UP * 2.2, "Su beden elektriklendi!", Color(1, 1, 0.4))
			if p.has_method("apply_status"):
				p.apply_status("stun", 1.2)
			return false
		var cost = 5.0 + float(info.get("dmg", 0.0)) * 0.25
		if p.chakra < cost:
			Buffs.remove("suika")
			Combat.popup_text(p.global_position + Vector3.UP * 2.2, "Chakra bitti — su beden çözüldü", Color(0.6, 0.75, 1))
			return false
		if info.get("kind", "light") == "heavy":
			info["dmg"] = float(info.get("dmg", 0.0)) * 0.5
			p.chakra -= cost
			return false
		p.chakra -= cost
		FX.burst(p.global_position + Vector3.UP, {"amount": 20, "life": 0.6, "tex": FX.tex_smoke, "add": false, "size": 0.8, "vmin": 2, "vmax": 6, "gravity": Vector3(0, -10, 0),
			"colors": [Color(0.85, 0.95, 1, 1), Color(0.3, 0.6, 1, 0)]})
		Combat.popup_text(p.global_position + Vector3.UP * 2.2, "Su beden!", Color(0.5, 0.8, 1))
		Sfx.play("water", p.global_position, 1.5, 0.6)
		c.invuln = 0.25
		return true
	var predict = eyes != null and eyes.predict_t > 0.0
	var heavy_hit = info.get("kind", "light") == "heavy"
	# 2026-12-01 ölçüm ("%28 diyor, bir skill bile kaçmadı"): jutsu darbelerinin 2/3'ü ağır, Sharingan / Mangekyō ağırı hiç okumuyordu.
	# Şimdi ağır darbe / jutsu: Ebedi tam şans, diğerleri yarı şans (düşman da aynı: Enemy.take_hit)
	if eyes and randf() < (0.6 if predict else eyes.read_vs(info.get("attacker")) * (0.5 if heavy_hit and not eyes.heavy_read() else 1.0)):
		var side = p.global_transform.basis.x * (1.0 if randf() < 0.5 else -1.0)
		p.global_position += side * 1.6
		Combat.popup_text(p.global_position + Vector3.UP * 2.2, "Okundu!", Color(1, 0.4, 0.4))
		FX.burst(p.global_position + Vector3.UP, {"amount": 10, "life": 0.3, "tex": FX.tex_spark, "size": 0.8, "vmin": 4, "vmax": 8, "colors": [Color(1, 0.4, 0.4, 0.9), Color(1, 0.2, 0.2, 0)]})
		c.invuln = 0.3
		if predict or (info.get("melee", false) and randf() < 0.5):   # kanon: okunan yumruğun boşluğuna karşı vuruş (öngörüde her zaman)
			eyes.counter_strike(info)
		return true
	return false


# ------------------------------------------------------------------ aura yardımcı
## Sekiz Kapı görünümü (anime): 1-2 hafif mavi-beyaz aura; 3+ ten kızarır; 4 mavi damarlar; 6-7 yeşil alev aurası
var _gate_fx: Array = []
## Kanon (Lee / Guy): Yaşam Kapısı'ndan (3) itibaren bütün ten kızarır, kapı yükseldikçe koyulaşır. 2026-12-09 kullanıcı:
## "kızarıklık geçmesin, her yere yayılmıyor" — oran yükseldi; kapılar açık kaldıkça _process yeniden uygular (model yeniden kurulsa da).
const GATE_RED := Color(0.85, 0.25, 0.2)
static func gate_red_k(g: int) -> float:
	return 0.0 if g < 3 else [0, 0, 0, 0.5, 0.6, 0.68, 0.75, 0.82, 0.9][clampi(g, 0, 8)]


func _gate_look(g: int) -> void:
	for n in _gate_fx:
		if is_instance_valid(n):
			if n is GPUParticles3D:
				n.emitting = false
				get_tree().create_timer(1.0).timeout.connect(n.queue_free)
			else:
				n.queue_free()
	_gate_fx.clear()
	_set_aura("gates", null)
	var m = p.get("model")
	if m and m.has_method("set_skin_tint"):
		m.set_skin_tint(GATE_RED, gate_red_k(g))
	if g <= 0:
		return
	if g >= 4 and m:   # kabaran mavi damarlar: kol ve gövdede titreyen ince mavi çizgiler
		for bone in ["LeftUpperArm", "RightUpperArm", "LeftLowerArm", "RightLowerArm", "UpperChest", "Neck"]:
			var arc = Arcs.new()
			arc.color = Color(0.45, 0.65, 1.0)
			arc.glow = 1.5
			arc.radius = 0.18
			arc.count = 3
			arc.segs = 4
			arc.width = 0.012
			var holder = LazyFx.g("PathJutsu").get_pinst().bone_attach(p, bone)
			if holder:
				holder.add_child(arc)
				_gate_fx.append(holder)


## Kapı açılış patlaması (anime): 5 hava sütunu, 6 yerde dönen kaya krateri, 7 hava kubbesi
func _gate_burst(g: int) -> void:
	var at = p.global_position
	var gp_ = Game.jutsu_floor_at(at)
	LazyFx.g("WindFX").blast(at + Vector3.UP * 1.5, 1.5 + g * 0.5, 6 + g * 2, LazyFx.g("WindFX").LINE, false)
	if g >= 5:
		LazyFx.g("WindFX").swirl(gp_, 1.6, 10.0 + g, 0.6, 10, Color(0.85, 0.95, 1.0, 0.9), false)   # yukarı patlayan hava/su sütunu
	if g >= 6:
		LazyFx.g("WindFX").swirl(gp_, 5.0, 2.0, 1.2, 12, Color(0.75, 0.62, 0.45, 0.9), false)   # yerde dönen kaya krateri
		VFX.debris(gp_, Color(0.55, 0.45, 0.35), 12 + g * 3, 8.0)
		VFX.cracks(gp_, 2.0 + g * 0.7)
	if g >= 7:
		LazyFx.g("WindFX").blast(at + Vector3.UP * 1.5, 7.0, 24, Color(0.8, 1.0, 0.85, 0.9), false)
		if Game.world:
			Game.world.env.screen_flash(0.15)


func _set_aura(key: String, col, s := 1.0) -> void:
	if auras.has(key) and is_instance_valid(auras[key]):
		var a: GPUParticles3D = auras[key]
		a.emitting = false
		get_tree().create_timer(1.0).timeout.connect(a.queue_free)
	auras.erase(key)
	if col != null:
		auras[key] = FX.aura(p, col, s, Vector3(0, 0.9, 0), 0.0)


# ------------------------------------------------------------------ güncelleme
func _process(dt: float) -> void:
	if Game.paused or p == null:
		return
	beast_cd -= dt
	var free_modes = Cheats.on("nomodecost")   # hile: mod bedelleri yok
	if dojutsu:
		p.chakra -= 0.0 if free_modes else (3.0 if clan() == "uchiha" else 2.0) * dt
		if p.chakra <= 0.0:
			p.chakra = 0.0
			Hud.msg("Chakra bitti, gözlerin kapandı.", Color(0.8, 0.8, 1))
			_end_dojutsu()
		elif clan() == "hyuga":
			marker_t -= dt
			if marker_t <= 0.0:
				marker_t = 0.5
				_update_byakugan()
	if gates >= 3:   # kızarıklık kapılar açık kaldıkça sürer (yeniden kurulan model / başka ten efekti silmiş olabilir)
		_red_t -= dt
		if _red_t <= 0.0:
			_red_t = 0.5
			var rm = p.get("model")
			var bmm = rm.body_mesh.get_surface_override_material(0) if rm and rm.get("body_mesh") else null
			if bmm is ShaderMaterial and absf(Color(bmm.get_shader_parameter("skin_tint")).a - gate_red_k(gates)) > 0.01:
				rm.set_skin_tint(GATE_RED, gate_red_k(gates))
	if gates > 0 and gates < 8 and not free_modes:   # Ölüm Kapısı can emmez: bedel süre sonunda (beden kül olur)
		# 2026-12-13 oyuncu şikâyeti ("5. kapıda bile ölümcül"): bedel düz can/sn idi (5. kapı 9/sn) -> Güç 8-20 kapı öğrencisinde
		# canın %3/sn'si. Şimdi azami canın yüzdesi: her güçte aynı oran; 5. kapı %0.35/sn (~4 dk'da %10'a), 7. kapı %1.2/sn (~75 sn)
		p.hp -= p.max_hp * [0.0, 0.0006, 0.001, 0.0016, 0.0025, 0.0035, 0.006, 0.012][gates] * dt * maxf(0.3, 1.0 - LazyFx.g("Stats").skill(Game.profile, "gates") * 0.8)
		if p.hp <= p.max_hp * 0.1:
			gates = 0
			Buffs.remove("gates")
			_set_aura("gates", null)
			_gate_look(0)
			Hud.msg("Bedenin dayanamıyor! Kapılar kapandı.", Color(1, 0.5, 0.4))
	_sage_tick(dt)
	_stack_tick(dt)
	if mode_held >= 0.0:
		mode_held += dt
		var M = LazyFx.g("Modes")
		if mode_held >= 0.45 and M.any_on():
			mode_held = -1.0
			M.hold()
		elif mode_held >= 1.0:
			mode_held = -1.0
			if cloak and cloak.beast_id() != "":
				cloak.hold_closed()   # mod kapalı + basılı B: savaşta kusursuz jinchūriki tam dönüşüm, savaş dışında zihin dünyası
	LazyFx.g("Modes").tick(dt)
	if beast:
		beast_t -= dt
		if beast_t <= 0.0:
			_end_beast()
	if size_t > 0.0:
		size_t -= dt
		if size_t <= 0.0:
			FX.smoke_puff(p.global_position + Vector3.UP * 2.0, 2.0, 20)
			set_size(1.0, 0.0)
	if training:
		_train(dt)
