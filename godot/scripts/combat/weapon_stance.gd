extends RefCounted
## SİLAH DURUŞLARI (2026-12-05, oyuncu önerisi: "weapon stances" + "Kusanagi tarzı kılıçlarda ters tutuş"): her silahta
## Hafif / Orta / Ağır duruş. Oyuncu (duruş tuşu) ve yapay zekâ (kişiliğine + rakibin bloğuna göre) AYNI tablodan okur.
## Hafif: hızlı, az hasar, rakibin bloğunu az yorar. Orta: silahın kendi kombosu (değişmez).
## Ağır: yavaş, çok hasar, bloğu çok yorar (çoğu zaman kırar), son iki vuruş yere serer.
## Kılıç ailesi: Hafif = ters tutuş (gyakute) — kendi kombosu, bekleme duruşu ve bloğu (ref lazimdirrrr / lazimbabacum);
## Ağır = iki elle (ryōte) — kendi kombosu ve bekleme duruşu (chūdan). Kısa bıçaklarda (tantō) Hafif = ters tutuş.

const WeaponBM = preload("res://scripts/combat/weapon_bm.gd")
const KeyedCombos = preload("res://scripts/combat/keyed_combos.gd")
const IDS := ["hafif", "orta", "agir"]
const NAMES := {"hafif": "Hafif duruş", "orta": "Orta duruş", "agir": "Ağır duruş"}
## uzun tek elli kılıçlar: ters tutuş + iki elle
const KEN := ["katana", "kusanagi", "chokuto", "kokuto", "kurosawa", "hono_ken", "gariando", "naitosodo", "wakizashi"]
## kısa bıçaklar: ters tutuş (iki elle tutulmaz)
const TAN := ["tanto", "hakko_chakura_to", "kunai_to"]
## [hız, hasar, savurma, blok yorgunluğu]
const MUL := {"hafif": [1.2, 0.8, 0.75, 0.7], "orta": [1.0, 1.0, 1.0, 1.0], "agir": [0.82, 1.3, 1.5, 1.6]}


static func valid(st: String) -> String:
	return st if st in IDS else "orta"


static func next(st: String) -> String:
	return IDS[(IDS.find(valid(st)) + 1) % IDS.size()]


## Bu silah + duruşta oynanacak kombo (KeyedCombos kimliği); "" = silahın kendi kombosu
## 2026-12-06: HER yakın dövüş silahı üç duruşta ayrı kombo (WeaponBM, gövde mekaniği): Hafif / Ağır = ailenin kendi teknikleri,
## Orta = silahın kendi kanon kombosu (gövde mekaniğine çevrilmiş) ya da kombosu yoksa ailenin Orta kombosu. Menzilli silah: kendi kombosu.
static func combo_id(wid: String, st: String) -> String:
	var fam := WeaponBM.family(wid)
	if fam == "":
		return wid
	st = valid(st)
	if st == "orta":
		return wid if KeyedCombos.TABLE.has(wid) else WeaponBM.cid(fam, "orta")
	return WeaponBM.cid(fam, st) + "~" + String(LazyFx.g("Gear").base_id(wid))   # silaha özel Hafif / Ağır dizisi


static func rev_grip(wid: String, st: String) -> bool:
	return st == "hafif" and WeaponBM.family(wid) in ["ken", "tan"]


static func two_hand(wid: String, st: String) -> bool:
	return st == "agir" and WeaponBM.family(wid) == "ken"


## Bekleme / koşu duruşu (PoseOverlay.STANCE); "" = silahın kendi duruşu
static func idle_pose(wid: String, st: String) -> String:
	if rev_grip(wid, st):
		return "w_gyaku"
	if two_hand(wid, st):
		return "w_ryote"
	return ""


## Blok türü (PoseOverlay._weapon_guard); "" = silahın kendi bloğu
static func guard_kind(wid: String, st: String) -> String:
	if rev_grip(wid, st):
		return "rsword"
	if two_hand(wid, st):
		return "sword2"
	return ""


static func spd(st: String) -> float:
	return float(MUL[valid(st)][0])


static func dmg(st: String) -> float:
	return float(MUL[valid(st)][1])


static func knock(st: String) -> float:
	return float(MUL[valid(st)][2])


static func guard_cost(st: String) -> float:
	return float(MUL[valid(st)][3])


## Saldıranın şu anki duruşu (oyuncu: profil; düşman: kendi seçimi)
static func of(who) -> String:
	if who == null or not is_instance_valid(who):
		return "orta"
	if who == Game.player:
		return valid(String(Game.profile.get("wstance", "orta")))
	return valid(String(who.get("wstance"))) if who.get("wstance") != null else "orta"


## Yapay zekâ: rakip çok blok yapıyorsa ağıra geçer (bloğu kırar), rakip kaçıyor / canı azsa hafife, yoksa kişiliğine göre
static func ai_pick(seed: int, foe_guarding: bool, foe_low: bool) -> String:
	if foe_guarding:
		return "agir"
	if foe_low:
		return "hafif"
	return IDS[absi(seed) % 3]
