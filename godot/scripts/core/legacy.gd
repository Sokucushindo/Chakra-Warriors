class_name Legacy
extends ScenePoser
## Miras: yolunu mezun olmuş çocuğuna bırakırsın — bundan sonra ONUNLA oynarsın.
## · Tören (sahne): alın koruyucunu çözersin, uzatırsın; çocuğun eğilip alır, alnına bağlar; sarılırsınız.
## · Geçiş: adı, görünüşü, klanı, doğası, rütbesi çocuğundan. Sana kalanlar: evin, paran, eşyaların, öğrettiğin / öğrendiğin
##   teknikler (doğası tutanlar; göz, yol, canavar, sennin teknikleri eski bedende kalır), ustalıklarının %35'i (çocuğun kendi
##   emeğinden az olmamak üzere), kuyruklu canavarın (kanon: çocuğa geçer).
## · Eski sen köyde yaşamaya devam eder: baban / annen olur (ders verir, bento, sofra — Kin). Eşin diğer ebeveynin,
##   anne-baban deden / büyükannen, diğer çocukların kardeşin olur. Dostların seni "onun çocuğu" olarak tanır (bağ yarıya iner).

const KEEP := 0.35

static var cur: Legacy

var id := ""
var v: Node3D
var band: MeshInstance3D
var band_at: Node3D
var _was_phys := true
var death := false       # yaşlılıktan ölüm: tören yok, son nefes + geçiş
var mode := ""           # "duel": seçtiğin güçlü birine son düello / "self": Sakumo'nun yolu (2026-12-06 Discord lazimlo.png)
var killer_pid := ""


static func pr() -> Dictionary:
	return Game.profile


static func block() -> String:
	if Orgs.is_rogue():
		return "Kaçak hayatında devredecek bir yol yok."
	if Kage.is_kage():
		return "Kage görevini bırakmadan yolunu devredemezsin."
	if not Missions.active().is_empty() or int(ChuninExam.stage) != 0 or Exams.cur != "":
		return "Önce elindeki işi bitir."
	return ""


## Mezun çocuğunla konuşurken
static func opts(fid: String, node: Node) -> Array:
	var f: Dictionary = Friends.all().get(fid, {})
	if not f.get("child", false) or String(f.get("status", "")) != "" or node == null or node.get("interior") == true or is_instance_valid(cur):
		return []
	return [{"label": "Yolumu sana bırakıyorum... (miras)", "cb": func(): ask(fid, node)},
		{"label": "Yolumun sonu... (son düello / Sakumo'nun yolu)", "cb": func(): end_menu(fid, node, false)}]


static func ask(fid: String, node: Node) -> void:
	var f: Dictionary = Friends.all()[fid]
	var b = block()
	if b != "":
		Hud.dialog(String(f["name"]), b, [])
		return
	var nm = String(f["name"])
	Hud.dialog("Miras", "Alın koruyucunu %s'e (bu isimle anılacak: %s) bırakırsan bundan sonra ONUNLA oynarsın. Sen köyde yaşamaya devam edersin, ama artık sahne onundur.\n\nOna geçenler: evin, paran, eşyaların, doğası tutan tekniklerin, ustalıklarının bir kısmı.\nSende kalanlar: gözlerin, yol / sennin tekniklerin, rütben.\n\nBu kararın geri dönüşü yok." % [nm.split(" ")[-1], nm], [
		{"label": "Evet — yolumu ona bırakıyorum", "cb": func(): start(fid, node)},
		{"label": "Henüz değil", "cb": func(): pass}])


static func start(fid: String, node: Node) -> void:
	if is_instance_valid(cur) or node == null or not is_instance_valid(node):
		return
	var s = Legacy.new()
	s.id = fid
	s.v = node
	cur = s
	Friends.inst().get_parent().add_child(s)


# ====================================================================== yaşlılıktan ölüm
## Yolu devralacak çocuk: mezun, hayatta, köyde; en yakın olan
static func heir() -> String:
	var hs = Lineage.heirs()
	return String(hs[0]) if not hs.is_empty() else ""


## Yolu devralabilecekler: yaşayan çocuklar + torunlar (ve onların çocukları); bağı yüksek olan önde
static func heir_pool() -> Array:
	var all: Dictionary = Friends.all()
	var o: Array = all.keys().filter(func(k): return String(all[k].get("status", "")) == "" and (all[k].get("child", false) or int(all[k].get("gen", 0)) >= 2))
	o.sort_custom(func(a, b): return Lineage.gen_of(all[a]) < Lineage.gen_of(all[b]) or (Lineage.gen_of(all[a]) == Lineage.gen_of(all[b]) and int(all[a].get("bond", 0)) > int(all[b].get("bond", 0))))
	return o


## Ölümde mirasçı seçimi (2026-12-09 kullanıcı: "seçelim çocuğu veya torunu"): tek kişiyse sormadan; birden fazlaysa pencere.
## on_pick(heir_id) seçilince çağrılır. Kimse yoksa false.
static func choose_heir(why_text: String, on_pick: Callable) -> bool:
	var hs: Array = heir_pool()
	if hs.is_empty():
		return false
	if hs.size() == 1:
		on_pick.call(String(hs[0]))
		return true
	var L = LazyFx.g("Lang")
	var opts: Array = []
	for hid in hs:
		var hf: Dictionary = Friends.all()[hid]
		var g := Lineage.gen_of(hf)
		var rel: String = L.t(("Kızın" if Lineage.fem(hf) else "Oğlun") if g <= 1 else ("Torunun" if g == 2 else "Torununun çocuğu"))
		opts.append({"label": "%s — %s (%d %s, %s, %s %d)" % [String(hf["name"]), rel, int(Aging.person_years(hf)), L.t("yaş"), Friends.rank_label(hf), L.t("Güç"), int(hf.get("pupil_lv", hf.get("level", 1)))],
			"cb": func(): on_pick.call(String(hid))})
	Hud.dialog(L.t("Yolun Mirasçısı"), "%s\n\n%s" % [why_text, L.t("Alın koruyucun kime geçecek? Yolu sürdürecek kişiyi seç.")], opts)
	return true


## Ironman: savaşta ölen karakterin yolu çocuğuna geçer (sahne yok; ölüm ara sahnesinin karanlığında çağrılır)
static func fallen(h: String) -> void:
	var pl = Game.player
	var p = pr()
	if pl == null or not Friends.all().has(h):
		return
	var old_name = String(p.get("name", ""))
	var yrs = int(Aging.player_years())
	var kid_years = Aging.person_years(Friends.all()[h])
	var was_kage = Kage.is_kage()
	var home = Progress.home()
	var was_iron := bool(p.get("ironman", false))   # 2026-12-09 kullanıcı: mirasçı kendiliğinden Ironman olmaz; oyuncu ne seçtiyse o sürer
	var me_id = Legacy.inherit(h)
	var me: Dictionary = Friends.all()[me_id]
	Aging.set_years(me, float(yrs))
	me["status"] = "öldü"
	me["party"] = false
	me["title"] = _late_title(me)
	Friends.log_event(me, "%d yaşında, savaşta öldü" % yrs)
	Aging.set_years(p, kid_years)
	p.erase("life")
	p["body"] = {"fat": 0.0, "mus": 0.0}
	p["ironman"] = was_iron
	_clear_end_flags(p)   # inherit zaten temizler; açık olsun diye
	if Orgs.is_rogue():
		Orgs.flags()["rogue"] = false
		Orgs.flags().erase("hideout")
		Orgs.state()["bounty"] = 0
	if was_kage:
		Kage.succeed(home, "%s savaşta öldü" % old_name)
	pl.rebuild_model()
	pl.apply_profile_stats()
	Progress.on_power_changed()
	Journal.add("%s savaşta düştü. Alın koruyucusu artık bende." % old_name, "milestone")
	Game.save_game()


static func _die_with(h: String) -> void:
	if is_instance_valid(cur) or not Friends.all().has(h):
		return
	var s = Legacy.new()
	s.id = h
	s.death = true
	cur = s
	Friends.inst().get_parent().add_child(s)


