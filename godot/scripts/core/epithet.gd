extends RefCounted
## Lakap (2026-11-30 Discord isteği: "NPC'ler sana lakap taksın, Sharingan'ın Kakashi'si gibi; herkes için").
## Kanon: lakabı dünya takar, yaptığın şeyden (Sharingan Kakashi / Bin Jutsu'lu Kakashi, Sarı Şimşek, Kızıl Kızgın Habanero,
## Sisli Gizli Köyün Şeytanı). Burada da: gözün, en çok ustalaştığın dal / doğa, en çok kullandığın teknik, taşıdığın canavar,
## öğrendiğin teknik sayısı, dökülen kan, yakaladığın kaçaklar, Akatsuki... gerçek verilerden puanlanır; dünya seni yeterince
## tanıyınca (Renown.fame / infamy) en belirgin yanınla anılırsın. Lakap yaptıkların değiştikçe değişebilir (belirgin üstünlükle).
## Lakabı ilk kez yakındaki bir köylü / ninja söyler; sonra köylüler, yabancı köyler, Bingo Kitabı bu adla anar.
const EVERY := 45.0
const FAME_MIN := 25

## anahtar: [TR kalıp, EN kalıp]  (%s = oyuncunun adı; jutsu kalıbında ikinci %s teknik adı)
const T := {
	"rinnegan": ["Rinnegan'lı %s", "%s of the Rinnegan"],
	"ems": ["Ebedî Göz %s", "%s of the Eternal Eye"],
	"mangekyo": ["Mangekyō'lu %s", "%s of the Mangekyō"],
	"sharingan": ["Sharingan %s", "%s of the Sharingan"],
	"byakugan": ["Her Şeyi Gören %s", "%s the All-Seeing"],
	"tenseigan": ["Ak Ay %s", "%s of the Pale Moon"],
	"jogan": ["Ak Göz %s", "%s of the Pure Eye"],
	"ketsuryugan": ["Kan Gözlü %s", "%s of the Blood Eye"],
	"jin": ["%s Taşıyıcısı %s", "%s, Host of the %s"],
	"thousand": ["Bin Jutsu'lu %s", "%s of a Thousand Jutsu"],
	"jutsu": ["%s %s", "%s of the %s"],
	"katon": ["Kızıl Alev %s", "%s the Crimson Flame"],
	"suiton": ["Sisli %s", "%s of the Mist Tide"],
	"raiton": ["Şimşek %s", "%s the Lightning"],
	"fuuton": ["Kasırga %s", "%s the Whirlwind"],
	"doton": ["Dağ %s", "%s the Mountain"],
	"taijutsu": ["Demir Yumruk %s", "%s the Iron Fist"],
	"kenjutsu": ["Kılıç %s", "%s the Blade"],
	"genjutsu": ["İllüzyoncu %s", "%s of Illusions"],
	"fuinjutsu": ["Mühürcü %s", "%s the Sealer"],
	"iryo": ["Şifalı Eller %s", "%s of the Healing Hands"],
	"senjutsu": ["Sennin %s", "%s the Sage"],
	"kuchiyose": ["Çağırıcı %s", "%s the Summoner"],
	"shurikenjutsu": ["Bin Bıçak %s", "%s of a Thousand Blades"],
	"hiz": ["Şimşek Adımlı %s", "%s the Flash"],
	"blood": ["Kanlı %s", "Bloody %s"],
	"hunter": ["Kaçak Avcısı %s", "%s the Rogue Hunter"],
	"akatsuki": ["Kızıl Bulut %s", "%s of the Red Clouds"],
	"gentle": ["Yumuşak Yumruk %s", "%s of the Gentle Fist"],
}


static func L():
	return LazyFx.g("Lang")


static func D() -> Dictionary:
	if not Game.profile.has("epithet"):
		Game.profile["epithet"] = {"key": "", "arg": "", "score": 0.0, "pending": false, "t": 0.0}
	return Game.profile["epithet"]


static func given() -> String:
	return String(Game.profile.get("name", "")).split(" ")[-1]


## Lakap metni (dile göre); yoksa ""
static func text() -> String:
	var d := D()
	var k := String(d.get("key", ""))
	if k == "" or not T.has(k):
		return ""
	var en: bool = L().is_en()
	var tpl: String = T[k][1 if en else 0]
	if k == "jin":
		var bn: String = L().t(String(d.get("arg", "")))
		return tpl % ([given(), bn] if en else [bn, given()])
	if k == "jutsu":
		var jn: String = String(d.get("arg", ""))
		return tpl % ([given(), jn] if en else [jn, given()])
	return tpl % given()


