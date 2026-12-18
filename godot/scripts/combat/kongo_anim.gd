extends RefCounted
## Kongōnyoi (Enma'nın dönüştüğü asa): Hiruzen'in Orochimaru'ya karşı kullandığı bōjutsu (bölüm 69-70), Blender'da oyunun
## iskeletinde kuruldu, oradan ölçülüp gövde mekaniği anahtarlarına çevrildi (data/anim/kongo_N.json; "bl" asanın yönü, "lo" sol elin
## sap üstündeki yeri). Asanın kendisi aynı klibi eş zamanlı oynar (fx/kongo_fx.gd).
## 1 Kesa: sağ omuzdan çapraz iniş · 2 Gyaku Harai: soldan sağa yatay süpürme · 3 arka uçla aşağıdan yukarı · 4 Mae-geri: ön tekme ·
## 5 Enma'nın kolu asadan çıkar, boğazdan yakalayıp çeker · 6 bitiriş: tam dönüş, uzayan asa geniş süpürür
const BM = preload("res://scripts/combat/temel_bm.gd")
const EFF := ["rod", "rod", "rod_arka", "ankL", "rod_el", "rod"]   # ön uç / arka uç / sol ayak / Enma'nın eli
const REACH := [1.51, 1.67, 1.33, 1.13, 2.72, 3.22]   # vuran ucun kökten uzaklığı (m)


static func steps() -> Array:
	var out := []
	for i in 6:
		var s: Dictionary = BM.measured("kongo_%d" % (i + 1))
		s["two"] = true
		s["eff"] = EFF[i]
		s["eff_fw"] = REACH[i] - (0.45 if i != 3 else 0.0)   # sapın ucuyla değil, ucun gerisiyle değecek kadar yaklaşır
		out.append(s)
	return out