## Aging her birkaç saniyede çağırır (ömrün son 3 yılından itibaren)
static func old_age(y: float, life: float) -> void:
	if is_instance_valid(cur) or Game.player == null:
		return
	var p = pr()
	if not p.has("flags"):
		p["flags"] = {}
	var fl: Dictionary = p["flags"]
	if p.get("jubi_jinchuriki", false):
		return   # On Kuyruk jinchūrikisinin bedeni yaşlılıktan ölmez (kanon: Hagoromo, Madara)
	var h = heir()
	if y < life:
		if not fl.get("old_warned", false):
			fl["old_warned"] = true
			Hud.banner("ÖMRÜN SONBAHARI", "Nefesin eskisi gibi değil. Yolunu bırakacağın kişiyi düşünme vakti." if h != "" else "Nefesin eskisi gibi değil. Yolunu bırakacak bir çocuğun yok.", Color(0.85, 0.8, 0.7))
			Journal.add("Yaş %d. Vücudum artık eskisi gibi değil; ömrümün sonbaharındayım." % int(y), "milestone")
		return
	if h == "":
		if not fl.get("old_noheir", false):
			fl["old_noheir"] = true
			Hud.msg("Ömrün doldu sayılır, ama yolunu bırakacak mezun bir çocuğun yok. İnatla yaşamaya devam ediyorsun.", Color(0.85, 0.8, 0.7), 7.0)
		return
	var pl = Game.player
	if not Missions.active().is_empty() or int(ChuninExam.stage) != 0 or Exams.cur != "" or Interiors.inst.inside != "" or not pl.grounded 			or pl.combat.action != "" or pl.hp < pl.max_hp * 0.6 or pl.get("scene_hold") or float(pl.input_locked) > 0.0 or Hud.dialog_open():
		return   # iş / dövüş ortasında değil: sakin bir anda
	# yolun sonu (2026-12-06 Discord lazimlo.png): ömür dolunca bir kez sorulur — doğal son nefes, emeklilik, son düello, Sakumo'nun yolu.
	# Seçim yapılmazsa 10 dk sonra doğal son nefes; son düelloya yola çıkmışsan beden düelloyu bekler.
	var now := Time.get_unix_time_from_system()
	if not pr().get("last_duel", {}).is_empty():
		return
	if not fl.has("end_asked"):
		fl["end_asked"] = now
		end_menu(h, null, true)
		return
	if not fl.get("end_natural", false) and now - float(fl["end_asked"]) < 600.0:
		return
	var hs = Lineage.heirs()
	if hs.size() == 1:
		_die_with(h)
		return
	# birden fazla çocuk: yolu kime bırakacağını sen seçersin
	var opts = []
	for hid in hs:
		var hf: Dictionary = Friends.all()[hid]
		var fam = ""
		if not Lineage.spouse_entry(hf).is_empty():
			fam = ", evli" + (", %d çocuk" % Lineage.kid_entries(hf).size() if not Lineage.kid_entries(hf).is_empty() else "")
		opts.append({"label": "%s (%d yaş, %s, Güç %d%s)" % [String(hf["name"]), int(Aging.person_years(hf)), Friends.rank_label(hf), int(hf.get("pupil_lv", 1)), fam],
			"cb": func(): _die_with(String(hid))})
	Hud.dialog("Son Nefes", "Ömrün doldu; gözlerin kapanmadan önce çocukların başucunda. Alın koruyucunu hangisine uzatıyorsun?", opts)


# ====================================================================== yolun sonu: seçenekler (lazimlo.png)
## Menü: emekli ol (miras töreni: eski sen evde yaşar), son düello (seni yenebilecek birini seç: o seni öldürür, çocuğunun intikam
## hedefi olur), Sakumo'nun yolu (kendi canına kıyarsın; evdeyse çocuğun seni bulur ve bu onda iz bırakır). old: ömür doldu sorusu
static func end_menu(h: String, node, old: bool) -> void:
	var b = block()
	if b != "" and not old:
		Hud.dialog("Yolun Sonu", b, [])
		return
	if not Friends.all().has(h):
		return
	var nm := String(Friends.all()[h]["name"])
	var opts: Array = []
	if old:
		opts.append({"label": "Ailemin başucunda, son nefesimi bekleyerek", "cb": func(): pr()["flags"]["end_natural"] = true})
	if is_instance_valid(node):
		opts.append({"label": "Emekli ol: alın koruyucunu %s'e bırak, evde yaşa" % nm.split(" ")[-1], "cb": func(): ask(h, node)})
	elif old:
		opts.append({"label": "Emekli ol: alın koruyucunu %s'e bırak, evde yaşa" % nm.split(" ")[-1], "cb": func(): _retire_call(h)})
	opts.append({"label": "Son düello: beni yenebilecek birini seç", "cb": func(): _duel_pick(h)})
	opts.append({"label": "Sakumo'nun yolu: kendi sonumu kendim seçerim", "cb": func(): _self_ask(h)})
	var txt := ("Ömrün doldu. Nefesin kısalıyor, ellerin titriyor. Son sayfayı nasıl yazacaksın?" if old else "Yolunun sonunu sen seçersin. Hangisi olursa olsun, alın koruyucun %s'e geçer." % nm)
	Hud.dialog("Yolun Sonu", txt, opts)


## Emeklilik (ömür dolunca sorulduğunda): mirasçı yanına gelir, miras töreni başlar
static func _retire_call(h: String) -> void:
	var pl = Game.player
	if pl == null:
		return
	var at: Vector3 = pl.global_position + pl.face_dir() * 2.2
	at.y = Game.ground_height(at.x, at.z)
	var n = Friends.inst()._spawn_npc(h, at, false)
	if n == null:
		return
	ask(h, n)


## Son düello: dünyanın gerçek güçlü ninjaları (seni yenebilecek olanlar). Düello o kişinin yaşadığı yerde: köyünün dışındaki yol ağzı.
static func _duel_pick(h: String) -> void:
	var me_lv := int(pr().get("level", 1))
	var cands: Array = []
	var all_p: Array = WorldPeople.all().values().filter(func(q): return WorldPeople.alive(q) and WorldDay.friend_of(String(q["id"])) == "" and not Game.village(String(q.get("village", ""))).is_empty())
	all_p.sort_custom(func(x, y): return int(x["level"]) > int(y["level"]))
	for q in all_p:
		if int(q["level"]) >= int(me_lv * 0.9):
			cands.append(q)
		if cands.size() >= 5:
			break
	if cands.is_empty():
		cands = all_p.slice(0, 3)
	if cands.is_empty():
		Hud.dialog("Son Düello", "Seni yenebilecek kimse kalmamış. Belki de sonun kılıçla gelmeyecek.", [])
		return
	var opts: Array = []
	for q in cands:
		var who: String = ("Nukenin" if WorldPeople.is_rogue(q) else "%s, %s" % [WorldPeople.vname(String(q["village"])), WorldPeople.RANK_NAMES[clampi(int(q["rank"]), 0, 3)]])
		var pid := String(q["id"])
		opts.append({"label": "%s — %s (Güç %d)" % [String(q["name"]), who, int(q["level"])], "cb": func(): _duel_set(h, pid)})
	Hud.dialog("Son Düello", "Kime meydan okuma mektubu yollarsın? Seni yenecek kadar güçlü olmalı; düello onun yurdunun kıyısında olur.", opts)


static func _duel_set(h: String, pid: String) -> void:
	var q: Dictionary = WorldPeople.get_p(pid)
	var v: Dictionary = Game.village(String(q.get("village", "")))
	if q.is_empty() or v.is_empty() or Game.player == null:
		return
	var c := Vector2(float(v["x"]), float(v["y"]))
	var me := Game.to_map(Game.player.global_position)
	var dir := (me - c).normalized() if me.distance_to(c) > 1.0 else Vector2(0, 1)
	var at: Vector3 = Game.from_map(c + dir * (float(v["r"]) + 70.0))
	at = Missions.ceremony_site(at, 10.0, 250.0)
	at.y = Game.ground_height(at.x, at.z)
	pr()["last_duel"] = {"pid": pid, "heir": h, "at": [at.x, at.y, at.z]}
	Game.profile["waypoint"] = [at.x, at.y, at.z, "Son düello: %s" % String(q["name"])]
	Game.profile["track"] = "waypoint"
	Hud.objective_changed()
	Hud.dialog(String(q["name"]), "\"Mektubunu okudum. %s'in dışında, yol ağzında bekliyorum. Gel; sonunu bir savaşçı gibi karşıla.\"" % WorldPeople.vname(String(q["village"])), [])
	Journal.add("%s'e son düello mektubu yolladım. Beni yol ağzında bekliyor." % String(q["name"]), "milestone")


## Journal her 2 sn çağırır: düello yerine varınca sahne başlar
static func duel_tick() -> void:
	var d = pr().get("last_duel")
	if not d is Dictionary or (d as Dictionary).is_empty() or is_instance_valid(cur) or Game.player == null:
		return
	var q: Dictionary = WorldPeople.get_p(String(d.get("pid", "")))
	if q.is_empty() or not WorldPeople.alive(q) or not Friends.all().has(String(d.get("heir", ""))):
		pr().erase("last_duel")
		Hud.msg("Düello yapılamaz: rakibin ya da mirasçın artık yok.", Color(0.85, 0.8, 0.7), 5.0)
		return
	var at := Vector3(float(d["at"][0]), float(d["at"][1]), float(d["at"][2]))
	var pl = Game.player
	if pl.global_position.distance_to(at) > 30.0 or Hud.dialog_open() or not Missions.active().is_empty() or Interiors.inst.inside != "" or not pl.grounded or not pl.is_physics_processing() or pl.input_locked > 0.0:
		return
	var s = Legacy.new()
	s.id = String(d["heir"])
	s.mode = "duel"
	s.killer_pid = String(d["pid"])
	cur = s
	Friends.inst().get_parent().add_child(s)


static func _self_ask(h: String) -> void:
	Hud.dialog("Sakumo'nun Yolu", "Hatake Sakumo, \"Konoha'nın Beyaz Dişi\", sonunu kendisi seçti; oğlu onu evde buldu ve o günü hiç unutmadı.\n\nEvindeysen çocuğun seni bulur; bu onda ömür boyu bir iz bırakır. Geri dönüşü yok.", [
		{"label": "Evet. Sonumu kendim seçiyorum.", "cb": func(): _self_start(h)},
		{"label": "Hayır", "cb": func(): pass}])


static func _self_start(h: String) -> void:
	if is_instance_valid(cur) or not Friends.all().has(h):
		return
	var s = Legacy.new()
	s.id = h
	s.mode = "self"
	cur = s
	Friends.inst().get_parent().add_child(s)


