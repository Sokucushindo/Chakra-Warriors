extends RefCounted
## Ün (2026-11-30; kullanıcı istek2.png: "make people recognize you more; people wanting to join you, kill you, some run on sight
## depending on reputation"). Ün (fame) ve kötü şöhret (infamy) oyuncunun gerçek durumundan hesaplanır: Güç, rütbe, Kage'lik,
## köyündeki itibar, Bingo ödülü, kaçaklık. Dünya buna göre davranır:
##  · Başka köylerde de tanınırsın (sözün ve bakışın değişir).
##  · Ünlüysen yolda gençler yanına katılmak ister (gerçek dost olur).
##  · Başında ödül varsa ya da çok ünlüysen gerçek kaçaklar seni öldürmeye gelir (yalnız kazanabileceğine inanan gelir;
##    dünya sana göre ölçeklenmez).
##  · Kötü şöhretliysen ya da köyün o köyle savaştaysa siviller seni görünce kaçar.
const EVERY := Vector2(420.0, 780.0)   # gerçek sn: yolda karşılaşma aralığı

static var _t := 300.0
static var visitor: Node = null


static func pr() -> Dictionary:
	return Game.profile


static func fame() -> int:
	if pr().is_empty():
		return 0
	var f := float(pr().get("level", 1)) / 3.0 + int(pr().get("rank", 0)) * 7.0
	if Kage.is_kage():
		f += 30.0
	if WorldAkatsuki.player_leads():
		f += 25.0
	f += maxf(0.0, float(Missions.rep(Progress.home()))) / 12.0
	return clampi(int(f), 0, 100)


static func infamy() -> int:
	if pr().is_empty():
		return 0
	var i := float(Orgs.infamy()) / 25.0 + float(Orgs.state().get("bounty", 0)) / 2500.0
	if Orgs.is_rogue():
		i += 20.0
	if WorldAkatsuki.player_in():
		i += 25.0
	return clampi(int(i), 0, 100)


## Başka köyde tanınma sözü (Talk.rank_line çağırır); "" = tanımadı
static func foreign_line(v: Node) -> String:
	var fm := fame()
	var inf := infamy()
	if maxi(fm, inf) < 35 or randf() > float(maxi(fm, inf)) / 110.0:
		return ""
	var L = LazyFx.g("Lang")
	var nm := String(pr().get("name", ""))
	var ep: String = LazyFx.g("Epithet").text()
	if ep != "" and randf() < 0.6:
		nm = "«%s»" % ep   # yabancı köyde lakabınla tanınırsın
	var vid: String = LazyFx.g("VillageFall").vid_at(v.global_position, 1.1)
	if inf > fm:
		return L.t(["Sen... %s! Bingo Kitabı'ndaki yüz! (geri çekilir)", "%s burada mı?! Kimse bakmasın ona...", "Adını duydum, %s. Burada sorun çıkarma."].pick_random()) % nm
	if vid != "" and LazyFx.g("WorldRelations").at_war(vid, Progress.home()):
		return L.t(["%s... Düşman köyün ünlü ninjası burada ne arıyor?", "Sen %s'sin, değil mi? Askerlerimizi sen öldürdün..."].pick_random()) % nm
	if Kage.is_kage():
		return L.t(["Bir %s burada! Köyümüze hoş geldiniz.", "(fısıltıyla) Bak, şu %s... Gerçekten o mu?"].pick_random()) % L.t(Progress.kage_title(Progress.home()))
	return L.t(["Sen %s değil misin? Adını her yerde duyuyoruz!", "%s! Hikâyelerini çocuklara anlatıyorlar.", "Vay... %s. Seni böyle yakından görmek!"].pick_random()) % nm


## Sivil seni görünce kaçar mı (Villager)
static func feared_by(v: Node) -> bool:
	if pr().is_empty() or v.get("interior"):
		return false
	var vid: String = LazyFx.g("VillageFall").vid_at(v.global_position, 1.1)
	# kendi köyünde (vatandaşıysan) eski suçların yüzünden kimse kaçmaz: köy seni kabul etti (2026-12-16 Discord: kaçaklıktan
	# Konoha vatandaşlığına geçen oyuncudan siviller hâlâ "adını duydum, yaklaşma" diye kaçıyordu; eskiden Kage ya da 1000 itibar şarttı)
	if vid != "" and vid == Progress.home() and not Orgs.is_rogue():
		return false
	if infamy() >= 55:
		return true
	return vid != "" and vid != Progress.home() and fame() >= 50 and LazyFx.g("WorldRelations").at_war(vid, Progress.home())