## Adaylar: [puan, anahtar, ek]
static func candidates() -> Array:
	var pr: Dictionary = Game.profile
	var M = LazyFx.g("Mastery")
	var out := []
	for e in [["rinnegan", 100.0], ["ems", 92.0], ["mangekyo", 85.0], ["tenseigan", 85.0], ["jogan", 85.0], ["sharingan", 62.0], ["byakugan", 60.0], ["ketsuryugan", 60.0]]:
		if Progress.has_eye(String(e[0])):
			out.append([float(e[1]), e[0], ""])
			break
	var held: Array = TailedBeasts.held()
	if not held.is_empty():
		out.append([90.0, "jin", String(LazyFx.g("BeastModels").INFO.get(String(held[0]), {}).get("name", String(held[0]))).split(" — ")[0]])
	var nl: int = (pr.get("learned", []) as Array).size()
	if nl >= 60:
		out.append([40.0 + nl * 0.4, "thousand", ""])
	# en çok kullanılan teknik: 120+ kez ve atışların dörtte biri
	var jc: Dictionary = pr.get("jcast", {})
	var tot := 0
	var best := ""
	for j in jc:
		tot += int(jc[j])
		if best == "" or int(jc[j]) > int(jc[best]):
			best = j
	if best != "" and int(jc[best]) >= 120 and float(jc[best]) >= tot * 0.25 and Data.jutsu.has(best):
		out.append([55.0 + int(jc[best]) * 0.05, "jutsu", String(Data.jutsu[best].get("name", best)).split(" (")[0].split(": ")[-1]])   # "Katon: Gōkakyū" -> "Gōkakyū"
	# en yüksek ustalık dalı / doğa (yalnız belirgin üstünse)
	for k in ["taijutsu", "kenjutsu", "genjutsu", "fuinjutsu", "iryo", "senjutsu", "kuchiyose", "shurikenjutsu", "hiz"]:
		var v: float = M.get_v(pr, k)
		if v >= 60.0:
			var key: String = "gentle" if k == "taijutsu" and String(pr.get("clan", "")) == "hyuga" else k
			out.append([v * 0.6, key, ""])
	for el in ["katon", "suiton", "raiton", "fuuton", "doton"]:
		var ev: float = M.el_v(pr, el)
		if ev >= 60.0:
			out.append([ev * 0.62, el, ""])
	var st: Dictionary = pr.get("stats", {})
	if int(st.get("kills", 0)) >= 150:
		out.append([45.0 + int(st["kills"]) * 0.05 + (20.0 if Orgs.is_rogue() else 0.0), "blood", ""])
	if int(st.get("bingo_caught", 0)) >= 5:
		out.append([50.0 + int(st["bingo_caught"]) * 3.0, "hunter", ""])
	if WorldAkatsuki.player_in():
		out.append([70.0, "akatsuki", ""])
	out.sort_custom(func(a, b): return float(a[0]) > float(b[0]))
	return out


## Kage._process: arada dünyanın sana taktığı ad güncellenir
static var _t := 20.0
static func tick(dt: float) -> void:
	_t -= dt
	if _t > 0.0 or Game.profile.is_empty() or Game.player == null:
		return
	_t = EVERY
	var d := D()
	var R = LazyFx.g("Renown")
	if maxi(R.fame(), R.infamy()) < FAME_MIN:
		return
	var cs := candidates()
	if cs.is_empty():
		return
	var top: Array = cs[0]
	var cur := String(d.get("key", ""))
	# değişim: ilk lakap ya da yenisi belirgin üstün (eski lakap hâlâ adaysa %25 fark) ve en az ~10 dk geçti
	var cur_score := 0.0
	for c in cs:
		if String(c[1]) == cur and String(c[2]) == String(d.get("arg", "")):
			cur_score = float(c[0])
	if cur != "" and (String(top[1]) == cur and String(top[2]) == String(d.get("arg", "")) or float(top[0]) < cur_score * 1.25 or Time.get_unix_time_from_system() - float(d.get("t", 0.0)) < 600.0):
		if bool(d.get("pending", false)):
			_announce()
		return
	d["key"] = String(top[1])
	d["arg"] = String(top[2])
	d["t"] = Time.get_unix_time_from_system()
	d["pending"] = true
	_announce()


## Lakabı ilk kez yakındaki biri söyler (köyde ya da yolda biri yoksa sonraki fırsatta)
static func _announce() -> void:
	var d := D()
	var pl = Game.player
	if pl == null or (Interiors.inst != null and Interiors.inst.inside != "") or Hud.dialog_open():
		return
	var best = null
	var bd := 30.0
	for v in Game.get_tree().get_nodes_in_group("talkers"):
		if v is Villager and v.visible and not v.get("interior") and v.global_position.distance_to(pl.global_position) < bd:
			bd = v.global_position.distance_to(pl.global_position)
			best = v
	if best == null:
		return
	d["pending"] = false
	var nick := text()
	var lines := ["Bak! «%s»! Herkes seni konuşuyor.", "Sen... «%s» değil misin?", "«%s» geçiyor! Adın her yerde."]
	best.say(L().t(String(lines.pick_random())) % nick, 4.0)
	Hud.banner(L().t("YENİ LAKAP"), L().t("Dünya artık seni «%s» diye anıyor.") % nick, Color(1, 0.82, 0.45))
	LazyFx.g("Journal").add(L().t("Dünya artık seni «%s» diye anıyor.") % nick, "milestone")


## Köylünün / yabancının sözüne lakap (Talk / Renown kullanır): "" = yok ya da bu sefer anmadı
static func greet(chance := 0.3) -> String:
	var nick := text()
	if nick == "" or randf() > chance:
		return ""
	return L().t(["«%s»! Seni görmek ne güzel.", "Herkes seni «%s» diye anıyor.", "«%s»... Hikâyelerin bize kadar ulaştı.", "Sen «%s» olmalısın, değil mi?"].pick_random()) % nick