## Geçişin ortak kısmı (son düello / Sakumo'nun yolu): kayıt çocuğa döner, eski sen ölü aile kaydı. Dönüş: eski senin kayıt kimliği
func _pass_on(why: String) -> String:
	var p = pr()
	var old_name := String(p.get("name", ""))
	var yrs := int(Aging.player_years())
	var kid_years: float = Aging.person_years(Friends.all()[id])
	var was_kage: bool = Kage.is_kage()
	var home := Progress.home()
	var me_id = Legacy.inherit(id)
	var me: Dictionary = Friends.all()[me_id]
	Aging.set_years(me, float(yrs))
	me["status"] = "öldü"
	me["party"] = false
	me["title"] = _late_title(me)
	Friends.log_event(me, "%d yaşında, %s" % [yrs, why])
	Aging.set_years(p, kid_years)
	p.erase("life")
	p["body"] = {"fat": 0.0, "mus": 0.0}
	_clear_end_flags(p)
	if Orgs.is_rogue():
		Orgs.flags()["rogue"] = false
		Orgs.flags().erase("hideout")
		Orgs.state()["bounty"] = 0
	if was_kage:
		Kage.succeed(home, "%s %s" % [old_name, why])
	return me_id


func _new_body(kid_pos: Vector3, look_to: Vector3) -> void:
	var pl = Game.player
	pl.global_position = kid_pos + Vector3.UP * 0.05
	pl.velocity = Vector3.ZERO
	pl.rebuild_model()
	pl.apply_profile_stats()
	pl.hp = pl.max_hp
	pl.chakra = pl.max_chakra
	Progress.on_power_changed()
	_look_at(pl, look_to)


## Son düello sahnesi: rakip yol ağzında bekler; kısa söz, çarpışma, son darbe. Rakip gider; yol çocuğa geçer, katil onun hedefi olur.
func _duel_scene() -> void:
	var pl = Game.player
	var q: Dictionary = WorldPeople.get_p(killer_pid)
	var old_name := String(pr().get("name", ""))
	var kid_short := String(Friends.all()[id]["name"]).split(" ")[-1]
	var fd: Vector3 = pl.face_dir()
	var old_pos: Vector3 = pl.global_position
	var e = Enemy.new()
	e.setup(WorldPeople.arch_of(q))
	e.team = "neutral"
	Friends.inst().get_tree().current_scene.add_child(e)
	var kp: Vector3 = old_pos + fd * 7.0
	kp.y = Game.ground_height(kp.x, kp.z)
	e.global_position = kp
	e.set_physics_process(false)
	WorldPeople.after_spawn(e, q)
	await _wait(0.2)
	if is_instance_valid(e.nameplate):
		e.nameplate.visible = false   # sahnede ad yazısı yok
	var right: Vector3 = fd.cross(Vector3.UP).normalized()
	_cine_on()
	_look_at(e, old_pos)
	_look_at(pl, kp)
	e.model.play("idle", 0.2)
	pl.model.play("idle", 0.2)
	_cam_shot(old_pos - fd * 3.5 + right * 2.0 + Vector3.UP * 1.8, (old_pos + kp) * 0.5 + Vector3.UP * 1.2)
	Hud.banner("SON DÜELLO", "%s — %s" % [old_name, String(q["name"])], Color(0.95, 0.75, 0.55))
	await _wait(2.2)
	_say(e, "Demek geldin, %s. Sonunu kendin seçtin." % old_name.split(" ")[-1], 3.0)
	await _wait(3.0)
	await _tell("Yaşlı bir kurt kendi avcısını seçer. Gel.", 3.0)
	# çarpışma: iki kez karşılıklı, üçüncüde rakip açığı bulur
	for k in 3:
		var mid: Vector3 = old_pos.lerp(kp, 0.5)
		_cam_shot(mid + right * (4.5 if k % 2 == 0 else -4.5) + Vector3.UP * 1.6, mid + Vector3.UP * 1.1)
		var pa: Vector3 = mid - fd * 0.7
		var ka: Vector3 = mid + fd * 0.7
		_go_w(pl, pa, 9.0)
		await _go_w(e, ka, 9.0)
		_look_at(pl, ka)
		_look_at(e, pa)
		if k < 2:
			pl.model.play("hook" if k == 0 else "jab", 0.05, 1.2, true)
			e.model.play("block", 0.05, 1.0, true)
			Sfx.play("hit_heavy", mid + Vector3.UP, 0.5, 0.9)
			await _wait(0.55)
			e.model.play("jab" if k == 0 else "hook", 0.05, 1.3, true)
			pl.model.play("hit", 0.05, 1.0, true)
			Sfx.play("hit_heavy", mid + Vector3.UP, 0.55, 0.8)
			await _wait(0.7)
			old_pos = pa
			kp = ka
			_go_w(pl, pa - fd * 2.2, 6.0)
			await _go_w(e, ka + fd * 2.2, 6.0)
			old_pos = pl.global_position
			kp = e.global_position
		else:
			pl.model.play("jab", 0.05, 0.8, true)
			await _wait(0.25)
			_cine_k = 0.45
			e.model.play("slash_c" if String(e.look.get("weapon_r", "")) != "" else "hook", 0.03, 1.4, true)
			Sfx.play("hit_heavy", mid + Vector3.UP, 0.7, 0.6)
			await _wait(0.3)
			pl.model.play("hit_heavy", 0.03, 0.8, true)
			await _wait(0.6)
	# son: diz çöker, son söz, düşer
	old_pos = pl.global_position
	_cam_shot(old_pos + right * 2.4 + fd * 0.9 + Vector3.UP * 1.0, old_pos + Vector3.UP * 0.7)
	pl.model.play("a/Fixing_Kneeling", 0.15, 1.0, true)
	Sfx.play("heartbeat", old_pos, 0.65, 0.7)
	await _wait(1.0)
	pl.model.play("a/Fixing_Kneeling", 0.12, 0.1)
	await _tell("%s... güçlü ol." % kid_short, 3.0)
	e.model.play("idle", 0.5)
	_say(e, "İyi dövüştün. Adın unutulmayacak.", 3.0)
	await _wait(1.6)
	pl.model.play("death", 0.35, 0.55, true)
	_go_w(e, e.global_position + fd * 14.0, 1.3)   # katil sırtını dönüp yürür gider
	_cine_k = 0.85
	await _wait(2.6)
	await Interiors.inst._fade(1.0, 1.6)
	# geçiş: yol çocuğa; katil onun hedefi (rakip sistemi: yıllar sonra karşısına çıkar)
	var heir_short := kid_short
	var me_id := _pass_on("son düelloda %s'in elinde öldü" % String(q["name"]))
	var me_word := "annemi" if String(Friends.all()[me_id].get("kin", "")) == "anne" else "babamı"
	var killer_kind := "rogue" if WorldPeople.is_rogue(q) else String(q.get("village", "rogue"))
	pr()["rival"] = {"name": String(q["name"]), "kind": killer_kind, "element": String(q.get("element", "")), "lv": int(q["level"]), "wins": 1, "t": 900.0,
		"pid": killer_pid, "parent": old_name, "parent_word": me_word}
	q["foe_of_player"] = old_name
	WorldPeople.log_event(q, "%s'i son düelloda öldürdü" % old_name)
	var at_home := Game.to_map(old_pos).distance_to(Vector2(float(Game.village(Progress.home()).get("x", 0)), float(Game.village(Progress.home()).get("y", 0)))) < float(Game.village(Progress.home()).get("r", 300)) + 60.0
	if is_instance_valid(e):
		e.queue_free()
	_new_body(old_pos - fd * 2.0, old_pos)
	var body = Friends.inst()._spawn_npc(me_id, old_pos, false)
	body.set_physics_process(false)
	body.display_override = old_name
	if body.name_tag:
		body.name_tag.visible = false
	body.model.play("death", 0.0, 1.0, true)
	body.model.anim.seek(body.model.anim.current_animation_length - 0.02, true)
	Journal.add("%s, %s'i son düelloda öldürdü. O yüzü bir gün yeniden göreceğim." % [String(q["name"]), old_name], "rival")
	Game.save_game()
	_cam_shot(pl.global_position - fd * 2.6 + right * 1.4 + Vector3.UP * 1.7, old_pos + Vector3.UP * 0.4)
	await _wait(1.0)
	_cine_k = 0.35
	await Interiors.inst._fade(0.0, 1.6)
	Hud.banner("İNTİKAM YEMİNİ", "%s — %s'in yolu sende. %s'i unutma." % [String(pr()["name"]), old_name.split(" ")[-1], String(q["name"])], Color(1.0, 0.45, 0.35))
	_pose(pl, "bow", {"anim": "idle", "len": 2.6})
	await _wait(2.8)
	_clear_pose(pl)
	_cine_off()
	var b2 = body
	Friends.inst().get_tree().create_timer(40.0, false).timeout.connect(func():
		if is_instance_valid(b2):
			b2.queue_free())
	if at_home:
		pass   # cenaze köyün kendi akışında (Friends: ölü aile kaydı)


