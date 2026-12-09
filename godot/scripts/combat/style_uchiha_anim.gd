extends RefCounted
## Dövüş tarzı — Uchiha-ryū. YAKIN, SAF TAİJUTSU: kombo içinde jutsu / efekt / atış YOK (Katon, Chidori kendi jutsularıdır).
## Kanon (Narutopedia, refs/uchiha_tai): Sharingan rakibin hareketini okur, Uchiha açığı görüp karşılık verir (Madara Dördüncü
## Tümen'e karşı yalnız bedenle: kaçınır, karşılar, rakip tepki veremeden vurur; Itachi'nin darbeleri rakibi uzağa savurur;
## Sasuke'nin Shishi Rendan'ı: böğre tekme, bitiriş topuk inişi). Hareketler gövde mekaniği anahtarları (BodyMech),
## gerçek dövüş sanatı kayıtlarından ölçülmüş + oyun temposu (kural anim-own-rules):
## 0 Mikiri Uraken (öndeki elle ters yumruk), 1 Kaeshi-zuki (karşılık direkti), 2 Yoko-geri (arka bacakla yan tekme),
## 3 Chūdan Mawashi (böğre döner tekme, Shishi Rendan), 4 Ushiro-geri (sert geri tekme),
## 5 Shishi Otoshi (Shishi Rendan bitirişi: topuk inişi, yere serer). Üretici: tools/anim/mkuchiha.sh

const TemelBM = preload("res://scripts/combat/temel_bm.gd")
const NAMES := ["uchiha_uraken", "uchiha_kaeshi", "uchiha_yoko", "uchiha_chudan", "uchiha_ushiro", "uchiha_shishi"]
static var _ms := []


static func steps() -> Array:
	if _ms.is_empty():
		for nm in NAMES:
			var d := TemelBM.measured(nm)
			if d.is_empty():
				push_error("Uchiha adımı yok: " + nm)
				return []
			_ms.append(d)
	return _ms
