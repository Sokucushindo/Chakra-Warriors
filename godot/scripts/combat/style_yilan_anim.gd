extends RefCounted
## Yol tarzı — Yılan (Orochimaru, Sen'eijashu). YAKIN, SAF TAİJUTSU: kombo içinde yılan / Kusanagi / jutsu / efekt YOK.
## Kanon (Narutopedia, refs/yilan_tai): Orochimaru taijutsuda usta, bedeni esneyip kıvrılır (Jūnan Kaizō); Anko'nun alçak, kıvrak
## yakın dövüşü. Hareketler gerçek dövüş sanatı kayıtlarından ölçülmüş gövde mekaniği anahtarları (BodyMech) + yılan gövdesi kuralı
## (tools/anim/snakify.py: hep alçak kalça, kalçadan göğse, göğüsten başa gecikmeli S dalgası; baş rakipte):
## 0 Hebi Kiba (açık elle karına parmak saplaması), 1 Uwabami-uchi (alçak kamçı kroşe), 2 Hebi Mikazuki (yay çizen dış tekme),
## 3 Jagyaku-geri (böğre döner tekme), 4 Hebi Rasen (geri dönerek kamçı tekme), 5 Ōja-geri (akrobatik capoeira tekmesi, uçurur).
## Üretici: tools/anim/mkyilan.sh

const TemelBM = preload("res://scripts/combat/temel_bm.gd")
const NAMES := ["yilan_kiba", "yilan_uwabami", "yilan_mikazuki", "yilan_jagyaku", "yilan_rasen", "yilan_oja"]
static var _ms := []


static func steps() -> Array:
	if _ms.is_empty():
		for nm in NAMES:
			var d := TemelBM.measured(nm)
			if d.is_empty():
				push_error("Yılan adımı yok: " + nm)
				return []
			_ms.append(d)
	return _ms