## Sakumo'nun yolu: sessizce oturur, son sözler, kararma (yöntem gösterilmez). Evdeyse çocuk eve gelir ve onu bulur (tanık: iz kalır).
func _self_scene() -> void:
	var pl = Game.player
	var old_name := String(pr().get("name", ""))
	var kid_short := String(Friends.all()[id]["name"]).split(" ")[-1]
	var fd: Vector3 = pl.face_dir()
	var right: Vector3 = fd.cross(Vector3.UP).normalized()
	var old_pos: Vector3 = pl.global_position
	var witness := _at_home() or Interiors.inst.inside.begins_with("home")
	_cine_on()
	pl.model.play("idle", 0.3)
	_pose(pl, "rest", {"anim": "idle", "sit": "seiza"})
	_cam_shot(old_pos + fd * 3.0 + right * 1.2 + Vector3.UP * 1.2, old_pos + Vector3.UP * 0.7)
	Hud.banner("SESSİZLİK", "%s, son kez ellerine bakıyor." % old_name, Color(0.8, 0.8, 0.85))
	await _wait(3.0)
	await _tell("Taşıyamadım... bu yükü artık taşıyamıyorum.", 3.2)
	await _tell("%s... affet beni." % kid_short, 3.0)
	_cam_shot(old_pos - fd * 4.0 + right * 2.6 + Vector3.UP * 2.4, old_pos + Vector3.UP * 0.6)
	_cine_k = 0.85
	Sfx.play("heartbeat", old_pos, 0.55, 0.5)
	await _wait(2.4)
	await Interiors.inst._fade(1.0, 2.2)
	_clear_pose(pl)
	var me_id := _pass_on("kendi canına kıydı")
	var me_word := "Annemi" if String(Friends.all()[me_id].get("kin", "")) == "anne" else "Babamı"
	_new_body(old_pos - fd * 1.6, old_pos)
	var body = Friends.inst()._spawn_npc(me_id, old_pos, false)
	body.set_physics_process(false)
	body.display_override = old_name
	if body.name_tag:
		body.name_tag.visible = false
	body.model.play("a/Fixing_Kneeling", 0.0, 1.0, true)
	body.model.anim.seek(1.6, true)
	body.model.play("a/Fixing_Kneeling", 0.0, 0.0)   # öne eğilmiş, kıpırtısız
	if witness:
		# kanon (Kakashi): çocuk babasını bulur; bu onu değiştirir — kurallara sıkı sıkı bağlı, duygularını saklayan biri olur
		pr()["scar"] = {"kind": "sakumo", "parent": old_name, "t": Time.get_unix_time_from_system()}
		Journal.add("%s eve döndüğümde buldum. O günü hiç unutmayacağım. Bir daha kuralları çiğnemeyeceğim." % me_word, "milestone")
	else:
		Journal.add("%s kendi sonunu seçti; haberini uzakta aldım." % old_name, "milestone")
	Game.save_game()
	_cam_shot(pl.global_position - fd * 2.0 + right * 1.2 + Vector3.UP * 1.6, old_pos + Vector3.UP * 0.5)
	await _wait(1.0)
	_cine_k = 0.4
	await Interiors.inst._fade(0.0, 2.0)
	if witness:
		Hud.banner("YARA", "%s babasını / annesini buldu. Bu gün onu değiştirecek." % String(pr()["name"]).split(" ")[-1], Color(0.75, 0.78, 0.9))
		await _tell("...%s?" % ("Anne" if me_word == "Annemi" else "Baba"), 2.6)
		pl.model.play("a/Fixing_Kneeling", 0.3, 1.0, true)
		await _wait(3.0)
	else:
		Hud.banner("YENİ NESİL", "%s — %s'in yolu artık sende" % [String(pr()["name"]), old_name.split(" ")[-1]], Color(0.85, 0.8, 0.7))
		await _wait(2.6)
	pl.model.play("idle", 0.3)
	_cine_off()
	var b2 = body
	Friends.inst().get_tree().create_timer(40.0, false).timeout.connect(func():
		if is_instance_valid(b2):
			b2.queue_free())


func _last_breath() -> void:
	var pl = Game.player
	var p = pr()
	var old_name = String(p.get("name", ""))
	var yrs = int(Aging.player_years())
	var cf: Dictionary = Friends.all()[id]
	var kid_short = String(cf["name"]).split(" ")[-1]
	var was_kage = Kage.is_kage()
	var home = Progress.home()
	var me_word = "Anne" if String(p.get("gender", "m")) == "f" else "Baba"
	var old_pos: Vector3 = pl.global_position
	var fd: Vector3 = pl.face_dir()
	var right: Vector3 = fd.cross(Vector3.UP).normalized()
	_cine_on()
	pl.model.play("idle", 0.3)
	_pose(pl, "tired", {"anim": "idle"})   # eller dizde, soluk soluğa
	_cam_shot(old_pos + fd * 3.4 + right * 1.6 + Vector3.UP * 1.5, old_pos + Vector3.UP * 1.2)
	Hud.banner("SON NEFES", "%s, %d yaşında. Dizlerin tutmuyor; gözünün önünde koca bir ömür." % [old_name, yrs], Color(0.85, 0.8, 0.7))
	Sfx.play("heartbeat", old_pos, 0.7, 0.8)
	await _wait(3.4)
	# --- aile başucuna gelir (yalnız köyündeysen: uzakta, yolda ölen yalnız ölür)
	var heir_n: Villager = null
	var spouse_n: Villager = null
	var kids_n: Array = []
	if _at_home():
		heir_n = _family(id, old_pos + fd * 1.15, old_pos + fd * 9.0 + right * 3.0)
		var sid = Friends.spouse_id()
		if sid != "" and Friends.all().has(sid) and String(Friends.all()[sid].get("status", "")) == "":
			spouse_n = _family(sid, old_pos + right * 1.1 + fd * 0.35, old_pos + right * 9.0 - fd * 2.0)
		var k := 0
		for oid in Friends.all():
			var of: Dictionary = Friends.all()[oid]
			if oid != id and of.get("child", false) and String(of.get("status", "")) == "" and k < 2:
				kids_n.append(_family(oid, old_pos - right * (1.1 + k * 0.7) + fd * (0.5 + k * 0.5), old_pos - right * 9.0 + fd * (3.0 + k)))
				k += 1
		_cam_shot(old_pos - fd * 3.2 + right * 2.2 + Vector3.UP * 2.0, old_pos + fd * 0.6 + Vector3.UP * 1.0)
		var walkers: Array = ([heir_n, spouse_n] + kids_n).filter(func(x): return x != null)
		for w in walkers:
			_say(w, "%s!" % me_word if w != spouse_n else "Buradayım... yanındayım.", 2.6)
		await _wait(0.4)
		for w in walkers:
			_look_at(w, old_pos)
		await _wait(3.0)
		_clear_pose(pl)
		pl.model.play("idle", 0.3)
		if spouse_n:
			_look_at(pl, spouse_n.global_position)
			_cam_shot(old_pos + fd * 2.2 - right * 1.6 + Vector3.UP * 1.6, (old_pos + spouse_n.global_position) * 0.5 + Vector3.UP * 1.4)
			await _tell("Benimle yürüdüğün her gün için... teşekkür ederim.", 3.2)
			_say(spouse_n, "Sensiz bu ev nasıl ev olur...", 3.0)
			await _wait(3.0)
		_look_at(pl, heir_n.global_position)
		_look_at(heir_n, old_pos)
		_cam_shot(old_pos + right * 2.6 + fd * 0.6 + Vector3.UP * 1.5, old_pos + fd * 0.6 + Vector3.UP * 1.35)
		await _tell("%s. Gel buraya." % kid_short, 2.4)
		# alın koruyucusunu çözer, mirasçısına uzatır; o eğilip alır ve alnına bağlar (miras töreniyle aynı el işi)
		_pose(pl, "knot", {"anim": "idle"})
		Sfx.play("pickup", old_pos, 0.5, 0.8)
		await _wait(2.2)
		band = _band_mesh()
		band.global_position = _bone(pl, "Head")
		band_at = pl
		_pose(pl, "offer", {"anim": "idle", "reach": 0.38, "lean": 10.0})
		await _tell("Bu bant artık senin. Benden ileriye git.", 3.0)
		_pose(heir_n, "bow", {"anim": "idle", "len": 1.8})
		await _wait(1.8)
		_pose(heir_n, "offer", {"anim": "idle", "reach": 0.4, "lean": 12.0})
		await _wait(0.7)
		band_at = heir_n
		_clear_pose(pl)
		pl.model.play("idle", 0.3)
		await _wait(0.8)
		_pose(heir_n, "knot", {"anim": "idle"})
		band_at = null
		band.queue_free()
		await _wait(2.2)
		_clear_pose(heir_n)
		_say(heir_n, "Seni utandırmayacağım, %s. Söz." % me_word.to_lower(), 3.0)
		await _wait(2.6)
	else:
		_clear_pose(pl)
		pl.model.play("idle", 0.3)
		await _tell("%s... yol artık senin. Keşke yanımda olsaydın." % kid_short, 3.4)
		_pose(pl, "offer", {"anim": "idle", "reach": 0.22, "lean": 4.0})   # bandını çözüp göğsüne bastırır
		await _wait(2.2)
		_clear_pose(pl)
	# --- dizleri tutmaz: çöker, son sözler, son nefes
	_cam_shot(old_pos + right * 2.4 + fd * 0.9 + Vector3.UP * 1.0, old_pos + Vector3.UP * 0.7)   # yandan: önündeki mirasçı kadrajı kapatmasın
	pl.model.play("a/Fixing_Kneeling", 0.15, 1.0, true)
	_cine_k = 0.45
	Sfx.play("heartbeat", old_pos, 0.65, 0.7)
	await _wait(0.95)
	pl.model.play("a/Fixing_Kneeling", 0.12, 0.1)   # çöktü: elini yere dayamış, ağır soluk
	for w in [heir_n, spouse_n]:
		if w:
			var q: Vector3 = old_pos + (w.global_position - old_pos).normalized() * 0.75
			_go_w(w, q, 1.6)
	await _wait(1.6)
	await _tell("Ateşin İradesi... sizde yaşasın.", 3.2)
	if heir_n:
		_say(heir_n, "%s, gitme..." % me_word, 2.6)
	await _wait(1.2)
	Sfx.play("heartbeat", old_pos, 0.6, 0.45)
	pl.model.play("death", 0.35, 0.55, true)
	_cam_shot(old_pos + fd * 0.6 + right * 0.3 + Vector3.UP * 4.0, old_pos - fd * 0.4)
	_cine_k = 0.85
	for w in [heir_n, spouse_n] + kids_n:
		if w:
			_pose(w, "bow", {"anim": "idle", "len": 30.0})   # başlar öne eğilir
	await _wait(3.2)
	await Interiors.inst._fade(1.0, 1.6)
	# --- geçiş: yol mirasçıya geçer
	var kid_pos: Vector3 = heir_n.global_position if heir_n else old_pos + fd * 1.2
	var kid_years = Aging.person_years(cf)
	var me_id = Legacy.inherit(id)
	var me: Dictionary = Friends.all()[me_id]
	Aging.set_years(me, float(yrs))
	me["status"] = "öldü"      # köy mezarlığı + cenaze: Friends'in kendi akışı
	me["party"] = false
	me["title"] = _late_title(me)
	Friends.log_event(me, "%d yaşında, yaşlılıktan öldü" % yrs)
	Aging.set_years(p, kid_years)
	p.erase("life")
	p["body"] = {"fat": 0.0, "mus": 0.0}
	_clear_end_flags(p)
	if Orgs.is_rogue():        # suç eski bedenle gömülür
		Orgs.flags()["rogue"] = false
		Orgs.flags().erase("hideout")
		Orgs.state()["bounty"] = 0
	if was_kage:
		Kage.succeed(home, "%s yaşlılıktan öldü" % old_name)
	for w in [heir_n, spouse_n] + kids_n:
		if w:
			_clear_pose(w)
	if heir_n:
		heir_n.queue_free()   # mirasçı artık sensin
	pl.global_position = kid_pos + Vector3.UP * 0.05
	pl.velocity = Vector3.ZERO
	pl.rebuild_model()
	pl.apply_profile_stats()
	pl.hp = pl.max_hp
	pl.chakra = pl.max_chakra
	Progress.on_power_changed()
	_look_at(pl, old_pos)
	# eski beden yerde yatar; eşin başında diz çöker
	var body = Friends.inst()._spawn_npc(me_id, old_pos, false)
	body.set_physics_process(false)
	body.display_override = old_name
	if body.name_tag:
		body.name_tag.visible = false
	_face(body, atan2(-fd.x, -fd.z))
	body.model.play("death", 0.0, 1.0, true)
	body.model.anim.seek(body.model.anim.current_animation_length - 0.02, true)
	if spouse_n:
		spouse_n.model.play("a/Fixing_Kneeling", 0.0, 1.0, true)
		spouse_n.model.anim.seek(1.2, true)
		spouse_n.model.play("a/Fixing_Kneeling", 0.0, 0.08)   # diz çökmüş, kıpırtısız
	Journal.add("%s %d yaşında son nefesini verdi. Başucundaydım; alın koruyucusu artık bende." % [old_name, yrs], "milestone")
	Game.save_game()
	_cam_shot(kid_pos - fd * 2.6 + right * 1.4 + Vector3.UP * 1.7, old_pos + Vector3.UP * 0.4)
	await _wait(1.4)
	_cine_k = 0.35
	await Interiors.inst._fade(0.0, 1.6)
	Hud.banner("YENİ NESİL", "%s — %s'in yolu sende yaşıyor" % [String(p["name"]), old_name.split(" ")[-1]], Color(1.0, 0.85, 0.45))
	_pose(pl, "bow", {"anim": "idle", "len": 2.6})
	await _wait(2.8)
	_clear_pose(pl)
	_cine_off()
	# sahne çözülür: aile yasını tutar, beden cenazeye kadar yerde kalmaz (cenaze köy mezarlığında, ulak haber verir)
	var stay: Array = [spouse_n, body] + kids_n
	for w in [spouse_n] + kids_n:
		if w and w.name_tag:
			w.name_tag.visible = true
	Friends.inst().get_tree().create_timer(40.0, false).timeout.connect(func():
		for n in stay:
			if n and is_instance_valid(n):
				if n.has_method("vanish"):
					n.vanish()
				else:
					n.queue_free())