## Yolda karşılaşmalar (Kage._process): katılmak isteyen genç / seni öldürmeye gelen
static func tick(dt: float) -> void:
	if pr().is_empty() or Game.player == null or Missions.quiet() or (Interiors.inst != null and Interiors.inst.inside != ""):
		return
	_t -= dt
	if _t > 0.0:
		return
	_t = randf_range(EVERY.x, EVERY.y)
	var pl = Game.player
	var in_village: bool = LazyFx.g("VillageFall").vid_at(pl.global_position, 1.0) != ""
	var fm := fame()
	var inf := infamy()
	if in_village:
		return   # olaylar yolda (köyün içinde olay oyuncunun yanında doğmaz)
	if (inf >= 30 or fm >= 60) and randf() < float(maxi(inf, fm - 20)) / 150.0:
		_hunter()
	elif fm >= 45 and not Orgs.is_rogue() and randf() < float(fm) / 160.0:
		_admirer()


## Seni öldürmeye gelen: dünyanın gerçek bir kaçağı; ancak kazanabileceğine inanıyorsa gelir
static func _hunter() -> void:
	if LazyFx.g("Awareness").pursuit_busy():
		return
	var me := float(pr().get("level", 1))
	var cs: Array = WorldPeople.all().values().filter(func(q): return WorldPeople.alive(q) and WorldPeople.is_rogue(q) and not q.get("missing", false) and not q.get("porg", false) and not WorldAkatsuki.is_member(q) and float(q["level"]) >= me * 0.65)
	if cs.is_empty():
		return
	var q: Dictionary = cs.pick_random()
	var pl = Game.player
	var e: Enemy = Kage._real_ninja(q, "enemy")
	Game.get_tree().current_scene.add_child(e)
	LazyFx.g("Awareness").seek([e])   # yerini bilmez: uzaktan gelir, arar
	var L = LazyFx.g("Lang")
	var why: String = L.t("başındaki ödül için") if infamy() >= fame() else L.t("adını duyurmak için")
	Hud.banner(L.t("PEŞİNDE BİRİ VAR"), L.t("%s seni %s öldürmeye geldi!") % [String(q["name"]), why], Color(1, 0.45, 0.35))
	WorldPeople.log_event(q, "%s'yi öldürmek için yola çıktı" % String(pr().get("name", "")))


## Yanına katılmak isteyen genç: konuşunca dostun olur, yer varsa takımına girer
static func _admirer() -> void:
	var pl = Game.player
	var v := Villager.new()
	v.role = "walker"
	var f: bool = randf() < 0.5
	var lk: Dictionary = CharacterModel.default_look()
	lk["gender"] = "f" if f else "m"
	lk.merge(LazyFx.g("Outfits").roll("genin", Progress.home()), true)
	lk["age"] = "young"
	lk["whole"] = true
	var given: String = (ClanWorld.GIVEN_F if f else ClanWorld.GIVEN_M).pick_random()
	v.display_override = given
	v.look_extra = lk
	var L = LazyFx.g("Lang")
	v.lines_override = [L.t("Adını her yerde duydum! Senin yanında yetişmek istiyorum.")]
	Game.get_tree().current_scene.add_child(v)
	var dir := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized()
	var at: Vector3 = pl.global_position + dir * 18.0
	at.y = Game.ground_height(at.x, at.z)
	v.global_position = at
	v.home = at
	v.goal = pl.global_position
	visitor = v
	var t := 0.0
	while is_instance_valid(v) and t < 40.0:
		await Game.get_tree().create_timer(0.3).timeout
		t += 0.3
		if not is_instance_valid(v) or Game.player == null:
			return
		v.goal = Game.player.global_position
		v.wait = 0.0
		if v.global_position.distance_to(Game.player.global_position) < 2.6 and not Hud.dialog_open():
			v.model.play("talk", 0.2)
			Hud.dialog(given, L.t("%s! Seni yıllardır duyuyorum. Lütfen beni yanına al; ne istersen öğrenirim.") % String(pr().get("name", "")), [
				{"label": L.t("Gel, yanımda yürü"), "cb": func():
					var id: String = LazyFx.g("Friends").add_person(given, lk, 1, "admirer", Progress.home(), v.global_position, L.t("Hayranın"))
					LazyFx.g("Friends").all()[id]["bond"] = 55
					LazyFx.g("Friends").set_party(id, true)
					v.vanish()},
				{"label": L.t("Henüz değil, önce kendini geliştir"), "cb": func(): v.vanish()}])
			break
