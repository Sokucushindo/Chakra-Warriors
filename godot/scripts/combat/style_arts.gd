extends RefCounted
## DÖVÜŞ TARZI TEKNİKLERİ (2026-12-10, kullanıcı gece listesi: "dövüş tarzlarının HEPSİ baştan — jutsu sınırı yok, yaratıcı, göze hitap
## eden; bijū tarzlarına dokunma"). Tarzın ölçülmüş taijutsu gövdesi (TaiStyles) aynı kalır; kombonun ortasında ve bitirişinde tarzın
## sahibinin KANON tekniği oyundaki gerçek jutsusuyla (Jutsu.execute: kendi efekt kodu, kendi hasar dengesi) kombonun içine örülür:
## Neji Kūshō ile açar 64 Avuç ile bitirir, Naruto Rasengan'la açar Uzumaki Rendan'la bitirir, Raikage Suihei Choppu -> Rariatto...
## Ortak / hazır efekt yok: görünen her şey o jutsunun kendi kodu. Bedel: chakra (tekniğin ücretinin bir kısmı) + tarz başına bekleme;
## chakra yetmez ya da bekleme sürüyorsa adım saf taijutsu kalır. Oyuncu ve düşman AYNI yol (TaiStyles.strike her ikisinden çağrılır).
## Bijū tarzları (style_jin_*, style_jubi) ve Hachibi yolu bilerek yok.

## tarz -> [orta adım (i=2) tekniği, bitiriş (i=5) tekniği]; "" = o adım saf taijutsu
const ARTS := {
	"style_juken": ["hakke_kusho", "juuken_64"],                  # Neji / Hinata: uzaktan avuç dalgası, 64 Avuç
	"style_akimichi": ["chodan_bakugeki", "nikudan"],             # Chōji: dev avuç darbesi, insan tankı
	"style_inuzuka": ["tsuga", "gatsuga"],                        # Kiba: Tsūga burgusu, ikili Gatsūga
	"style_kaguya": ["yanagi_no_mai", "sawarabi_no_mai"],         # Kimimaro: söğüt dansı, eğrelti kemik ormanı
	"style_hozuki": ["mizudeppo_no_jutsu", "suiton_suika_bakuso_no_jutsu"],   # Suigetsu: su tabancası, su patlaması
	"style_aburame": ["hijutsu_mushidama", "aburame_mushi_hashira"],  # Shino: böcek küresi, böcek hortumu
	"style_yuki": ["hyoton_senbon", "hyoton_spears"],             # Haku: buz iğneleri, Sensatsu Suishō
	"style_sabaku": ["suna_shuriken", "sabaku_kyu"],              # Gaara: kum shuriken, Sabaku Kyū
	"style_sakin": ["sakin_tsubute", "jiton_sakin_taiso"],        # Rasa: altın tozu taneleri, Sakin Taisō
	"style_satetsu": ["satetsu_shigure", "satetsu_kesshu"],       # Üçüncü Kazekage: demir kumu yağmuru, kristal ok
	"style_uzumaki": ["rasengan", "uzumaki_naruto_rendan"],       # Naruto
	"style_yotsuki": ["raigyaku_suihei_choppu", "raiton_rariatto"],   # Raikage A
	"style_kakuzu": ["raikyu", "futon_atsugai"],                   # Kakuzu: kalp maskeleri
	"style_gama": ["kebari_senbon", "odama_rasengan"],            # Jiraiya
	"style_chidori": ["chidori_nagashi", "raiton_chidori"],       # Sasuke
	"style_hiraishin": ["hiraishingiri", "hiraishin_ni_no_dan"],  # Minato (bıçak fırlatmaz: ışınlanmalı kesik + Ni no Dan)
	"style_tip": ["okasho", "tsutenkyaku"],                       # Tsunade
	"style_jinton": ["jinton_genkai_hakuri_no_jutsu", "jinton_bunretsu_genkai_hakuri"],   # Ōnoki
	"style_silah": ["buki_kuchiyose", "soshoryu"],                # Tenten
	"style_rinnegan": ["bansho_ten_in", "shinra_tensei"],         # Pain
	"style_kagit": ["kami_shuriken", "kami_no_shisha_no_jutsu"],  # Konan
	"style_sumi": ["hoki_sumi_ryu", "hoki_sumi_tora"],            # Sai
	"style_akasuna": ["kugutsu_fundan", "kugutsu_samidare"],      # Sasori
	"style_kil": ["kibaku_nendo", "ningyo_kibaku_nendo"],         # Deidara
	"style_nara": ["kagemane", "kage_kubi"],                      # Shikamaru
	"style_hatake": ["hatake_ninken", "raikiri"],                 # Kakashi
	"style_sarutobi": ["shihohappo_shuriken", "sarutobi_haisekisho"],   # Hiruzen / Asuma
	"style_senju": ["mokuton_mokusatsu_shibari_no_jutsu", "mokuton_jukai_kotan"],   # Hashirama
	"style_kurosuki": ["kurosuki_ikazuchi_kiba", "rairyu_no_tatsumaki"],   # Raiga
	"style_iburi": ["iburi_kemuri_ude", "iburi_kemuri_senzan"],
	"style_kamizuru": ["kamizuru_hari", "kamizuru_bees"],
	"style_ranton": ["kuroi_kaminari", "ranton_reiza_sakasu"],    # Darui
	"style_yoton": ["yoton_shakugaikoken", "yoton_sekkaigyo_no_jutsu"],   # Kurotsuchi
	"style_bakuton": ["bakuton_jiraiken", "bakuton_dai_jiraiken"],    # Gari
	"style_shakuton": ["shakuton_shakkyu", "shakuton_kajosatsu"], # Pakura
	"style_shoton": ["shoton_suishoto", "shoton_kessho_gokakuro"],    # Guren
	"style_mokuton": ["mokuton_shichuro_no_jutsu", "mokuton_daijurin_no_jutsu"],   # Yamato
	"style_koton": ["koton_koken", "koton_kotai_tossin"],
	"style_taiton": ["taiton_kyofu_reppa", "taiton_tenku_rasen_otoshi"],
	"style_meiton": ["meiton_kyuin_sho", "meiton_yami_no_te"],
	"style_jinsoku": ["jinsoku_zanzo", "jinsoku_hyakuretsuken"],
	"style_deiton": ["deiton_kodei_kasen", "deiton_doronuma_hikizuri"],
	"style_jugo": ["", "senninka"],                               # Jūgo: lanet işaretiyle dönüşerek bitirir
}
const SLOT_STEP := [2, 5]          # hangi kombo adımında
const CD := [7.0, 13.0]            # aynı kişi için tarz tekniği bekleme süresi (sn)
const COST_K := 0.55               # tekniğin chakra ücretinin bu kadarı