## Ölüm anında köyünde mi (aile başucuna yalnız köydeyse gelir)
func _at_home() -> bool:
	var v = Game.village(Progress.home())
	if v.is_empty() or Interiors.inst.inside != "":
		return false
	return Game.to_map(Game.player.global_position).distance_to(Vector2(float(v["x"]), float(v["y"]))) < float(v["r"]) + 60.0


## Aileden biri başucuna gelir: köyde yakındaysa kendisi yürür, değilse koşarak gelir (uzaktan doğar)
func _family(fid: String, spot: Vector3, from: Vector3) -> Villager:
	var n: Villager = null
	for c in Friends.inst().get_parent().get_children():
		if c is Villager and c.has_meta("friend_id") and String(c.get_meta("friend_id")) == fid and c.global_position.distance_to(spot) < 60.0:
			n = c
			break
	if n == null:
		n = Friends.inst()._spawn_npc(fid, from, false)
	n.set_physics_process(false)
	if n.name_tag:
		n.name_tag.visible = false   # başındaki ad / rütbe yazısı sahneyi örtmesin
	spot.y = Game.ground_height(spot.x, spot.z)
	_go_w(n, spot, 2.2)
	return n


# ---- sahne kamerası + solma (ölüm sahnesiyle aynı ekran efekti)
var _cine_cam: Camera3D
var _cine_mat: ShaderMaterial
var _cine_layer: CanvasLayer
var _cine_k := 0.0
var _cine_now := 0.0
var _cam_from := Vector3.ZERO
var _cam_at := Vector3.ZERO
var _cine_bh: Node


func _cine_on() -> void:
	_cine_layer = CanvasLayer.new()
	_cine_layer.layer = 9
	add_child(_cine_layer)
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = DeathScene.SHADER
	_cine_mat = ShaderMaterial.new()
	_cine_mat.shader = sh
	r.material = _cine_mat
	_cine_layer.add_child(r)
	_cine_cam = Camera3D.new()
	_cine_cam.fov = 50.0
	_cine_cam.far = 4000.0
	add_child(_cine_cam)
	_cine_cam.global_transform = Game.player.cam.global_transform
	_cam_from = _cine_cam.global_position
	_cam_at = Game.player.global_position + Vector3.UP * 1.2
	if Game.world and Game.world.get("env"):
		Game.world.env.attach_post(_cine_cam)
	_cine_cam.current = true
	_cine_k = 0.2
	Hud.show_game_hud(false)
	if Hud.banner_box.get_parent() != Hud:
		_cine_bh = Hud.banner_box.get_parent()
		Hud.banner_box.reparent(Hud, false)


func _cine_off() -> void:
	var pl = Game.player
	if pl and is_instance_valid(pl) and pl.cam:
		pl.cam.current = true
		if Game.world and Game.world.get("env"):
			Game.world.env.attach_post(pl.cam)
	if _cine_bh and is_instance_valid(_cine_bh) and Hud.banner_box.get_parent() != _cine_bh:
		Hud.banner_box.reparent(_cine_bh, false)
	_cine_bh = null
	Hud.show_game_hud(true)
	if is_instance_valid(_cine_layer):
		_cine_layer.queue_free()
	if is_instance_valid(_cine_cam):
		_cine_cam.queue_free()


func _cam_shot(from: Vector3, at: Vector3) -> void:
	# kamera yapıya / araziye girmesin: açı duvara çarparsa aynası (öbür yan), sonra yükseği denenir; hiçbiri açık değilse en uzak açık nokta
	var off: Vector3 = from - at
	var fdv: Vector3 = Game.player.face_dir()
	var lat: Vector3 = off - fdv * off.dot(fdv)
	lat.y = 0.0
	var cands = [from, from - lat * 2.0, from + Vector3.UP * 1.6, from - lat * 2.0 + Vector3.UP * 1.6]
	var best: Vector3 = from
	var best_d := -1.0
	for cnd in cands:
		var q = PhysicsRayQueryParameters3D.create(at, cnd, 1)
		q.exclude = [Game.player.get_rid()]
		var hit = Game.player.get_world_3d().direct_space_state.intersect_ray(q)
		if hit.is_empty():
			best = cnd
			break
		var hp: Vector3 = at + (hit["position"] - at) * 0.85
		if hp.distance_to(at) > best_d:
			best_d = hp.distance_to(at)
			best = hp
	from = best
	from.y = maxf(from.y, Game.ground_height(from.x, from.z) + 0.4)
	# açı değişimi KESME ile (kayarken duvar / ev içinden geçiyordu); çekim boyunca hedefe doğru yavaşça yaklaşır
	_cine_cam.global_position = from
	if from.distance_to(at) > 0.05:
		_cine_cam.look_at(at, Vector3.UP)
	_cam_from = from.lerp(at, 0.15)
	_cam_at = at


func _cine_tick(dt: float) -> void:
	if not is_instance_valid(_cine_cam) or not _cine_cam.current:
		return
	_cine_now = move_toward(_cine_now, _cine_k, dt * 0.35)
	_cine_mat.set_shader_parameter("bars", clampf(_cine_now * 4.0, 0.0, 1.0))
	_cine_mat.set_shader_parameter("desat", _cine_now)
	_cine_mat.set_shader_parameter("vig", _cine_now * 0.9)
	var p = _cine_cam.global_position.lerp(_cam_from, minf(1.0, dt * 0.25))
	_cine_cam.global_position = p
	var want = _cine_cam.global_transform.looking_at(_cam_at, Vector3.UP).basis
	_cine_cam.global_basis = _cine_cam.global_basis.slerp(want, minf(1.0, dt * 2.5)).orthonormalized()


# ====================================================================== geçiş (kayıt)
static func _avg_for(power: float) -> float:
	return 100.0 * pow(maxf(power, 1.0) / 100.0, 1.0 / 0.7)


## Soy kaydının (çocuk / torun / ...) yukarı zinciri: [kendisi, ebeveyni, ..., senin çocuğun, "ME"]. Kopuksa boş.
static func _up_chain(fs: Dictionary, id: String) -> Array:
	var o: Array = []
	var at_id := id
	while o.size() < 10:
		if not fs.has(at_id):
			return []
		var f: Dictionary = fs[at_id]
		o.append(at_id)
		if f.get("child", false):
			o.append("ME")
			return o
		if int(f.get("gen", 0)) < 2:
			return []
		at_id = String(f.get("parent_fid", ""))
	return []


## Mirasçıdan k kuşak yukarıdaki ata (k >= 2) için unvan
static func _anc_title(k: int, female: bool) -> String:
	if k == 2:
		return "Büyükannen" if female else "Deden"
	if k == 3:
		return "Büyük ninen" if female else "Büyük deden"
	return "Akraban"


## Ölen eski senin aile kaydına yazılan unvan (mirasçı torunsa "rahmetli deden")
static func _late_title(me: Dictionary) -> String:
	var k := String(me.get("kin", ""))
	if k == "anne":
		return "Rahmetli annen"
	if k == "baba":
		return "Rahmetli baban"
	return "Rahmetli büyükannen" if Lineage.fem(me) else "Rahmetli deden"


## Her devir yolunda (tören, yaşlılık, düello, Sakumo, savaşta / hapiste ölüm) ömür sonu bayrakları temizlenir:
## kalırsa yeni karakterin "yolun sonu" sorusu hiç gelmez
static func _clear_end_flags(p: Dictionary) -> void:
	if p.has("flags"):
		for k in ["old_warned", "old_noheir", "end_asked", "end_natural"]:
			(p["flags"] as Dictionary).erase(k)
	p.erase("last_duel")


## Doğuştan, kanla geçen doğalar (çocuğa doğumda zar atılır): temel doğalar + kanla gelmiş kekkei genkai (elements),
## klanın / soyun uyandırdığı kekkei genkai. Eğitimle birleştirilen, canavardan, hücre naklinden, ustadan, gözden gelen doğa geçmez.
static func blood_natures(p: Dictionary) -> Array:
	var o: Array = []
	for e in p.get("elements", []):
		if not String(e) in o:
			o.append(String(e))
	var kgn: Array = (Data.clans.get(String(p.get("clan", "none")), {}) as Dictionary).get("kg_natures", [])
	var soy: Dictionary = KgPaths.SOY.get(String(p.get("soy", "")), {})
	for n in p.get("natures", []):
		var ns := String(n)
		if ns in o:
			continue
		if ns in kgn or (not soy.is_empty() and ns == String(soy.get("nature", ""))):
			o.append(ns)
	return o