static func has(id: String) -> bool:
	return ARTS.has(id)


## Kombo adımı vuruşunda çağrılır (TaiStyles.strike). true = teknik ateşlendi
static func strike(id: String, i: int, who: Node3D) -> bool:
	if not ARTS.has(id) or not is_instance_valid(who):
		return false
	var slot := SLOT_STEP.find(i)
	if slot < 0:
		return false
	var jid: String = ARTS[id][slot]
	if jid == "" or not Data.jutsu.has(jid):
		return false
	var key := "sa_t%d" % slot
	var now := Time.get_ticks_msec() / 1000.0
	if now < float(who.get_meta(key, 0.0)):
		return false
	if who.has_method("has_status") and (who.has_status("sealed") or who.has_status("chakra_lock")):
		return false
	var jd: Dictionary = Data.jutsu[jid]
	var cost := float(jd.get("cost", 20)) * COST_K
	if not "chakra" in who or float(who.chakra) < cost:
		return false
	var K = load("res://scripts/combat/keyed_combos.gd")
	var tg = K._near_foe(who, 14.0)
	if tg == null:
		return false
	who.chakra = float(who.chakra) - cost
	who.set_meta(key, now + CD[slot])
	Jutsu.execute(who, jid, tg)
	Combat.popup_text(who.global_position + Vector3.UP * 2.5, String(jd.get("name", jid)), Color(1.0, 0.88, 0.55) if slot == 1 else Color(0.8, 0.92, 1.0))
	return true