## Kayıt çocuğa döner; eski sen bir aile kaydı olur. Dönüş: eski senin kayıt kimliği
static func inherit(fid: String) -> String:
	var p = pr()
	var fs = Friends.all()
	var cf: Dictionary = fs[fid]
	_clear_end_flags(p)
	# --- mirasçının soydaki yeri (çocuk / torun / torununun çocuğu): akrabalıklar onun ebeveyn zincirinden
	var hanc: Array = _up_chain(fs, fid)
	if hanc.is_empty():
		hanc = [fid, "ME"]
	var dg: int = hanc.size() - 1   # 1: çocuğun, 2: torunun, 3: torununun çocuğu
	var ai := {}
	for i in hanc.size():
		ai[String(hanc[i])] = i
	var par_id: String = String(hanc[1]) if dg >= 2 else ""
	var par_fem: bool = Lineage.fem(fs[par_id]) if par_id != "" else String(p.get("gender", "m")) == "f"
	var lin_rel := {}   # soy kaydı -> [i, j] (i: ortak atanın mirasçıya uzaklığı, j: kayda uzaklığı)
	var co_heirs: Array = []   # mirastan pay alan öteki çocukların (hayatta, mezun)
	for oid0 in fs:
		var f0: Dictionary = fs[oid0]
		if oid0 == fid or not (f0.get("child", false) or int(f0.get("gen", 0)) >= 2):
			continue
		if f0.get("child", false) and String(f0.get("status", "")) != "öldü":
			co_heirs.append(String(oid0))
		var ch: Array = _up_chain(fs, String(oid0))
		for j in ch.size():
			if ai.has(String(ch[j])):
				lin_rel[String(oid0)] = [int(ai[String(ch[j])]), j]
				break
	var old_name = String(p.get("name", ""))
	var old_f = String(p.get("gender", "m")) == "f"
	var old_power = int(p.get("level", 1))
	var old_rank = int(p.get("rank", 0))
	var old_clan = String(p.get("clan", "none"))
	var dead_years: float = Aging.player_years()   # nesil bonusu ölenin yaşından (henüz çocuğun yaşına çevrilmedi)
	# --- eski sen: aile kaydı
	var olk: Dictionary = (p.get("look", {}) as Dictionary).duplicate()
	olk["gender"] = "f" if old_f else "m"
	var me_id = Friends._make_friend(old_name, old_clan if old_clan != "none" else "", olk, 95, "Annen" if old_f else "Baban")
	var me: Dictionary = fs[me_id]
	me["rank"] = clampi(old_rank, 0, 3)
	me["pupil_lv"] = float(old_power)
	me["taught"] = []
	me["loyalty"] = 100
	me["retired"] = true
	me["element"] = String((p.get("elements", ["katon"]) as Array)[0])
	LazyFx.g("Epithet").pass_on(me, p, old_name)   # lakap eski bedenle kalır: o lakabın işini yaşamaya devam eder
	var eye_lvl := 0
	for slot in ["sag_goz", "sol_goz"]:
		var g = Gear.equipped(p, slot)
		if not g.is_empty():
			eye_lvl = maxi(eye_lvl, int(g.get("lvl", 1)))
	if eye_lvl > 0:
		me["eye"] = [int(ClanWorld.EYE_KIND.get(old_clan, 0)), mini(eye_lvl, 3)]
	Friends.log_event(me, "Alın koruyucusunu %s'e bıraktı" % String(cf["name"]).split(" ")[-1])
	# --- eski ailen (anne-baban, kardeşlerin): mirasçıya göre yukarı kuşak. Akrabalık mirasçının ebeveyn zincirinden
	# (mirasçı torunsa sen dedesin, çocuğun ebeveyni, öteki çocukların teyze / amcası).
	for oid_k in fs:
		var kf: Dictionary = fs[oid_k]
		var krel := String(kf.get("kin", ""))
		if oid_k == me_id or not krel in ["baba", "anne", "kardeş"]:
			continue
		var kfem := Lineage.fem(kf)
		kf.erase("kin")
		kf["elder_kin"] = true
		if krel == "kardeş":
			kf["title"] = (("Teyzen" if kfem else "Dayın") if old_f else ("Halan" if kfem else "Amcan")) if dg == 1 else "Akraban"
		else:
			kf["title"] = _anc_title(dg + 1, kfem)
	var kin_ids := {}
	if dg == 1:
		kin_ids["anne" if old_f else "baba"] = me_id
		me["kin"] = "anne" if old_f else "baba"
	else:
		me["elder_kin"] = true
		me["title"] = _anc_title(dg, old_f)
	# --- eşin: diğer ebeveynin (mirasçı torunsa büyükannesi / dedesi)
	var sid = Friends.spouse_id()
	if sid != "" and fs.has(sid):
		var sf: Dictionary = fs[sid]
		sf.erase("romance")
		sf["love"] = 0
		if dg == 1:
			sf["kin"] = "baba" if old_f else "anne"
			sf["title"] = "Baban" if old_f else "Annen"
			kin_ids[sf["kin"]] = sid
		else:
			sf.erase("kin")
			sf["elder_kin"] = true
			sf["title"] = _anc_title(dg, Lineage.fem(sf))
	p.erase("spouse")
	p.erase("baby_due")
	p.erase("birth_wait")
	# --- soyun öteki kayıtları: mirasçının ebeveyni, kardeşleri, teyze / amcaları kin olur; uzaktakiler (yeğen, kuzen) dostlardan sonra
	var far := {}
	for oid in lin_rel:
		var of: Dictionary = fs[oid]
		var ii: int = int(lin_rel[oid][0])
		var jj: int = int(lin_rel[oid][1])
		if ii == 0:
			continue   # mirasçının kendi soyu: Lineage.on_inherit
		of.erase("child")
		of.erase("gen")
		if jj == 0:   # mirasçının atası
			if ii == 1:
				of["kin"] = "anne" if Lineage.fem(of) else "baba"
				of["title"] = "Annen" if Lineage.fem(of) else "Baban"
				kin_ids[String(of["kin"])] = oid
			else:
				of["elder_kin"] = true
				of["title"] = _anc_title(ii, Lineage.fem(of))
		elif ii == 1 and jj == 1:
			of["kin"] = "kardeş"
			of["title"] = "Kardeşin"
			if not kin_ids.has("kardeş"):
				kin_ids["kardeş"] = oid
		elif ii == 2 and jj == 1:
			var ofem := Lineage.fem(of)
			of["elder_kin"] = true
			of["title"] = ("Teyzen" if ofem else "Dayın") if par_fem else ("Halan" if ofem else "Amcan")
		else:
			far[oid] = "Yeğenin" if ii == 1 else ("Kuzenin" if ii == 2 and jj == 2 else "Akraban")
	# --- evdeki küçükler (KidLife): senin çocuğunsa mirasçının kardeşi (dg 1) ya da teyze / amcası; önceki kuşaktan kalan
	# kardeş / teyze kayıtları bir kuşak yukarı kayar. Mirasçının kendi kaydı doğum kimliğiyle düşer.
	var young = []
	var young_heirs := 0   # mirastan pay alan, henüz mezun olmamış çocukların
	var cf_kid := String(cf.get("kid_id", ""))
	var dropped := false
	for kid in p.get("children", []):
		if not dropped and dg == 1:
			var same := false
			if cf_kid != "":
				same = String(kid.get("kid_id", "")) == cf_kid
			elif kid.get("grad", false) and not kid.has("kid_id") and not kid.get("sib", false) and not kid.has("aunt"):
				same = String(kid.get("name", "")) == String(cf["name"])   # eski kayıt (kimliksiz): adla, yalnız ilk mezun eşleşme
			if same:
				dropped = true
				continue   # mirasçının kendi kaydı
		var prev_gen: bool = kid.get("sib", false) or kid.has("aunt")
		if prev_gen:
			kid.erase("sib")
			kid["aunt"] = ("anne" if old_f else "baba") if dg == 1 and not kid.has("aunt") else "-"
		else:
			if not kid.get("grad", false):
				young_heirs += 1
			if dg == 1:
				kid["sib"] = true   # evdeki küçükler artık kardeşin
			else:
				kid["aunt"] = ("anne" if par_fem else "baba") if dg == 2 else "-"
		young.append(kid)
	p["children"] = young
	p["kin_ids"] = kin_ids
	p["kin_made"] = true
	p["sib_score"] = [0, 0]
	# --- dostlar: seni onun çocuğu olarak tanır
	for oid in fs:
		var of2: Dictionary = fs[oid]
		if oid == me_id or oid == fid or of2.has("kin") or of2.get("elder_kin", false):
			continue
		of2["title"] = "Annenin tanıdığı" if old_f else "Babanın tanıdığı"
		of2["bond"] = int(int(of2.get("bond", 0)) * 0.5)
		of2.erase("peak")   # yeni kuşak: ebeveynin yakınlığı Mangekyō için sayılmaz
		of2["love"] = 0
		of2.erase("romance")
		of2.erase("pupil")
		of2["party"] = false
	for oid_f in far:   # soyun uzak kolları: dost gibi bir kuşak geri çekilir, unvanı akrabalık
		(fs[oid_f] as Dictionary)["title"] = String(far[oid_f])
	# --- kimlik
	var anc: Array = p.get("ancestors", [])
	anc.append({"name": old_name, "rank": old_rank, "power": old_power})
	p["ancestors"] = anc
	p["name"] = String(cf["name"])
	p["gender"] = String(cf.get("look", {}).get("gender", "m"))
	var nclan = String(cf.get("clan", ""))
	p["clan"] = nclan if nclan != "" else "none"
	p["soy"] = ""
	p["blood_clans"] = (cf.get("blood", [nclan]) as Array).duplicate()   # yarı Senju çocuk: Senju kanı sayılır
	p["elements"] = [String(cf.get("element", "katon"))]
	for kge in cf.get("kg_els", []):   # kanla gelen kekkei genkai doğası
		if not String(kge) in p["elements"]:
			p["elements"].append(String(kge))
	# eski bedenin uyanmış / edinilmiş doğaları (birleşim, canavar, Senju hücresi, usta, Rinnegan) çocuğa geçmez: doğumda
	# kanla tutmayan kekkei genkai de yok. Klanın / soyun kendi kekkei genkai'si ve canavarın doğası Progress / TailedBeasts'te yeniden uyanır.
	p["natures"] = []
	(p.get("flags", {}) as Dictionary).erase("senju_cells")
	p["element_known"] = true
	p["rank"] = clampi(int(cf.get("rank", 0)), 0, 3)
	p["missions_done"] = {"D": 0, "C": 0, "B": 0, "A": 0, "S": 0}
	var lk = Friends.look_of(cf)
	lk["village"] = p["village"]
	lk.erase("keep_hair")
	lk.erase("age")
	p["look"] = lk
	# --- ustalık: bir kısmı miras, çocuğun kendi emeğinden az değil
	var m: Dictionary = p.get("mastery", {})
	# 2026-12-12 oyuncu: "çocuk sıfırdan başlamasın, ~50 güç": taban = çocuğun kendi emeği ya da 50 güç (ebeveyn daha zayıfsa onun gücü)
	var floor_v = _avg_for(maxf(float(cf.get("pupil_lv", 6.0)), minf(50.0, float(old_power))))
	for k in Mastery.KEYS:
		var nv = float(m.get(k, 0.0)) * KEEP
		if k in ["ninjutsu", "taijutsu", "chakra", "dayaniklilik"]:
			nv = maxf(nv, floor_v)
		m[k] = nv
	p["mastery"] = m
	var gadd: float = Mastery.gen_bonus_for(dead_years)
	p["gen_bonus"] = Mastery.gen_bonus(p) + gadd
	if gadd > 0.0:
		p["gen_note"] = LazyFx.g("Lang").t("Nesil mirası: %d yaşında ölen ebeveyninden tüm ustalıklarına kalıcı +%.1f (toplam +%.1f).") % [int(dead_years), gadd, float(p["gen_bonus"])]
	p["skills"] = []
	p["sp"] = int(Mastery.total(p) / Mastery.SP_PER)
	Mastery.refresh_level(p)
	# --- gözler eski bedende kalır; çocuğun kendi gözü (klanı varsa) doğuştan
	var gear: Array = p.get("gear", [])
	var eq: Dictionary = p.get("equip", {})
	for g2 in gear.duplicate():
		if String(Gear.item(String(g2["id"])).get("slot", "")) == "goz":
			gear.erase(g2)
	for slot2 in ["sag_goz", "sol_goz"]:
		eq.erase(slot2)
	if not p.has("flags"):
		p["flags"] = {}
	p["flags"].erase("born_eyes")
	p["flags"].erase("dormant_eye")
	# şartı tutmayan takılı parçalar çıkar (rütbe / klan / cinsiyet); eşya sende kalır
	for slot3 in eq.keys():
		var g3 = Gear.find(p, eq[slot3])
		if g3.is_empty():
			continue
		if Gear.req_text(String(g3["id"]), p) != "" or (slot3 == "set" and not Gear.sex_ok(String(g3["id"]), String(p["gender"]))):
			eq.erase(slot3)
	# --- teknikler: doğası tutanlar; göz / yol / canavar / sennin / başka klanın gizli tekniği eski bedende
	var keep = []
	for jid in p.get("learned", []):
		var j: Dictionary = Data.jutsu.get(jid, {})
		var lp = String(j.get("learn", ""))
		if lp.begins_with("kg:") and lp.substr(3) in p["elements"]:
			pass   # kanla geçen kekkei genkai: o doğanın teknikleri çocukta da kalır
		elif lp.begins_with("eye:") or lp.begins_with("path:") or lp.begins_with("sage") or lp.begins_with("kg:"):
			continue
		var jc = String(j.get("clan", ""))
		if lp.begins_with("clan") and jc != "" and jc != String(p["clan"]) and lp != "clan:" + String(p["clan"]):
			continue
		if lp.begins_with("clan:") and lp != "clan:" + String(p["clan"]):
			continue
		if Progress.element_block(String(jid)) != "":
			continue
		keep.append(jid)
	for t in cf.get("taught", []):
		if not t in keep and Data.jutsu.has(t):
			keep.append(t)
	p["learned"] = keep
	var sl = []
	for jid2 in keep:
		if sl.size() < 9:
			sl.append(jid2)
	while sl.size() < 9:
		sl.append("")
	p["slots"] = sl
	Lineage.on_inherit(fid, cf)   # mirasçının eşi eşin, çocukları çocukların olur
	LazyFx.g("BeastTransfer").heir_took(fid, cf)   # içinde canavar taşıyan mirasçı: canavar onunla oyuncuya geçer
	# --- MİRAS (2026-12-10 kullanıcı): eşyalar oynanacak çocuğa kalır, para çocuklar arasında bölünür.
	# Çocuğa önceden verilmiş silah / aksesuar onun kaydıyla siliniyordu (Discord: "kızına kılıcı verdim, ona geçince kılıç yok");
	# hapiste ölünce el konan eşyalar da mirasçıya geçer.
	Friends._weapon_back(cf)
	for gsl in (cf.get("given_acc", {}) as Dictionary).keys():
		Friends._acc_back(cf, String(gsl))
	var cfs: Dictionary = p.get("confiscated", {})
	if not cfs.is_empty():
		if not p.has("inventory"):
			p["inventory"] = {}
		var cinv: Dictionary = p["inventory"]
		for ck in cfs.get("inv", {}):
			cinv[ck] = int(cinv.get(ck, 0)) + int(cfs["inv"][ck])
		p["ryo"] = int(p.get("ryo", 0)) + int(cfs.get("ryo", 0))
		p.erase("confiscated")
	# pay sahipleri: mirasçı + hayattaki öteki mezun çocukların (dost kaydından; ölmüş olanın evdeki mezun kaydı sayılmaz)
	# + henüz mezun olmamış çocukların. Önceki kuşaktan kalan kardeş / teyze kayıtları yeniden pay almaz.
	var heirs: int = 1 + co_heirs.size() + young_heirs
	var all_ryo := int(p.get("ryo", 0))
	if heirs > 1 and all_ryo > 0:
		var share := int(all_ryo / heirs)
		for oid3 in co_heirs:
			if fs.has(oid3):
				Friends.log_event(fs[oid3], "Mirastan payını aldı (%d ryō)" % share)
		p["ryo"] = all_ryo - share * (heirs - 1)
		p["heir_note"] = LazyFx.g("Lang").t("Miras %d çocuk arasında bölündü: payın %d ryō. Eşyaların hepsi sana kaldı.") % [heirs, int(p["ryo"])]
	# --- çocuğun dost kaydı kapanır (artık sensin)
	fs.erase(fid)
	Gear.ensure(p)
	var lvl = int((cf.get("eye", [0, 0]) as Array)[1]) if cf.get("eye") is Array else 0
	if lvl > 1:
		for slot4 in ["sag_goz", "sol_goz"]:
			var g4 = Gear.equipped(p, slot4)
			if not g4.is_empty():
				g4["lvl"] = lvl
	ClanMech.ensure(p)
	Progress.ensure_rank_outfit()
	Gear.apply_look(p)
	Journal.add("%s alın koruyucusunu bana bıraktı. Artık yol benim: %s." % [old_name, String(p["name"])], "milestone")
	for nk in ["heir_note", "gen_note"]:
		if p.has(nk):
			Journal.add(String(p[nk]), "milestone")
			Hud.msg(String(p[nk]), Color(1, 0.85, 0.5), 8.0)
			p.erase(nk)
	return me_id


# ====================================================================== tören
func _ready() -> void:
	Hud.close_dialog()
	_lock(120.0)
	if mode != "":
		if mode == "duel":
			await _duel_scene()
		else:
			await _self_scene()
		if cur == self:
			cur = null
		_release_player()
		queue_free()
		return
	if death:
		await _last_breath()
		if cur == self:
			cur = null
		_release_player()
		queue_free()
		return
	_was_phys = v.is_physics_processing()
	v.set_physics_process(false)
	await _ceremony()
	if cur == self:
		cur = null
	_release_player()
	queue_free()


func _exit_tree() -> void:
	if cur == self:
		cur = null
		_release_player()
	if is_instance_valid(_cine_cam):
		_cine_off()   # sahne yarıda kalırsa oyuncu kamerası ve arayüz geri gelir


func _process(dt: float) -> void:
	_apply_poses(dt)
	_cine_tick(dt)
	if is_instance_valid(band) and is_instance_valid(band_at):
		# el kemikleri oyuncuda gecikmeli okunur: bant poz formülünden yerleşir (avuçların üstü)
		var reach = float(st[band_at].get("reach", 0.4)) if st.has(band_at) else 0.4
		var p = band_at.global_position + Vector3.UP * (1.24 * band_at.model.age_scale - 0.01) + _fd(band_at) * (reach + 0.03)
		band.global_position = band.global_position.lerp(p, minf(1.0, dt * 12.0))
		band.global_basis = Basis(Vector3.UP, band_at.facing)


func _tell(text: String, dur := 2.4) -> void:
	Combat.popup_text(_bone(Game.player, "Head") + Vector3.UP * 0.35, text, Color(1.0, 0.92, 0.72))
	await _wait(dur)


func _make(n: Node3D, s: Dictionary) -> Dictionary:
	var fd = _fd(n)
	var right = fd.cross(Vector3.UP).normalized()
	var sc: float = n.model.age_scale
	match String(s["k"]):
		"knot":    # iki el başın arkasında: bandın düğümü
			var c = _bone(n, "Head") - fd * 0.1 * sc + Vector3.UP * 0.03 + Vector3.UP * sin(float(s["t"]) * 9.0) * 0.012
			var a = _ik(n, "Left", c - right * 0.07)
			a.append_array(_ik(n, "Right", c + right * 0.07))
			return {"arms": a, "fL": GRIP, "fR": GRIP, "spine": 4.0, "neck": 14.0}
		"offer":   # iki avuçta uzatır / alır
			var mid = n.global_position + Vector3.UP * 1.24 * sc + fd * float(s.get("reach", 0.4))
			var a2 = _ik(n, "Left", mid - right * 0.09)
			a2.append_array(_ik(n, "Right", mid + right * 0.09))
			return {"arms": a2, "fL": HALF, "fR": HALF, "spine": float(s.get("lean", 6.0)), "neck": 8.0}
	return super._make(n, s)


func _band_mesh() -> MeshInstance3D:
	var b = MB.new()
	b.add("box", Vector3.ZERO, Vector3(0.6, 0.014, 0.075), Color(0.16, 0.22, 0.5))
	b.add("box", Vector3(0, 0.014, 0), Vector3(0.17, 0.016, 0.07), Color(0.8, 0.82, 0.86))
	return _mesh(b)


func _ceremony() -> void:
	var pl = Game.player
	var cf: Dictionary = Friends.all()[id]
	var me_parent = "Anne" if String(pr().get("gender", "m")) == "f" else "Baba"
	var kid_short = String(cf["name"]).split(" ")[-1]
	# karşısına geç
	var to = pl.global_position - v.global_position
	to.y = 0
	if to.length() < 0.1:
		to = Vector3(0, 0, 1)
	_look_at(v, pl.global_position)
	var spot = v.global_position + to.normalized() * 1.0
	spot.y = Game.ground_height(spot.x, spot.z)
	await _go_w(pl, spot, 1.5)
	_look_at(pl, v.global_position)
	_look_at(v, pl.global_position)
	await _tell("%s. Sana verecek bir şeyim var." % kid_short, 2.8)
	_say(v, "...%s? Ciddi görünüyorsun." % me_parent, 2.8)
	await _wait(2.4)
	# bandını çözer
	_pose(pl, "knot", {"anim": "idle"})
	Sfx.play("pickup", pl.global_position, 0.5, 0.8)
	await _wait(2.4)
	band = _band_mesh()
	band.global_position = _bone(pl, "Head")
	band_at = pl
	_pose(pl, "offer", {"anim": "idle", "reach": 0.26})
	await _wait(1.0)
	await _tell("Bu bantla çok yol yürüdüm. Düştüm, kalktım.", 3.0)
	_pose(pl, "offer", {"anim": "idle", "reach": 0.4, "lean": 10.0})
	await _tell("Artık sıra sende. Benden ileriye git.", 3.0)
	_say(v, "%s... ben... hazır mıyım?" % me_parent, 2.8)
	await _wait(2.4)
	await _tell("Benden daha hazırsın.", 2.2)
	# eğilir, iki eliyle alır
	_pose(v, "bow", {"anim": "idle", "len": 2.0})
	await _wait(2.0)
	_pose(v, "offer", {"anim": "idle", "reach": 0.4, "lean": 12.0})
	await _wait(0.7)
	band_at = v
	_clear_pose(pl)
	pl.model.play("idle", 0.3)
	await _wait(0.9)
	# alnına bağlar
	_pose(v, "knot", {"anim": "idle"})
	band_at = null
	band.queue_free()
	Sfx.play("pickup", v.global_position, 0.5, 0.8)
	await _wait(2.4)
	_clear_pose(v)
	v.model.play("idle", 0.3)
	_say(v, "Seni utandırmayacağım. Söz.", 3.0)
	await _wait(1.6)
	# sarılırlar
	var near = v.global_position + to.normalized() * 0.33
	near.y = Game.ground_height(near.x, near.z)
	await _go_w(pl, near, 1.2)
	_look_at(pl, v.global_position)
	_pose(pl, "hug", {"with": v, "anim": "idle", "hi": 0.08})
	_pose(v, "hug", {"with": pl, "anim": "idle", "hi": -0.08})
	await _wait(3.0)
	# --- geçiş
	await Interiors.inst._fade(1.0, 0.8)
	_clear_pose(pl)
	_clear_pose(v)
	var kid_pos = v.global_position
	var kid_face: float = v.facing
	var old_pos = spot
	v.queue_free()
	var old_years = Aging.player_years()
	var kid_years = Aging.person_years(Friends.all()[id])
	var me_id = Legacy.inherit(id)
	Aging.set_years(Friends.all()[me_id], old_years)
	Aging.set_years(pr(), kid_years)
	pr().erase("life")
	pr()["body"] = {"fat": 0.0, "mus": 0.0}
	pl.global_position = kid_pos + Vector3.UP * 0.05
	pl.velocity = Vector3.ZERO
	pl.rebuild_model()
	pl.apply_profile_stats()
	pl.hp = pl.max_hp
	pl.chakra = pl.max_chakra
	Progress.on_power_changed()
	_face(pl, kid_face)
	var old = Friends.inst()._spawn_npc(me_id, old_pos, false)
	old.set_physics_process(false)
	await _wait(1.8)
	_look_at(old, pl.global_position)
	_look_at(pl, old.global_position)
	Game.save_game()
	await Interiors.inst._fade(0.0, 1.0)
	Hud.banner("YENİ NESİL", "%s — yol artık senin" % String(pr()["name"]), Color(1.0, 0.85, 0.45))
	old.model.play("yes", 0.2, 1.0, true)
	_say(old, "Bak sana... yakıştı. Artık senin yolun, %s." % kid_short, 3.6)
	await _wait(3.0)
	_pose(pl, "bow", {"anim": "idle", "len": 2.2})
	await _wait(2.4)
	_clear_pose(pl)
	_say(old, "Ben hep evdeyim. Takıldığın yerde gel, bildiğimi öğretirim.", 3.6)
	await _wait(2.6)
	_release_player()
	var away = old.global_position + (old.global_position - pl.global_position).normalized() * 16.0
	await _go_w(old, away, 1.4)
	if is_instance_valid(old):
		old.home = old.global_position
		old.goal = old.global_position
		old.wander_r = 6.0
		old.set_physics_process(true)
		var o2 = old
		Friends.inst().get_tree().create_timer(60.0, false).timeout.connect(func():
			if is_instance_valid(o2):
				o2.queue_free())
