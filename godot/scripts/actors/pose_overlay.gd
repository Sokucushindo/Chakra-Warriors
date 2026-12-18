class_name PoseOverlay
extends SkeletonModifier3D
## Animasyonun üstüne prosedürel pozlar: Naruto koşusu (kollar geride), mühür yapma, tekme, duvar eğilmesi.
## Her poz: {kemik: Quaternion (kemiğin animasyonlu pozuna göre ek dönüş, kemiğin yerel uzayında)}

var weights = {}      # poz adı -> mevcut ağırlık
var targets = {}      # poz adı -> hedef ağırlık
var speed = 10.0
var poses = {}
var head_scale = 1.0   # çocuk/genç oranları: büyük kafa
var chest_scale = 1.0
var limb_scale = 1.0    # çocuk: ince kol ve bacaklar
var hide := {}          # kemik -> true: kemik (ve çocukları) görünmez küçülür (Shuradō: bilekten kopan el)
var bulk := {}          # kemik -> kalınlık (Gōsuiwan: kol kasları suyla şişer); el/ayak çocuğu orantılı kalır
var fist := {}          # "Left"/"Right" -> 0..1 yumruk (parmaklar avuca kıvrılır; Bubun Baika dev yumruğu)
var grow := {}          # kemik -> düzgün büyüme (Akimichi Bubun Baika / Chōharite: gerçek kol ve el devleşir; çocuk kemikler de büyür)
var leg_len = 1.0       # çocuk: kısa bacaklar (model yere indirilir)
# vücut tipi (Aging / CharacterModel.apply_shape): gerçek kemik ölçeği, yaş oranlarının üstüne çarpılır
var b_arm = 1.0         # kol kalınlığı
var b_leg = 1.0         # bacak kalınlığı
var b_chest = 1.0       # omuz / üst göğüs genişliği
var b_rib = 1.0         # göğüs kafesi
var b_belly := Vector2.ONE   # bel: (yan, ön-arka)
var b_neck = 1.0
var b_face = 1.0        # yüz dolgunluğu
var stoop = 0.0         # yaşlılık kamburu (radyan)
var foot_pitch = 0.0    # VRoid kadın ayağı (topuklu ayakkabı kalıbı): ayağı düzle (derece)
var toe_pitch = 0.0     # VRoid: içe aktarıcı ayak parmağı kemiğini yükseltiyor; parmakları yere indirir (derece)
## Jutsu atma koreografisi (CastAnim her kare doldurur):
## {"arms": [[kemik, model-uzayı yön], ...] (ebeveynden çocuğa sırayla), "fL"/"fR": [işaret, orta, yüzük, serçe, başparmak] kıvrım (rad),
##  "spine": derece, "neck": derece, "hips_yaw": derece}
var cast_pose := {}
var probe_bones: Array = []   # son pozu istenen kemikler
var probe := {}               # kemik adı -> dünya konumu (bir önceki karenin son pozu)
var probe_all := false        # test: tüm kemiklerin katman sonrası küresel pozu (probe_pose: indeks -> Transform3D, iskelet uzayı)
var probe_pose := {}
var key_anim := {}       # anahtar karelerle el yapımı animasyon (SamehadaAnim adımı): {len, keys:[{t, crouch, hips_yaw, spine, neck, blade, b:{kemik:yön}}]}
var key_t := -1.0
var key_spd := 1.0
var time_comp := 1.0   # oyuncu: Sharingan algısında anahtar animasyon normal hızda
var key_blade := Vector3.ZERO
var key_lo := -9.0    # iki elli ölçülmüş adım: sol elin sağ yumruktan sap boyunca uzaklığı (m); -9 = silahın sabit değeri
var key_roll := 0.0   # silahın sap ekseni etrafında dönüşü (derece; gunbai kalkan itişi)   # o anki silah ucu yönü (iskelet uzayı); CharacterModel silahı buna çevirir
var charge_k := 0.0     # süper zıplama şarjı 0..1: çömelme derinliği
var glide_land := 0.0   # süzülmeden inişe hazırlık 0..1 (dizler öne, kollar dengede)
var tuck := 0.0         # havada takla / kenara tırmanış: dizler göğse, kollar dizlere sarılı 0..1 (süzülmeyi ezer)
var _t := 0.0
# darbe tepkisi: gövde/kafa vuruş yönünde savrulur, yay gibi geri döner (her darbede; animasyon klibinin üstüne)
var hit_t := 9.0
var hit_dir := Vector3.ZERO   # model uzayında itiş yönü (+Z karakterin önü)
var hit_amp := 0.0
var hit_head := false
var hit_side := 1.0
var kick_ext := 1.0   # tekme: 0 diz göğse çekili, 1 bacak tam açık (sahibi kare kare sürer; poz bitince 1'e döner)
var hit_kind := 0     # 0 yüze (baş geri savrulur), 1 karna (gövde yumruğun üstüne katlanır), 2 kroşe (gövde döner)
var _hit_n := 0


var hit_up := 0.0      # havaya fırlatma: gövde geriye kavislenir, kollar savrulur
var hit_heavy := 0.0   # ağır darbe: dizler çöker, kalça düşer
var key_mass := 0.5    # silah ağırlığı (0 hafif .. 1 ağır): kol ve silah yaylanması (KeyedCombos.mass)
var root_vel := Vector3.ZERO   # adımla ilerleme: basan ayak yerinde kalsın diye gövdenin dünya hızı (anahtar animasyonda)
var foot_ik := true    # ayaklar zemine basar (eğim / basamak)
var grounded := true   # havadayken IK yok (sahip ayarlar)


func hit_react(dir_model: Vector3, amp: float, head := false, up := 0.0, heavy := 0.0) -> void:
	hit_up = clampf(up, 0.0, 1.0)
	hit_heavy = clampf(heavy, 0.0, 1.0)
	hit_t = 0.0
	hit_dir = Vector3(dir_model.x, 0.0, dir_model.z).normalized() if Vector2(dir_model.x, dir_model.z).length() > 0.05 else Vector3(0, 0, -1)
	hit_amp = clampf(amp, 0.0, 1.4)
	hit_head = head
	_hit_n += 1
	hit_side = 1.0 if _hit_n % 2 == 0 else -1.0   # art arda darbeler sağ-sol dönüşümlü (kombo okunur)
	hit_kind = 0 if head else [1, 2, 0][_hit_n % 3]
	if heavy > 0.5:
		hit_kind = 1
const FINGERS := ["Index", "Middle", "Ring", "Little"]
const HAND_K := 1.0   # el boyu (0.9 denendi: bilekte basamak yaptı, el kola oturmadı — geri alındı) (bileğe göre); silah tutuşu ters ölçekle korunur
const FINGER_SEG := ["Proximal", "Intermediate", "Distal"]
const THUMB_SEG := ["Metacarpal", "Proximal", "Distal"]
static var STANCE := {
	"w_blade": [["RightUpperArm", Vector3(-0.22, -0.93, 0.28)], ["RightLowerArm", Vector3(-0.05, -0.35, 0.94)], ["LeftUpperArm", Vector3(0.22, -0.97, 0.06)], ["LeftLowerArm", Vector3(0.1, -0.9, 0.42)]],   # kunai: sağ el kalça önünde öne dönük, sol kol rahat aşağıda
	"w_sword": [["RightUpperArm", Vector3(-0.15, -0.8, 0.55)], ["RightLowerArm", Vector3(0.3, -0.2, 0.93)], ["LeftUpperArm", Vector3(0.2, -0.8, 0.55)], ["LeftLowerArm", Vector3(-0.45, -0.15, 0.88)]],
	"w_shakujo": [["RightUpperArm", Vector3(-0.28, -0.93, 0.2)], ["RightLowerArm", Vector3(-0.1, -0.4, 0.91)], ["LeftUpperArm", Vector3(0.2, -0.97, 0.05)], ["LeftLowerArm", Vector3(0.1, -0.9, 0.42)]],   # Shakujō: sağ elde dik, dipçik yere yakın (Kazuma duruşu)
	"w_kokuto": [["RightUpperArm", Vector3(-0.45, -0.85, -0.25)], ["RightLowerArm", Vector3(-0.2, -0.6, -0.75)], ["LeftUpperArm", Vector3(0.3, -0.75, 0.55)], ["LeftLowerArm", Vector3(-0.2, 0.3, 0.93)]],   # Raidō: kara ağız gövdenin arkasında aşağıda saklı, sol el önde
	"w_nanato": [["RightUpperArm", Vector3(-0.85, 0.1, 0.35)], ["RightLowerArm", Vector3(-0.1, 0.95, 0.25)], ["LeftUpperArm", Vector3(0.85, 0.1, 0.35)], ["LeftLowerArm", Vector3(0.1, 0.95, 0.25)]],   # Killer B Akurobatto (video 0:00): dirsekler yanda-yukarı, ön kollar dik — dirsek kılıçları dışa bakar
	"w_kubi": [["RightUpperArm", Vector3(-0.45, -0.6, 0.66)], ["RightLowerArm", Vector3(0.25, 0.75, 0.6)]],   # Zabuza: yumruk sağ omzun önünde, ağız omza yaslı geriye
	"w_shoulder": [["RightUpperArm", Vector3(-0.75, -0.25, 0.6)], ["RightLowerArm", Vector3(0.15, 0.95, 0.2)]],
	"w_dual": [["LeftUpperArm", Vector3(0.4, -0.8, 0.45)], ["LeftLowerArm", Vector3(0.1, -0.35, 0.93)], ["RightUpperArm", Vector3(-0.4, -0.8, 0.45)], ["RightLowerArm", Vector3(-0.1, -0.35, 0.93)]],
	"w_gunbai": [["RightUpperArm", Vector3(-0.5, -0.8, 0.3)], ["RightLowerArm", Vector3(0.2, 0.3, 0.93)], ["RightHand", Vector3(0.6, 0.55, 0.6)]],   # omuzda: ön izlemede beğenilen poz, biraz sağ omza çevrik (kafadan geçmez)
	"w_raijin": [["RightUpperArm", Vector3(0.0, -0.75, 0.66)], ["RightLowerArm", Vector3(0.45, 0.15, 0.88)], ["RightHand", Vector3(0.1, -0.75, 0.65)]],   # chūdan: eller göbek önünde ortada, ışın öne-yukarı (sol el IK ile kabzada)
	"w_samehada": [["RightUpperArm", Vector3(-0.5, -0.8, 0.3)], ["RightLowerArm", Vector3(0.2, 0.3, 0.93)], ["RightHand", Vector3(0.6, 0.55, 0.6)]],   # omuzda: ön izlemede beğenilen poz, biraz sağ omza çevrik (kafadan geçmez)
	"w_fan": [["RightUpperArm", Vector3(-0.85, -0.45, 0.25)], ["RightLowerArm", Vector3(-0.5, 0.3, 0.8)]],
	"w_shibuki": [["RightUpperArm", Vector3(-0.05, -0.8, 0.55)], ["RightLowerArm", Vector3(0.55, -0.1, 0.83)], ["RightHand", Vector3(0.053, -0.875, -0.48)]],   # Shibuki (ornek3): iki elle uzun saptan, sağ el karın önünde, rulo önde-solda hafif aşağıda, kâğıt yukarı
	"w_kusa": [["RightUpperArm", Vector3(-0.22, -0.88, 0.42)], ["RightLowerArm", Vector3(0.2, -0.35, 0.92)], ["RightHand", Vector3(0.1, -0.75, 0.65)]],   # Kusanagi: tek el, kılıç önde aşağı-ileri (Orochimaru gevşek duruş)
	"w_ruzgar": [["RightUpperArm", Vector3(-0.2, -0.8, 0.55)], ["RightLowerArm", Vector3(0.0, -0.1, 1.0)], ["RightHand", Vector3(-0.447, -0.894, 0.0)]],   # Rüzgar bıçağı: düz tutuş, bıçak ileri (ruzgarchakrabicagi.png)
	"w_kabuto": [["RightUpperArm", Vector3(-0.3, -0.9, 0.3)], ["RightLowerArm", Vector3(-0.05, -0.45, 0.9)], ["RightHand", Vector3(-0.333, -0.667, -0.667)], ["LeftUpperArm", Vector3(0.75, -0.25, 0.6)], ["LeftLowerArm", Vector3(-0.15, 0.95, 0.2)], ["LeftHand", Vector3(0.894, 0.0, -0.447)]],   # Kabutowari: balta sağda alçak-önde, çekiç sol omuzda (kabuto4)
	"w_kgama": [["RightUpperArm", Vector3(-0.25, -0.9, 0.35)], ["RightLowerArm", Vector3(0.15, -0.1, 0.98)], ["RightHand", Vector3(0.0, 0.0, 1.0)], ["LeftUpperArm", Vector3(0.25, -0.85, 0.45)], ["LeftLowerArm", Vector3(-0.3, -0.25, 0.92)]],   # Hanzō kusarigaması: tek el, sap önde yukarı, zincir dipten sarkar
	"w_yumi": [["RightUpperArm", Vector3(-0.22, -0.95, 0.12)], ["RightLowerArm", Vector3(-0.05, -0.6, 0.8)], ["LeftUpperArm", Vector3(0.25, -0.93, 0.2)], ["LeftLowerArm", Vector3(0.1, -0.35, 0.93)]],   # sol elde dik yay / çatal, sağ elde ok / mermi aşağıda
	"w_arbalet": [["RightUpperArm", Vector3(-0.25, -0.85, 0.45)], ["RightLowerArm", Vector3(0.2, -0.25, 0.95)], ["LeftUpperArm", Vector3(0.25, -0.85, 0.45)], ["LeftLowerArm", Vector3(-0.35, -0.15, 0.92)]],   # iki elle bel hizasında, namlu önde-aşağı
	"w_gyaku": [["RightUpperArm", Vector3(-0.22, -0.96, 0.08)], ["RightLowerArm", Vector3(-0.16, -0.95, 0.25)], ["LeftUpperArm", Vector3(0.18, -0.98, 0.05)], ["LeftLowerArm", Vector3(0.1, -0.92, 0.38)]],   # ters tutuş (ref lazimdirrrr): kol yanda sarkık, yumruk kalça önünde, ağız ön kolun boyunca arkaya-yukarı, sırtın arkasından öbür yana taşar
	"w_ryote": [["RightUpperArm", Vector3(-0.15, -0.75, 0.64)], ["RightLowerArm", Vector3(0.3, 0.1, 0.95)], ["LeftUpperArm", Vector3(0.3, -0.8, 0.52)], ["LeftLowerArm", Vector3(-0.3, 0.05, 0.95)]],   # iki elle chūdan: eller göbek önünde, uç boğaz hizasında (sol el IK ile kabzada)
	"w_tirpan": [["RightUpperArm", Vector3(-0.3, -0.85, 0.42)], ["RightLowerArm", Vector3(0.25, 0.55, 0.8)], ["RightHand", Vector3(0.98, 0.14, -0.14)]],   # tırpan omuzda: yumruk göğüs önünde, sap sağ omzun üstünden geriye, bıçaklar sırtın arkasında
}


## Bekleme pozunda silah ölçülen ekseniyle yönlendirilir: [uzun eksen (kabzadan uca), ince eksen] (iskelet uzayı)
const STANCE_AIM := {"w_gyaku": [Vector3(-0.3, 0.5, -0.81), Vector3(0.94, 0, -0.35)], "w_ryote": [Vector3(0.05, 0.5, 0.86), Vector3(1, 0, 0)]}
var stance_ax := {}   # CharacterModel._guard_axes (el kemiği uzayında silah eksenleri)


func _ready() -> void:
	var e = func(x: float, y: float, z: float) -> Quaternion:
		return Quaternion.from_euler(Vector3(deg_to_rad(x), deg_to_rad(y), deg_to_rad(z)))
	poses = {
		"ninja_run": {
			"LeftUpperArm": e.call(0, 0, 0), "RightUpperArm": e.call(0, 0, 0),
			"_LeftArmBack": 1, "Chest": e.call(18, 0, 0), "Neck": e.call(-15, 0, 0),
		},
		"bow": {"Spine": e.call(26, 0, 0), "Chest": e.call(20, 0, 0), "Neck": e.call(12, 0, 0)},   # selam: belden eğilme
		"seal": {"_Seal": 1},
		"kick": {"_Kick": 1},
		"guard": {"_Guard": 1},
		"leap": {"_Leap": 1},
		"charge": {"_Charge": 1},
		"plant": {"_Plant": 1},
		"cast": {"_Cast": 1},
		"fstance": {},
		"puppeteer": {},   # kukla yönetimi (ClanConstruct sürer): kollar önde, parmaklar iplerle oynar
		# silah duruşları (bekleme/koşu): ters tutuş kunai, iki elle kılıç, omuzda ağır silah, çift bıçak alçak, yelpaze yanda
		"w_blade": {}, "w_raijin": {}, "w_gunbai": {}, "w_sword": {}, "w_shoulder": {}, "w_kubi": {}, "w_nanato": {}, "w_kokuto": {}, "w_shakujo": {}, "w_samehada": {}, "w_dual": {}, "w_fan": {}, "w_tirpan": {}, "w_shibuki": {}, "w_kabuto": {}, "w_ruzgar": {}, "w_kusa": {}, "w_kgama": {}, "w_yumi": {}, "w_arbalet": {}, "w_gyaku": {}, "w_ryote": {},
	}


## Dövüş tarzı duruşları (silahsız, savaş hâlinde beklerken): her tarzın kendi hazır duruşu. +X karakterin solu, +Z önü.
## drop: kalça alçalması (m), legs: StyleLegs tablosu, lean: bel öne (°), twist: göğüs dönüşü (° ; eksi = sol omuz önde),
## neck: [öne, yana] (°), arms: [[kemik, yön]...], open: {"Left"/"Right": açık elin parmak yönü}, fist: {"Left"/"Right": 0..1}
static var FSTANCE := {
	# temel taijutsu (akademi): sol ayak önde, yumruklar çene hizasında
	"temel": {"drop": 0.07, "legs": "FIGHT", "lean": 5.0, "twist": -18.0, "neck": [4.0, 14.0],
		"arms": [["LeftUpperArm", Vector3(0.3, -0.55, 0.78)], ["LeftLowerArm", Vector3(-0.25, 0.75, 0.6)], ["RightUpperArm", Vector3(-0.35, -0.72, 0.58)], ["RightLowerArm", Vector3(0.22, 0.8, 0.55)]],
		"fist": {"Left": 1.0, "Right": 1.0}},
	# Jūken (Hyūga): alçak geniş duruş, sol avuç önde açık, sağ kol arkada yukarıda açık avuç
	"juken": {"drop": 0.17, "legs": "LOW", "lean": 4.0, "twist": -34.0, "neck": [2.0, 30.0],
		"arms": [["LeftUpperArm", Vector3(0.22, -0.5, 0.84)], ["LeftLowerArm", Vector3(0.02, 0.05, 1.0)], ["RightUpperArm", Vector3(-0.72, 0.05, -0.7)], ["RightLowerArm", Vector3(-0.25, 0.9, -0.35)]],
		"open": {"Left": Vector3(0.0, 0.5, 0.86), "Right": Vector3(-0.15, 0.95, -0.25)}},
	# Baika Kenpō (Akimichi): geniş sumo duruşu, dirsekler dışarıda, yumruklar kalçada
	"akimichi": {"drop": 0.15, "legs": "LOW", "lean": 6.0, "twist": 0.0, "neck": [0.0, 0.0],
		"arms": [["LeftUpperArm", Vector3(0.8, -0.58, 0.15)], ["LeftLowerArm", Vector3(-0.45, -0.45, 0.77)], ["RightUpperArm", Vector3(-0.8, -0.58, 0.15)], ["RightLowerArm", Vector3(0.45, -0.45, 0.77)]],
		"fist": {"Left": 1.0, "Right": 1.0}},
	# Shikyaku (Inuzuka): dört ayak — derin çömelik, eller önde yere yakın pençe, baş kalkık
	"inuzuka": {"drop": 0.3, "legs": "LOW", "lean": 48.0, "twist": 0.0, "neck": [-38.0, 0.0],
		"arms": [["LeftUpperArm", Vector3(0.28, -0.72, 0.63)], ["LeftLowerArm", Vector3(0.1, -0.88, 0.46)], ["RightUpperArm", Vector3(-0.28, -0.72, 0.63)], ["RightLowerArm", Vector3(-0.1, -0.88, 0.46)]],
		"fist": {"Left": 0.45, "Right": 0.45}},
	# Kaguya dansı: dik, sol kol önde uzanmış avuç aşağı, sağ el kalça yanında
	"kaguya": {"en": 0.6, "drop": 0.05, "legs": "FIGHT", "lean": 0.0, "twist": -26.0, "neck": [0.0, 22.0],
		"arms": [["LeftUpperArm", Vector3(0.18, -0.32, 0.93)], ["LeftLowerArm", Vector3(0.0, -0.12, 0.99)], ["RightUpperArm", Vector3(-0.38, -0.86, -0.33)], ["RightLowerArm", Vector3(-0.12, -0.62, 0.78)]],
		"open": {"Left": Vector3(0.0, -0.2, 0.98), "Right": Vector3(-0.1, -0.55, 0.83)}},
	# Uchiha: yan duruş, sol kol önde aşağıda gevşek, sağ el çene önünde (mühre hazır)
	"uchiha": {"drop": 0.07, "legs": "FIGHT", "lean": 3.0, "twist": -30.0, "neck": [3.0, 26.0],
		"arms": [["LeftUpperArm", Vector3(0.3, -0.84, 0.45)], ["LeftLowerArm", Vector3(0.0, -0.5, 0.87)], ["RightUpperArm", Vector3(-0.3, -0.78, 0.55)], ["RightLowerArm", Vector3(0.28, 0.78, 0.56)]],
		"open": {"Left": Vector3(0, 0.6, 0.8)}, "fist": {"Right": 1}},
	# Hōzuki: gevşek, sağ kol ileri uzanmış parmak nişan almış (Mizudeppō), sol el belde
	"hozuki": {"drop": 0.03, "legs": "FIGHT", "lean": -2.0, "twist": 22.0, "neck": [0.0, -18.0],
		"arms": [["RightUpperArm", Vector3(-0.14, -0.2, 0.97)], ["RightLowerArm", Vector3(0.0, -0.02, 1.0)], ["LeftUpperArm", Vector3(0.62, -0.74, -0.25)], ["LeftLowerArm", Vector3(-0.52, -0.6, 0.6)]],
		"open": {"Right": Vector3(0.0, 0.0, 1.0)}, "fist": {"Left": 0.8}},
	# Aburame: dimdik, kollar yanlarda hafif açık, avuçlar dışa (böcekler yenlerden çıkar), baş hafif eğik
	"aburame": {"en": 0.25, "drop": 0.0, "legs": "", "lean": 0.0, "twist": 0.0, "neck": [9.0, 0.0],
		"arms": [["LeftUpperArm", Vector3(0.5, -0.85, 0.12)], ["LeftLowerArm", Vector3(0.36, -0.86, 0.36)], ["RightUpperArm", Vector3(-0.5, -0.85, 0.12)], ["RightLowerArm", Vector3(-0.36, -0.86, 0.36)]],
		"open": {"Left": Vector3(0.3, -0.85, 0.42), "Right": Vector3(-0.3, -0.85, 0.42)}},
	# Jūgo: kambur, ağır kollar önde sarkık, yumruklar sıkılı
	"jugo": {"drop": 0.12, "legs": "LOW", "lean": 24.0, "twist": 8.0, "neck": [-16.0, -6.0],
		"arms": [["LeftUpperArm", Vector3(0.34, -0.84, 0.42)], ["LeftLowerArm", Vector3(0.08, -0.9, 0.42)], ["RightUpperArm", Vector3(-0.3, -0.7, 0.65)], ["RightLowerArm", Vector3(-0.05, -0.85, 0.52)]],
		"fist": {"Left": 1.0, "Right": 1.0}},
	# Yuki (Haku): yan duruş, sağ el yüz hizasında iki parmak (mühür), sol el önde aşağıda iğne tutar
	"yuki": {"drop": 0.08, "legs": "FIGHT", "lean": 2.0, "twist": -38.0, "neck": [2.0, 32.0],
		"arms": [["RightUpperArm", Vector3(-0.22, -0.62, 0.75)], ["RightLowerArm", Vector3(0.3, 0.9, 0.3)], ["LeftUpperArm", Vector3(0.36, -0.7, 0.62)], ["LeftLowerArm", Vector3(-0.2, -0.3, 0.93)]],
		"fist": {"Left": 0.75, "Right": 0.4}},
	# Sabaku (Gaara): kıpırdamaz — dimdik, kollar göğüste kavuşuk
	"sabaku": {"en": 0.15, "drop": 0.0, "legs": "", "lean": -2.0, "twist": 0.0, "neck": [3.0, 0.0],
		"arms": [["LeftUpperArm", Vector3(0.36, -0.82, 0.45)], ["LeftLowerArm", Vector3(-0.92, 0.12, 0.37)], ["RightUpperArm", Vector3(-0.36, -0.86, 0.36)], ["RightLowerArm", Vector3(0.93, 0.02, 0.36)]],
		"fist": {"Left": 0.5, "Right": 0.5}},
	# Uzumaki: geniş duruş, sol yumruk önde yukarıda, sağ yumruk bel hizasında gergin
	"uzumaki": {"drop": 0.1, "legs": "FIGHT", "lean": 6.0, "twist": -22.0, "neck": [2.0, 18.0],
		"arms": [["LeftUpperArm", Vector3(0.3, -0.5, 0.81)], ["LeftLowerArm", Vector3(-0.15, 0.6, 0.79)], ["RightUpperArm", Vector3(-0.5, -0.8, -0.1)], ["RightLowerArm", Vector3(0.05, -0.1, 0.99)]],
		"fist": {"Left": 1.0, "Right": 1.0}},
	# Yotsuki (Raikage): güreşçi — alçak geniş, dirsekler dışarıda, eller önde açık kavramaya hazır
	"yotsuki": {"drop": 0.16, "legs": "LOW", "lean": 12.0, "twist": 0.0, "neck": [-8.0, 0.0],
		"arms": [["LeftUpperArm", Vector3(0.76, -0.52, 0.38)], ["LeftLowerArm", Vector3(-0.2, 0.1, 0.97)], ["RightUpperArm", Vector3(-0.76, -0.52, 0.38)], ["RightLowerArm", Vector3(0.2, 0.1, 0.97)]],
		"open": {"Left": Vector3(-0.2, 0.35, 0.91), "Right": Vector3(0.2, 0.35, 0.91)}},
	# Orochimaru: alçak, öne sarkık gövde, sağ el yılan gibi ileri uzanmış
	"yilan": {"en": 1, "drop": 0.14, "legs": "LOW", "lean": 22, "twist": 10, "neck": [-18, -8],
		"arms": [["LeftUpperArm", Vector3(0.35, -0.8, 0.48)], ["LeftLowerArm", Vector3(0.15, -0.7, 0.7)], ["RightUpperArm", Vector3(-0.45, -0.6, 0.66)], ["RightLowerArm", Vector3(-0.1, -0.2, 0.97)]],
		"open": {"Right": Vector3(0, -0.1, 1), "Left": Vector3(0, 0.3, 0.95)}},
	# Jiraiya kabuki duruşu: geniş alçak, sol avuç ileri, sağ el arkada yukarıda
	"gama": {"en": 1, "drop": 0.16, "legs": "LOW", "lean": 4, "twist": -20, "neck": [0, 18],
		"arms": [["LeftUpperArm", Vector3(0.2, -0.2, 0.96)], ["LeftLowerArm", Vector3(0, 0.35, 0.94)], ["RightUpperArm", Vector3(-0.75, 0.45, -0.45)], ["RightLowerArm", Vector3(-0.3, 0.85, 0.4)]],
		"open": {"Left": Vector3(0, 0.9, 0.4), "Right": Vector3(0.2, 0.8, 0.55)}},
	# Chidori hazırlığı: alçak, sağ el aşağıda, sol el sağ bileği kavrar
	"chidori": {"en": 1, "drop": 0.16, "legs": "LOW", "lean": 16, "twist": 18, "neck": [-10, -14],
		"arms": [["LeftUpperArm", Vector3(0.15, -0.8, 0.58)], ["LeftLowerArm", Vector3(-0.55, -0.6, 0.58)], ["RightUpperArm", Vector3(-0.3, -0.85, 0.42)], ["RightLowerArm", Vector3(0.1, -0.75, 0.65)]], "fist": {"Left": 0.8, "Right": 0.5}},
	# Minato: dik hazır, sağ elde ters tutuş kunai göğüs önünde, sol el açık aşağıda
	"hiraishin": {"en": 1, "drop": 0.06, "legs": "FIGHT", "lean": 3, "twist": -15, "neck": [0, 12],
		"arms": [["LeftUpperArm", Vector3(0.45, -0.82, 0.35)], ["LeftLowerArm", Vector3(0.25, -0.6, 0.76)], ["RightUpperArm", Vector3(-0.3, -0.6, 0.74)], ["RightLowerArm", Vector3(0.45, 0.5, 0.74)]],
		"open": {"Left": Vector3(0.2, -0.4, 0.9)}, "fist": {"Right": 1}},
	# Chakra neşteri: iki el bıçak gibi açık, sağ el yukarıda
	"tip": {"en": 0.8, "drop": 0.05, "legs": "FIGHT", "lean": 2, "twist": -12, "neck": [0, 10],
		"arms": [["LeftUpperArm", Vector3(0.3, -0.75, 0.59)], ["LeftLowerArm", Vector3(-0.1, 0.1, 0.99)], ["RightUpperArm", Vector3(-0.3, -0.55, 0.78)], ["RightLowerArm", Vector3(0.2, 0.6, 0.77)]],
		"open": {"Left": Vector3(0, 0.2, 0.98), "Right": Vector3(0.1, 0.75, 0.65)}},
	# Kakuzu: iri, kollar yanlarda açık, yumruklar sıkılı
	"kakuzu": {"en": 0.6, "drop": 0.04, "legs": "FIGHT", "lean": 6, "twist": 0, "neck": [-4, 0],
		"arms": [["LeftUpperArm", Vector3(0.5, -0.8, 0.33)], ["LeftLowerArm", Vector3(0.1, -0.75, 0.65)], ["RightUpperArm", Vector3(-0.55, -0.75, 0.36)], ["RightLowerArm", Vector3(-0.2, -0.55, 0.81)]], "fist": {"Left": 1, "Right": 1}},
	# Hidan: kollar iki yana açık, baş geride
	"jashin": {"en": 0.9, "drop": 0.03, "legs": "FIGHT", "lean": -8, "twist": 0, "neck": [-14, 0],
		"arms": [["LeftUpperArm", Vector3(0.85, -0.45, 0.25)], ["LeftLowerArm", Vector3(0.6, -0.3, 0.74)], ["RightUpperArm", Vector3(-0.85, -0.45, 0.25)], ["RightLowerArm", Vector3(-0.6, -0.3, 0.74)]],
		"open": {"Left": Vector3(0.6, -0.1, 0.8), "Right": Vector3(-0.6, -0.1, 0.8)}},
	# Killer B: ritimli, sağ kol yukarıda, sol kol önde bükük
	"hachibi": {"en": 1.5, "drop": 0.08, "legs": "FIGHT", "lean": 0, "twist": 20, "neck": [0, -12],
		"arms": [["LeftUpperArm", Vector3(0.5, -0.6, 0.62)], ["LeftLowerArm", Vector3(-0.4, 0.3, 0.86)], ["RightUpperArm", Vector3(-0.6, 0.5, 0.62)], ["RightLowerArm", Vector3(-0.2, 0.9, 0.4)]], "fist": {"Left": 0.6, "Right": 0.6}},
	# Tenten: iki el göğüs önünde parşömeni tutar
	"silah": {"en": 0.9, "drop": 0.07, "legs": "FIGHT", "lean": 3, "twist": -10, "neck": [0, 8],
		"arms": [["LeftUpperArm", Vector3(0.45, -0.7, 0.55)], ["LeftLowerArm", Vector3(-0.35, 0.2, 0.92)], ["RightUpperArm", Vector3(-0.45, -0.7, 0.55)], ["RightLowerArm", Vector3(0.35, 0.2, 0.92)]], "fist": {"Left": 0.7, "Right": 0.7}},
	# Shukaku: kambur, sağ pençe kol önde aşağıda
	"jin_shukaku": {"en": 0.9, "drop": 0.14, "legs": "LOW", "lean": 20, "twist": 8, "neck": [-14, -6],
		"arms": [["LeftUpperArm", Vector3(0.4, -0.88, 0.25)], ["LeftLowerArm", Vector3(0.2, -0.8, 0.56)], ["RightUpperArm", Vector3(-0.4, -0.6, 0.7)], ["RightLowerArm", Vector3(-0.1, -0.55, 0.83)]], "fist": {"Left": 0.45, "Right": 0.45}},
	# Matatabi: kedi gibi alçak, iki pençe farklı hizada önde
	"jin_matatabi": {"en": 1.3, "drop": 0.2, "legs": "LOW", "lean": 28, "twist": 0, "neck": [-22, 0],
		"arms": [["LeftUpperArm", Vector3(0.3, -0.45, 0.84)], ["LeftLowerArm", Vector3(0, 0.1, 0.99)], ["RightUpperArm", Vector3(-0.35, -0.7, 0.62)], ["RightLowerArm", Vector3(-0.05, -0.3, 0.95)]], "fist": {"Left": 0.45, "Right": 0.45}},
	# Isobu: kabuk gardı, kollar önde sıkı çapraz
	"jin_isobu": {"en": 0.5, "drop": 0.12, "legs": "LOW", "lean": 12, "twist": 0, "neck": [0, 0],
		"arms": [["LeftUpperArm", Vector3(0.3, -0.75, 0.59)], ["LeftLowerArm", Vector3(-0.8, 0.3, 0.52)], ["RightUpperArm", Vector3(-0.3, -0.75, 0.59)], ["RightLowerArm", Vector3(0.8, 0.2, 0.56)]], "fist": {"Left": 1, "Right": 1}},
	# Son Gokū: maymun dövüşü, yumruklar baş hizasında, geniş duruş
	"jin_son_goku": {"en": 1.4, "drop": 0.15, "legs": "LOW", "lean": 8, "twist": -10, "neck": [0, 8],
		"arms": [["LeftUpperArm", Vector3(0.75, -0.1, 0.65)], ["LeftLowerArm", Vector3(-0.2, 0.9, 0.38)], ["RightUpperArm", Vector3(-0.7, -0.45, 0.55)], ["RightLowerArm", Vector3(0.3, 0.6, 0.74)]], "fist": {"Left": 1, "Right": 1}},
	# Kokuō: tekmeci, ağırlık arka bacakta, kollar alçak gard
	"jin_kokuo": {"en": 1.2, "drop": 0.08, "legs": "SHIFT", "lean": -4, "twist": -25, "neck": [0, 20],
		"arms": [["LeftUpperArm", Vector3(0.35, -0.75, 0.56)], ["LeftLowerArm", Vector3(-0.2, 0.3, 0.93)], ["RightUpperArm", Vector3(-0.4, -0.88, -0.2)], ["RightLowerArm", Vector3(-0.1, -0.5, 0.86)]], "fist": {"Left": 1, "Right": 1}},
	# Utakata: rahat, sağ el ağız hizasında (köpük çubuğu), sol kol sarkık
	"jin_saiken": {"en": 0.4, "drop": 0.02, "legs": "", "lean": 0, "twist": 0, "neck": [0, 0],
		"arms": [["LeftUpperArm", Vector3(0.3, -0.94, 0.1)], ["LeftLowerArm", Vector3(0.15, -0.95, 0.25)], ["RightUpperArm", Vector3(-0.25, -0.7, 0.67)], ["RightLowerArm", Vector3(0.3, 0.9, 0.3)]], "fist": {"Right": 0.6}},
	# Chōmei: ayak ucunda, kollar kanat gibi arkada açık
	"jin_chomei": {"en": 1.4, "drop": 0.05, "legs": "FIGHT", "lean": 10, "twist": 0, "neck": [-8, 0],
		"arms": [["LeftUpperArm", Vector3(0.8, -0.35, -0.45)], ["LeftLowerArm", Vector3(0.7, -0.5, -0.5)], ["RightUpperArm", Vector3(-0.8, -0.35, -0.45)], ["RightLowerArm", Vector3(-0.7, -0.5, -0.5)]],
		"open": {"Left": Vector3(0.7, -0.5, -0.5), "Right": Vector3(-0.7, -0.5, -0.5)}},
	# Gyūki: geniş güreşçi, kollar önde yukarıda kavramaya hazır
	"jin_gyuki": {"en": 1, "drop": 0.14, "legs": "LOW", "lean": 10, "twist": 0, "neck": [-6, 0],
		"arms": [["LeftUpperArm", Vector3(0.6, -0.2, 0.77)], ["LeftLowerArm", Vector3(-0.3, 0.5, 0.81)], ["RightUpperArm", Vector3(-0.6, -0.2, 0.77)], ["RightLowerArm", Vector3(0.3, 0.5, 0.81)]], "fist": {"Left": 0.5, "Right": 0.5}},
	# Kurama: dört ayağa yakın tilki çömelişi, sol pençe önde
	# Jinchūriki Sürüm 2 (anime altı kuyruk formu, kullanıcı ref yarakovic.png): canavar gibi dört ayağa yakın — gövde öne yatık,
	# kalça alçak, iki kol yere doğru uzanır, baş öne-yukarı kalkık (rakibe bakar)
	"jin_v2": {"en": 0.9, "drop": 0.42, "legs": "LOW", "lean": 62, "twist": 0, "neck": [-48, 0],
		"arms": [["LeftUpperArm", Vector3(0.28, -0.85, 0.45)], ["LeftLowerArm", Vector3(0.08, -0.95, 0.3)], ["RightUpperArm", Vector3(-0.28, -0.85, 0.45)], ["RightLowerArm", Vector3(-0.08, -0.95, 0.3)]],
		"open": {"Left": Vector3(0, -0.9, 0.4), "Right": Vector3(0, -0.9, 0.4)}},
	"jin_kurama": {"en": 1.2, "drop": 0.26, "legs": "LOW", "lean": 40, "twist": 0, "neck": [-32, 0],
		"arms": [["LeftUpperArm", Vector3(0.3, -0.6, 0.74)], ["LeftLowerArm", Vector3(0.1, -0.75, 0.65)], ["RightUpperArm", Vector3(-0.4, -0.82, 0.4)], ["RightLowerArm", Vector3(-0.15, -0.93, 0.33)]], "fist": {"Left": 0.45, "Right": 0.45}},
	# Kontrollü Kurama modları (Bağ, Kyūbi Chakra, Baryon; kanon Naruto): dik, hafif çömelik dövüşçü duruşu — tilki çömelişi
	# (jin_kurama) yalnız kontrolsüz pelerinde (2026-12-08 kullanıcı: "Bağ Modunda insan hâlindeyken yere dört elle uzanmayacak")
	"jin_link": {"en": 0.8, "drop": 0.08, "legs": "LOW", "lean": 10, "twist": 0, "neck": [-6, 0],
		"arms": [["LeftUpperArm", Vector3(0.35, -0.6, 0.72)], ["LeftLowerArm", Vector3(0.05, 0.35, 0.94)], ["RightUpperArm", Vector3(-0.3, -0.8, 0.5)], ["RightLowerArm", Vector3(-0.05, 0.2, 0.98)]], "fist": {"Left": 0.8, "Right": 0.8}},
	# Pain: dimdik, sağ avuç ileri uzanmış (Shinra Tensei)
	"rinnegan": {"en": 0.2, "drop": 0, "legs": "", "lean": 0, "twist": 0, "neck": [2, 0],
		"arms": [["LeftUpperArm", Vector3(0.3, -0.94, 0.1)], ["LeftLowerArm", Vector3(0.12, -0.97, 0.2)], ["RightUpperArm", Vector3(-0.15, -0.1, 0.98)], ["RightLowerArm", Vector3(0, 0.05, 1)]],
		"open": {"Right": Vector3(0, 0.85, 0.5)}},
	# Konan: dik ve zarif, kollar yanlarda açık, avuçlar öne
	"kagit": {"en": 0.3, "drop": 0, "legs": "", "lean": 0, "twist": 0, "neck": [0, 0],
		"arms": [["LeftUpperArm", Vector3(0.6, -0.75, 0.25)], ["LeftLowerArm", Vector3(0.5, -0.6, 0.6)], ["RightUpperArm", Vector3(-0.6, -0.75, 0.25)], ["RightLowerArm", Vector3(-0.5, -0.6, 0.6)]],
		"open": {"Left": Vector3(0.4, -0.3, 0.85), "Right": Vector3(-0.4, -0.3, 0.85)}},
	# Sai: sol elde açık tomar önde, sağ elde fırça omuz hizasında
	"sumi": {"en": 0.7, "drop": 0.05, "legs": "FIGHT", "lean": 2, "twist": -15, "neck": [4, 12],
		"arms": [["LeftUpperArm", Vector3(0.3, -0.65, 0.7)], ["LeftLowerArm", Vector3(-0.1, -0.05, 0.99)], ["RightUpperArm", Vector3(-0.4, -0.7, 0.59)], ["RightLowerArm", Vector3(0.1, 0.75, 0.65)]], "fist": {"Left": 0.7, "Right": 0.8}},
	# Kuklacı: iki el önde yukarıda, parmaklar ipler için açık
	"akasuna": {"en": 0.9, "drop": 0.08, "legs": "FIGHT", "lean": 4, "twist": 0, "neck": [0, 0],
		"arms": [["LeftUpperArm", Vector3(0.4, -0.45, 0.8)], ["LeftLowerArm", Vector3(-0.1, 0.7, 0.7)], ["RightUpperArm", Vector3(-0.45, -0.6, 0.66)], ["RightLowerArm", Vector3(0.15, 0.4, 0.9)]],
		"open": {"Left": Vector3(0, 0.6, 0.8), "Right": Vector3(0, 0.3, 0.95)}},
	# Deidara: rahat, sağ avuç ileri açık, sol el belde kil çantasında
	"kil": {"en": 0.7, "drop": 0.03, "legs": "FIGHT", "lean": 0, "twist": 15, "neck": [0, -10],
		"arms": [["LeftUpperArm", Vector3(0.5, -0.8, -0.3)], ["LeftLowerArm", Vector3(-0.3, -0.75, 0.58)], ["RightUpperArm", Vector3(-0.3, -0.55, 0.78)], ["RightLowerArm", Vector3(-0.05, 0, 1)]],
		"open": {"Right": Vector3(0, 0.3, 0.95)}, "fist": {"Left": 0.6}},
	# Rock Lee: sağ kol ileri uzanmış açık el, sol kol belin arkasında
	"kapi": {"en": 1.2, "drop": 0.1, "legs": "FIGHT", "lean": 0, "twist": 25, "neck": [0, -18],
		"arms": [["LeftUpperArm", Vector3(0.3, -0.8, -0.52)], ["LeftLowerArm", Vector3(-0.75, -0.3, -0.58)], ["RightUpperArm", Vector3(-0.2, -0.3, 0.93)], ["RightLowerArm", Vector3(0, 0.35, 0.94)]],
		"open": {"Right": Vector3(0, 0.8, 0.6)}, "fist": {"Left": 1}},
	# Shikamaru: çömelik, eller göğüs önünde gölge mührü
	"nara": {"en": 0.5, "drop": 0.2, "legs": "LOW", "lean": 10, "twist": 0, "neck": [4, 0],
		"arms": [["LeftUpperArm", Vector3(0.45, -0.75, 0.48)], ["LeftLowerArm", Vector3(-0.85, 0.35, 0.4)], ["RightUpperArm", Vector3(-0.45, -0.75, 0.48)], ["RightLowerArm", Vector3(0.85, 0.35, 0.4)]], "fist": {"Left": 0.3, "Right": 0.3}},
	# Kakashi: yan duruş, sol el açık önde, sağ yumruk çenede
	"hatake": {"en": 0.9, "drop": 0.08, "legs": "FIGHT", "lean": 3, "twist": -28, "neck": [0, 24],
		"arms": [["LeftUpperArm", Vector3(0.3, -0.6, 0.74)], ["LeftLowerArm", Vector3(-0.1, 0.2, 0.97)], ["RightUpperArm", Vector3(-0.3, -0.85, 0.42)], ["RightLowerArm", Vector3(0.3, 0.6, 0.74)]],
		"open": {"Left": Vector3(0, 0.5, 0.86)}, "fist": {"Right": 1}},
	# Asuma: boksör gardı, iki yumruk yüksek ve sıkı
	"sarutobi": {"en": 1.3, "drop": 0.1, "legs": "FIGHT", "lean": 8, "twist": -15, "neck": [4, 12],
		"arms": [["LeftUpperArm", Vector3(0.3, -0.65, 0.7)], ["LeftLowerArm", Vector3(-0.3, 0.85, 0.43)], ["RightUpperArm", Vector3(-0.35, -0.75, 0.56)], ["RightLowerArm", Vector3(0.3, 0.9, 0.3)]], "fist": {"Left": 1, "Right": 1}},
	# Senju: sol avuç ileri, sağ yumruk kalçada gerili
	"senju": {"en": 0.9, "drop": 0.1, "legs": "FIGHT", "lean": 2, "twist": 25, "neck": [0, -18],
		"arms": [["LeftUpperArm", Vector3(0.2, -0.4, 0.9)], ["LeftLowerArm", Vector3(0, 0.3, 0.95)], ["RightUpperArm", Vector3(-0.45, -0.75, -0.48)], ["RightLowerArm", Vector3(0.05, -0.05, 1)]],
		"open": {"Left": Vector3(0, 0.9, 0.44)}, "fist": {"Right": 1}},
	# Raiga: sağ el göğe kalkık (yıldırım çağırır), sol yumruk aşağıda
	"kurosuki": {"en": 0.9, "drop": 0.06, "legs": "FIGHT", "lean": 0, "twist": 0, "neck": [-6, 0],
		"arms": [["LeftUpperArm", Vector3(0.45, -0.8, 0.4)], ["LeftLowerArm", Vector3(0.1, -0.4, 0.9)], ["RightUpperArm", Vector3(-0.35, 0.85, 0.4)], ["RightLowerArm", Vector3(-0.1, 0.99, 0.1)]],
		"open": {"Right": Vector3(0, 1, 0)}, "fist": {"Left": 0.8}},
	# Iburi: gevşek, kollar sarkık, duman gibi salınır
	"iburi": {"en": 1.4, "drop": 0, "legs": "", "lean": 10, "twist": 0, "neck": [6, 0],
		"arms": [["LeftUpperArm", Vector3(0.3, -0.92, 0.25)], ["LeftLowerArm", Vector3(0.2, -0.9, 0.38)], ["RightUpperArm", Vector3(-0.3, -0.92, 0.25)], ["RightLowerArm", Vector3(-0.2, -0.9, 0.38)]]},
	# Kamizuru: sol kol ileri uzanmış (yenden arılar), sağ el belde
	"kamizuru": {"en": 0.6, "drop": 0.03, "legs": "FIGHT", "lean": 0, "twist": -20, "neck": [0, 16],
		"arms": [["LeftUpperArm", Vector3(0.14, -0.25, 0.96)], ["LeftLowerArm", Vector3(0, -0.1, 0.99)], ["RightUpperArm", Vector3(-0.6, -0.75, -0.25)], ["RightLowerArm", Vector3(0.5, -0.6, 0.6)]],
		"open": {"Left": Vector3(0, -0.3, 0.95)}, "fist": {"Right": 0.8}},
	# Darui: sakin, sağ avuç göğüs hizasında ileri
	"ranton": {"en": 0.5, "drop": 0.04, "legs": "FIGHT", "lean": 0, "twist": 10, "neck": [0, -8],
		"arms": [["LeftUpperArm", Vector3(0.35, -0.92, 0.15)], ["LeftLowerArm", Vector3(0.2, -0.9, 0.38)], ["RightUpperArm", Vector3(-0.25, -0.5, 0.83)], ["RightLowerArm", Vector3(0.05, 0.25, 0.97)]],
		"open": {"Right": Vector3(0, 0.85, 0.5)}},
	# Yōton: öne yüklenmiş, yumruklar alçak ve önde
	"yoton": {"en": 1, "drop": 0.12, "legs": "LOW", "lean": 10, "twist": -10, "neck": [-4, 8],
		"arms": [["LeftUpperArm", Vector3(0.4, -0.7, 0.59)], ["LeftLowerArm", Vector3(-0.1, 0.3, 0.95)], ["RightUpperArm", Vector3(-0.45, -0.8, 0.4)], ["RightLowerArm", Vector3(0.1, -0.1, 0.99)]], "fist": {"Left": 1, "Right": 1}},
	# Gari: boksör, sol yumruk önde, sağ yumruk yanakta
	"bakuton": {"en": 1.4, "drop": 0.1, "legs": "FIGHT", "lean": 6, "twist": -30, "neck": [4, 26],
		"arms": [["LeftUpperArm", Vector3(0.25, -0.5, 0.83)], ["LeftLowerArm", Vector3(-0.1, 0.5, 0.86)], ["RightUpperArm", Vector3(-0.3, -0.8, 0.52)], ["RightLowerArm", Vector3(0.25, 0.92, 0.3)]], "fist": {"Left": 1, "Right": 1}},
	# Pakura: kollar yanlarda, avuçlar yukarı (küreler döner)
	"shakuton": {"en": 0.5, "drop": 0.02, "legs": "", "lean": 0, "twist": 0, "neck": [0, 0],
		"arms": [["LeftUpperArm", Vector3(0.6, -0.7, 0.4)], ["LeftLowerArm", Vector3(0.3, 0.2, 0.93)], ["RightUpperArm", Vector3(-0.6, -0.7, 0.4)], ["RightLowerArm", Vector3(-0.3, 0.2, 0.93)]],
		"open": {"Left": Vector3(0.3, 0.4, 0.87), "Right": Vector3(-0.3, 0.4, 0.87)}},
	# Guren: sağ ön kol kılıç gibi göğüs önünde yatay, sol kol geride
	"shoton": {"en": 0.9, "drop": 0.08, "legs": "FIGHT", "lean": 3, "twist": 20, "neck": [0, -14],
		"arms": [["LeftUpperArm", Vector3(0.5, -0.8, -0.33)], ["LeftLowerArm", Vector3(0.2, -0.6, 0.77)], ["RightUpperArm", Vector3(-0.35, -0.5, 0.79)], ["RightLowerArm", Vector3(0.7, 0.1, 0.7)]],
		"open": {"Right": Vector3(0.8, 0.1, 0.6)}, "fist": {"Left": 0.8}},
	# Ōnoki: iki avuç göğüs önünde karşılıklı (arada küp)
	"jinton": {"en": 0.3, "drop": 0.02, "legs": "", "lean": 0, "twist": 0, "neck": [4, 0],
		"arms": [["LeftUpperArm", Vector3(0.4, -0.6, 0.69)], ["LeftLowerArm", Vector3(-0.3, 0.35, 0.89)], ["RightUpperArm", Vector3(-0.4, -0.6, 0.69)], ["RightLowerArm", Vector3(0.3, 0.35, 0.89)]],
		"open": {"Left": Vector3(-0.5, 0.5, 0.7), "Right": Vector3(0.5, 0.5, 0.7)}},
	# Yamato: sağ avuç ileri, sol el sağ bileği destekler
	"mokuton": {"en": 0.7, "drop": 0.08, "legs": "FIGHT", "lean": 4, "twist": 10, "neck": [0, -8],
		"arms": [["LeftUpperArm", Vector3(0.3, -0.65, 0.7)], ["LeftLowerArm", Vector3(-0.6, 0, 0.8)], ["RightUpperArm", Vector3(-0.2, -0.4, 0.9)], ["RightLowerArm", Vector3(0, 0.1, 0.99)]],
		"open": {"Right": Vector3(0, 0.6, 0.8)}, "fist": {"Left": 0.5}},
	# Kōton: ağır boksör, çelik yumruklar önde
	"koton": {"en": 0.8, "drop": 0.1, "legs": "FIGHT", "lean": 10, "twist": -12, "neck": [0, 10],
		"arms": [["LeftUpperArm", Vector3(0.4, -0.6, 0.69)], ["LeftLowerArm", Vector3(-0.2, 0.6, 0.77)], ["RightUpperArm", Vector3(-0.45, -0.8, 0.4)], ["RightLowerArm", Vector3(0.2, 0.3, 0.93)]], "fist": {"Left": 1, "Right": 1}},
	# Taiton: alçak, sol avuç önde, sağ avuç yanda geride (rüzgârı toplar)
	"taiton": {"en": 1.1, "drop": 0.12, "legs": "LOW", "lean": 4, "twist": -20, "neck": [0, 16],
		"arms": [["LeftUpperArm", Vector3(0.55, -0.6, 0.58)], ["LeftLowerArm", Vector3(0.2, 0.1, 0.97)], ["RightUpperArm", Vector3(-0.7, -0.6, -0.39)], ["RightLowerArm", Vector3(-0.6, -0.2, 0.77)]],
		"open": {"Left": Vector3(0.2, 0.5, 0.84), "Right": Vector3(-0.5, 0, 0.87)}},
	# Hiruko: sol avuç ileri itilmiş (işaret), sağ yumruk geride
	"meiton": {"en": 0.8, "drop": 0.08, "legs": "FIGHT", "lean": 2, "twist": -30, "neck": [0, 24],
		"arms": [["LeftUpperArm", Vector3(0.15, -0.2, 0.97)], ["LeftLowerArm", Vector3(0, 0.2, 0.98)], ["RightUpperArm", Vector3(-0.5, -0.82, -0.28)], ["RightLowerArm", Vector3(-0.1, -0.5, 0.86)]],
		"open": {"Left": Vector3(0, 0.9, 0.44)}, "fist": {"Right": 0.8}},
	# Hız: depara hazır, gövde öne yatık, kollar arkada
	"jinsoku": {"en": 1.5, "drop": 0.16, "legs": "FIGHT", "lean": 26, "twist": 0, "neck": [-20, 0],
		"arms": [["LeftUpperArm", Vector3(0.3, -0.6, -0.74)], ["LeftLowerArm", Vector3(0.2, -0.3, -0.93)], ["RightUpperArm", Vector3(-0.3, -0.6, -0.74)], ["RightLowerArm", Vector3(-0.2, -0.3, -0.93)]], "fist": {"Left": 0.5, "Right": 0.5}},
	# Deiton: alçak, iki avuç öne ve yere dönük
	"deiton": {"en": 0.9, "drop": 0.15, "legs": "LOW", "lean": 14, "twist": 0, "neck": [-8, 0],
		"arms": [["LeftUpperArm", Vector3(0.35, -0.7, 0.62)], ["LeftLowerArm", Vector3(0.05, -0.6, 0.8)], ["RightUpperArm", Vector3(-0.35, -0.7, 0.62)], ["RightLowerArm", Vector3(-0.05, -0.6, 0.8)]],
		"open": {"Left": Vector3(0, -0.7, 0.7), "Right": Vector3(0, -0.7, 0.7)}},
}
var fstance_id := ""
var _fs_fist := {}


func _fstance_pose(sk: Skeleton3D, st: Dictionary, w: float) -> void:
	# canlı bekleyiş: dizler yaylanır (ayak ucunda sekme), ağırlık bir ayaktan öbürüne kayar, gövde hafif salınır, gard
	# kolları sırayla oynar. en: tarzın enerjisi (kıpırdamayan kum / böcek ustaları düşük)
	var en: float = st.get("en", 1.0)
	var br = sin(_t * 1.9) * 0.03   # nefes
	var bob = absf(sin(_t * 3.4)) * 0.022 * en          # sekme
	var sway = sin(_t * 1.7) * en                       # ağırlık aktarma (-1 .. 1)
	if grounded:
		var hb = _fb(sk, "Hips")
		var dr: float = st.get("drop", 0.0)
		if hb >= 0:
			sk.set_bone_pose_position(hb, sk.get_bone_pose_position(hb) + Vector3(sway * 0.025, -(dr + br * 0.25 + bob) * w, absf(sway) * 0.012) * Vector3(w, 1.0, w))
		var lt: Dictionary = {}
		match String(st.get("legs", "")):
			"FIGHT": lt = GUARD_LEGS.FIGHT
			"LOW": lt = GUARD_LEGS.LOW
			"SHIFT": lt = GUARD_LEGS.SHIFT
		for b in lt:
			_rot_model(sk, b, lt[b], w)
	var nk: Array = st.get("neck", [0.0, 0.0])
	_add_local(sk, "Spine", Vector3(deg_to_rad(float(st.get("lean", 0.0)) + 2.5 * en) + br * 0.3 + bob * 1.2, 0, deg_to_rad(sway * 2.0)), w)
	_add_local(sk, "Chest", Vector3(-br * 0.5, deg_to_rad(float(st.get("twist", 0.0)) + sway * 4.0), 0), w)
	_add_local(sk, "Neck", Vector3(deg_to_rad(float(nk[0])), deg_to_rad(float(nk[1]) - sway * 3.0), 0), w)
	for e in st.get("arms", []):
		# gard oynaması: sol ve sağ kol ters fazda, dirsekten aşağısı biraz daha çok
		var sd = 1.0 if String(e[0]).begins_with("Left") else -1.0
		var amp = (0.05 if String(e[0]).ends_with("LowerArm") else 0.025) * en
		_rot_model(sk, e[0], Basis(Vector3.RIGHT, br + sin(_t * 3.4 + sd * 0.9) * amp) * (e[1] as Vector3), w)
	var op: Dictionary = st.get("open", {})
	for side in op:
		_flat_hand(sk, side, op[side], w)
	_fs_fist.clear()
	var fd: Dictionary = st.get("fist", {})
	for side in fd:
		_fs_fist[side] = float(fd[side]) * w


func set_pose(name: String, w: float) -> void:
	targets[name] = w


## Ağırlığı beklemeden ayarla (koşudan ani vuruşa geçerken kollar geride kalmasın)
func snap(name: String, w: float) -> void:
	targets[name] = w
	weights[name] = w


var _fist_tg := {}   # yumruk / açık avuç parmak hedefleri: [taraf, yumruk mu] -> [[kemik no, hedef dönüş], ...]
var _fist_sk: Skeleton3D = null


func _process_modification() -> void:
	var sk = get_skeleton()
	if sk == null:
		return
	var dt = get_process_delta_time()
	for k in targets:
		weights[k] = move_toward(weights.get(k, 0.0), targets[k], dt * speed)
	var w_run: float = weights.get("ninja_run", 0.0)
	var w_seal: float = weights.get("seal", 0.0)
	var w_kick: float = weights.get("kick", 0.0)
	var w_guard: float = weights.get("guard", 0.0)
	var w_quad: float = weights.get("quad_run", 0.0)
	if w_quad > 0.0:
		_quad_run(sk, w_quad)
	if w_run > 0.0:
		# Naruto koşusu: omuzlar geriye çekilir, kollar dirsekten kırılmadan dümdüz geride, avuçlar açık;
		# kol gövdenin/kalçanın arkasında kaybolmasın diye neredeyse yatay tutulur (boyu tam görünür)
		_rot_model(sk, "LeftShoulder", Vector3(0.88, 0.08, -0.46), w_run)
		_rot_model(sk, "RightShoulder", Vector3(-0.88, 0.08, -0.46), w_run)
		_rot_model(sk, "LeftUpperArm", Vector3(0.2, -0.3, -0.93), w_run)
		_rot_model(sk, "RightUpperArm", Vector3(-0.2, -0.3, -0.93), w_run)
		_rot_model(sk, "LeftLowerArm", Vector3(0.2, -0.2, -0.96), w_run)
		_rot_model(sk, "RightLowerArm", Vector3(-0.2, -0.2, -0.96), w_run)
		_flat_hand(sk, "Left", Vector3(0.2, -0.16, -0.97), w_run)
		_flat_hand(sk, "Right", Vector3(-0.2, -0.16, -0.97), w_run)
		_add_local(sk, "Spine", Vector3(deg_to_rad(16), 0, 0), w_run)
		_add_local(sk, "Neck", Vector3(deg_to_rad(-14), 0, 0), w_run)
	var w_low: float = weights.get("lay_low", 0.0)
	if w_low > 0.0:
		_lay_low_pose(sk, w_low)
	var w_bow: float = weights.get("bow", 0.0)
	if w_bow > 0.0:
		# selam: belden öne eğilir, baş da iner
		_add_local(sk, "Spine", Vector3(deg_to_rad(24), 0, 0), w_bow)
		_add_local(sk, "Chest", Vector3(deg_to_rad(14), 0, 0), w_bow)
		_add_local(sk, "Neck", Vector3(deg_to_rad(8), 0, 0), w_bow)
	_t += dt
	var w_charge: float = weights.get("charge", 0.0)
	if w_charge > 0.0:
		_charge_pose(sk, w_charge)
	var w_leap: float = weights.get("leap", 0.0)
	if w_leap > 0.0:
		_glide_pose(sk, w_leap)
	if tuck > 0.0:
		_tuck_pose(sk, tuck)
	var w_plant: float = weights.get("plant", 0.0)
	if w_plant > 0.0:
		_plant_pose(sk, w_plant)
	# silah duruşları (mühür/blok/tekme sonra gelir ve bunları ezer)
	for st in STANCE:
		var ws: float = weights.get(st, 0.0)
		if ws > 0.0:
			# nefes: silahın ağırlığıyla kollar hafifçe iner-kalkar, göğüs şişer (bekleme canlı dursun)
			var br = sin(_t * 2.1) * (0.035 + 0.035 * key_mass)
			for e in STANCE[st]:
				var d: Vector3 = e[1]
				if String(e[0]).ends_with("Arm"):
					d = Basis(Vector3.RIGHT, br) * d
				_rot_model(sk, e[0], d, ws)
			_add_local(sk, "Chest", Vector3(-br * 0.6, 0, 0), ws)
			if STANCE_AIM.has(st) and stance_ax.has("Right"):
				var sa: Array = STANCE_AIM[st]
				_aim_weapon(sk, "Right", sa[0], sa[1], ws, stance_ax)
	# dövüş tarzı duruşu (silahsız, savaş hâlinde beklerken): mühür / blok / tekme bunu ezer
	var w_fs: float = weights.get("fstance", 0.0)
	var bm_st: Array = []
	if w_fs > 0.0 and fstance_id.begins_with("wb:"):
		var wq := fstance_id.substr(3).split("|")
		var wp := wq[0].split("_")
		bm_st = load("res://scripts/combat/weapon_bm.gd").stance(wp[0], wp[1], wq[1] if wq.size() > 1 else "")   # silahlı savaş duruşu (WeaponBM; | sonrası silaha özel)
	elif w_fs > 0.0 and not StormMovesC.use_old:
		bm_st = TemelBMC.stance_keys(fstance_id)
	if w_fs > 0.0 and not bm_st.is_empty():
		# tarzın gövde mekaniği savaş duruşu (canlı sekme; kombonun başladığı / döndüğü duruş)
		if _bm == null:
			_bm = BodyMechC.new()
		_bm.idle(self, sk, w_fs, dt * time_comp, bm_st)
		if bm_st[0].has("bl") and _bm.idle_k.size() == 3 and key_t < 0.0:
			_bm_blade(sk, _bm.idle_k[0], _bm.idle_k[1], _bm.idle_k[2], dt * time_comp)   # silah duruşta da ağız yönüyle, bilek uyar
		_fs_fist.clear()
		var fst: Dictionary = FSTANCE.get(fstance_id, {})
		var tsh: Dictionary = load("res://scripts/combat/tai_styles.gd").hands(fstance_id)
		if not tsh.is_empty():
			fst = {"open": {}, "fist": tsh.get("fist", {})}
			for so in tsh.get("open", {}):
				var ov3: Array = tsh["open"][so]
				fst["open"][so] = Vector3(float(ov3[0]), float(ov3[1]), float(ov3[2]))
		for side in fst.get("open", {}):
			_flat_hand(sk, side, fst["open"][side], w_fs)   # tarzın el şekli (Gōken: öndeki açık el)
		for side in fst.get("fist", {}):
			_fs_fist[side] = float(fst["fist"][side]) * w_fs
	elif w_fs > 0.0 and FSTANCE.has(fstance_id):
		_fstance_pose(sk, FSTANCE[fstance_id], w_fs)
	elif not _fs_fist.is_empty():
		_fs_fist.clear()
	var w_pup: float = weights.get("puppeteer", 0.0)
	if w_pup > 0.0:
		_puppeteer_pose(sk, w_pup, dt)
	else:
		pup_pull = 0.0
	if w_seal > 0.0:
		# eller göğüs önünde birleşir
		_rot_model(sk, "LeftUpperArm", Vector3(0.45, -0.75, 0.48), w_seal)
		_rot_model(sk, "RightUpperArm", Vector3(-0.45, -0.75, 0.48), w_seal)
		_rot_model(sk, "LeftLowerArm", Vector3(-0.85, 0.35, 0.4), w_seal)
		_rot_model(sk, "RightLowerArm", Vector3(0.85, 0.35, 0.4), w_seal)
		_rot_model(sk, "LeftHand", Vector3(-0.3, 0.9, 0.3), w_seal)
		_rot_model(sk, "RightHand", Vector3(0.3, 0.9, 0.3), w_seal)
	if w_guard > 0.0:
		_guard_pose(sk, w_guard, dt)
	else:
		guard_jolt = 0.0
	if w_kick > 0.0:
		_rot_model(sk, "RightUpperLeg", Vector3(0.05, 0.25, 0.97), w_kick)
		_rot_model(sk, "RightLowerLeg", Vector3(0.05, 0.3, 0.95).lerp(Vector3(0.05, -0.9, 0.35), 1.0 - kick_ext).normalized(), w_kick)
		_add_local(sk, "Spine", Vector3(deg_to_rad(-14) * (0.35 + 0.65 * kick_ext), 0, 0), w_kick)
	else:
		kick_ext = 1.0
	var w_cast: float = weights.get("cast", 0.0)
	if w_cast > 0.0 and not cast_pose.is_empty():
		_apply_cast(sk, w_cast)
	if hit_t < 0.95:
		hit_t += dt
		_hit_pose(sk)
	# yaş oranları (kemik ölçeği çocuk kemiklere de geçer: saç/bant kafayla büyür)
	var shaped = b_arm != 1.0 or b_leg != 1.0 or b_chest != 1.0 or b_rib != 1.0 or b_belly != Vector2.ONE or b_neck != 1.0 or b_face != 1.0
	if head_scale != 1.0 or shaped:
		var hb = _fb(sk, "Head")
		if hb >= 0:
			var hx = head_scale * b_face / (chest_scale * b_neck)
			sk.set_bone_pose_scale(hb, Vector3(hx, head_scale, hx))   # göğüs yalnız enine daralır (UpperChest y=1): boy ekseninde bölme yok (çocukta kafa %31 uzuyordu)
	if shaped:
		# bel -> göğüs kafesi -> boyun: her kemik üstündekinin ölçeğini geri alır, kendi payını koyar
		var sp_i = _fb(sk, "Spine")
		if sp_i >= 0:
			sk.set_bone_pose_scale(sp_i, Vector3(b_belly.x, 1.0, b_belly.y))
		var ch_i = _fb(sk, "Chest")
		if ch_i >= 0:
			sk.set_bone_pose_scale(ch_i, Vector3(b_rib / b_belly.x, 1.0, b_rib / b_belly.y))
		var nk_i = _fb(sk, "Neck")
		if nk_i >= 0:
			var nx = b_neck / (b_rib * b_chest)
			sk.set_bone_pose_scale(nk_i, Vector3(nx, 1.0, nx))
		for hn in ["LeftHand", "RightHand"]:
			var hd_i = _fb(sk, hn)
			if hd_i >= 0 and b_arm != 1.0:
				sk.set_bone_pose_scale(hd_i, Vector3(1.0 / b_arm, 1.0, 1.0 / b_arm))   # el kolla şişmez
	if stoop != 0.0:
		# kambur: bel az, sırtın üstü çok yuvarlanır; baş öne uzar ama yüz karşıya bakar
		_add_local(sk, "Spine", Vector3(stoop * 0.15, 0, 0), 1.0)
		_add_local(sk, "Chest", Vector3(stoop * 0.4, 0, 0), 1.0)
		_add_local(sk, "UpperChest", Vector3(stoop * 0.45, 0, 0), 1.0)
		_add_local(sk, "Neck", Vector3(-stoop * 0.45, 0, 0), 1.0)
		_add_local(sk, "Head", Vector3(-stoop * 0.45, 0, 0), 1.0)
	if key_t >= 0.0 and not key_anim.is_empty():
		_apply_keys(sk, dt)
	if foot_pitch != 0.0:
		for b in ["LeftFoot", "RightFoot"]:
			var fi = _fb(sk, b)
			if fi >= 0:
				sk.set_bone_pose_rotation(fi, sk.get_bone_pose_rotation(fi) * Quaternion(Vector3.RIGHT, deg_to_rad(foot_pitch)))
	if toe_pitch != 0.0:
		for b in ["LeftToes", "RightToes"]:
			var ti = _fb(sk, b)
			if ti >= 0:
				sk.set_bone_pose_rotation(ti, sk.get_bone_rest(ti).basis.get_rotation_quaternion() * Quaternion(Vector3.RIGHT, deg_to_rad(toe_pitch)))
	if limb_scale != 1.0 or leg_len != 1.0 or shaped:
		for b in ["LeftUpperArm", "RightUpperArm", "LeftUpperLeg", "RightUpperLeg"]:
			var li = _fb(sk, b)
			if li >= 0:
				sk.set_bone_pose_scale(li, _limb_base(b))
		# kas / kilo kalınlığı çoğunlukla üst kolda (pazı); önkol üst kolun kalınlığının yarısını taşır (eskiden tamamını alıyordu,
		# el ters ölçekle inceldiği için bilekte basamak oluşuyordu; büyük eşitsiz ölçek bükülen dirsekte kolu yumru gibi çarpıtıyordu)
		for lb in ["LeftLowerArm", "RightLowerArm"]:
			var lo = _fb(sk, lb)
			if lo >= 0 and not grow.has(lb) and not hide.has(lb):
				var kf := 1.0 / sqrt(maxf(0.5, b_arm))
				sk.set_bone_pose_scale(lo, Vector3(kf, 1.0, kf))
	for bb in bulk.keys():
		var bi2 = _fb(sk, String(bb))
		var sv = float(bulk[bb])
		if bi2 >= 0 and absf(sv - 1.0) > 0.001:
			sk.set_bone_pose_scale(bi2, _limb_base(String(bb)) * Vector3(sv, 1.0, sv))
			var hand_b = String(bb).replace("UpperArm", "Hand").replace("UpperLeg", "Foot")
			var hi2 = _fb(sk, hand_b)
			if hi2 >= 0 and hand_b != String(bb):
				sk.set_bone_pose_scale(hi2, Vector3(1.0 / sv, 1.0, 1.0 / sv))   # el kaslı kolla şişmez
	# el bilekten daha doğal geçsin (2026-11-29, kullanıcı: "el koldan bilekte çok kalın"): el %10 küçük; vücut tipi / kas şişmesi
	# eli şişirmez (eskiden yalnız şekilli bedende). Silah tutuşu bunu CharacterModel._attach'ta ters ölçekle geri alır (silah boyu aynı).
	for hn in ["LeftHand", "RightHand"]:
		var hix = _fb(sk, hn)
		if hix < 0 or hide.has(hn) or grow.has(hn):
			continue
		var hs := Vector3.ONE * HAND_K
		if b_arm != 1.0:   # önkol b^0.5 kalın; el b^0.25 (bilekte basamak yok, el yine de kolla şişmez)
			var hk := pow(maxf(0.5, b_arm), -0.25)
			hs *= Vector3(hk, 1.0, hk)
		var ubn: String = String(hn).replace("Hand", "UpperArm")
		if bulk.has(ubn) and absf(float(bulk[ubn]) - 1.0) > 0.001:
			hs *= Vector3(1.0 / float(bulk[ubn]), 1.0, 1.0 / float(bulk[ubn]))
		sk.set_bone_pose_scale(hix, hs)
	for hb in hide.keys():
		var hi3 = _fb(sk, String(hb))
		if hi3 >= 0:
			sk.set_bone_pose_scale(hi3, Vector3.ONE * 0.001)
	if chest_scale != 1.0 or b_chest != 1.0:
		var cb = _fb(sk, "UpperChest")
		if cb >= 0:
			sk.set_bone_pose_scale(cb, Vector3(chest_scale * b_chest, 1.0, chest_scale * b_chest))
	var fall: Dictionary = fist
	if not _fs_fist.is_empty():
		fall = fist.duplicate()
		for fk in _fs_fist:
			fall[fk] = maxf(float(fall.get(fk, 0.0)), float(_fs_fist[fk]))
	for fs in fall.keys():
		var fv = clampf(float(fall[fs]), -1.0, 1.0)
		var sgn = 1.0 if String(fs) == "Left" else -1.0
		if absf(fv) > 0.001:
			# hedefler önbellekten (yumruk: dinlenme x kıvrım; açık avuç: dinlenme): her karede 15 kemik adı / dönüş kurulmuyordu, sonuç aynı
			if sk != _fist_sk:
				_fist_tg.clear()
				_fist_sk = sk
			var key := [fs, fv > 0.0]
			var lst = _fist_tg.get(key)
			if lst == null:
				lst = []
				if fv > 0.0:   # yumruk: parmaklar MUTLAK yumruk açısına (dinlenme pozu x kıvrım) — eklemeli kıvrım kıvrık animasyonda taşıp parmağı düzlüyordu
					var segang := {"Proximal": 1.35, "Intermediate": 1.45, "Distal": 0.95}
					for i in 4:
						for seg in FINGER_SEG:
							var fi = _fb(sk, String(fs) + FINGERS[i] + seg)
							if fi >= 0:
								lst.append([fi, sk.get_bone_rest(fi).basis.get_rotation_quaternion() * Quaternion(Vector3.RIGHT, float(segang[seg]))])   # iki elde de aynı yön (sol elde işaret ters dönünce parmaklar geriye açılıp pençe oluyordu)
					for seg in THUMB_SEG:
						var ti = _fb(sk, String(fs) + "Thumb" + seg)
						if ti >= 0:
							lst.append([ti, sk.get_bone_rest(ti).basis.get_rotation_quaternion() * Quaternion.from_euler(Vector3(0.55, 0, 0.4 * sgn))])
				else:   # açık avuç: animasyonun kıvırdığı parmaklar dinlenme pozuna (düz) açılır
					for i in 4:
						for seg in FINGER_SEG:
							var fi = _fb(sk, String(fs) + FINGERS[i] + seg)
							if fi >= 0:
								lst.append([fi, sk.get_bone_rest(fi).basis.get_rotation_quaternion()])
				_fist_tg[key] = lst
			var aw := absf(fv)
			for e in lst:
				var bi: int = e[0]
				sk.set_bone_pose_rotation(bi, sk.get_bone_pose_rotation(bi).slerp(e[1], aw))
	for gb in grow.keys():
		var gi = _fb(sk, String(gb))
		var gv = float(grow[gb])
		if gi >= 0 and absf(gv - 1.0) > 0.001:
			# mutlak ölçek (kare başında sıfırlanmıyor; çarpınca katlanarak büyürdü): bu karenin diğer ölçekleri x büyüme
			var bn = String(gb)
			var s0 = _limb_base(bn)
			if bulk.has(bn):
				s0 *= Vector3(float(bulk[bn]), 1.0, float(bulk[bn]))
			var up_b = bn.replace("Hand", "UpperArm").replace("Foot", "UpperLeg")
			if up_b != bn and bulk.has(up_b):
				s0 *= Vector3(1.0 / float(bulk[up_b]), 1.0, 1.0 / float(bulk[up_b]))
			sk.set_bone_pose_scale(gi, s0 * gv)
	_gait(sk, dt)
	_bank(sk, dt)
	_root_motion(sk, dt)
	_foot_ik(sk)
	# son poz yoklaması: katman uygulandıktan SONRAKİ kemik konumları (dışarıdan okunan kemik katmansız pozu verir;
	# ele eşya yerleştirenler buradan okur: EatAnim çubukları)
	for pb in probe_bones:
		var pi = _fb(sk, String(pb))
		if pi >= 0:
			probe[pb] = sk.global_transform * sk.get_bone_global_pose(pi).origin
	if probe_all:
		for bi in sk.get_bone_count():
			probe_pose[bi] = sk.get_bone_global_pose(bi)


## Üst kol / üst bacak taban ölçeği: yaş oranı x vücut tipi (kol boyu, genişleyen göğüsle uzamasın diye geri alınır)
func _limb_base(bn: String) -> Vector3:
	if bn.ends_with("UpperLeg"):
		return Vector3(limb_scale * b_leg, leg_len, limb_scale * b_leg)
	if bn.ends_with("UpperArm"):
		return Vector3(limb_scale * b_arm, 1.0 / (b_rib * b_chest), limb_scale * b_arm)
	return Vector3.ONE


## Darbe pozu: hızlı savrulma (0.06 sn), ardından sönen yaylanma. Önden vuruşta gövde geriye, kafa daha çok;
## yandan vuruşta yana bükülür; kollar savrulur. hit_head: kafa ağırlıklı (yüze vuruş)
func _hit_pose(sk: Skeleton3D) -> void:
	var t = hit_t
	# çarpma anı sert (0.05 sn), poz kısa bir an tutulur (okunsun), sonra hafif geri yaylanmayla toparlanır
	var e: float
	if t < 0.05:
		e = sin(t / 0.05 * PI * 0.5)
	elif t < 0.15:
		e = 1.0
	else:
		e = exp(-(t - 0.15) * 5.5) * cos((t - 0.15) * 7.0)
	e *= 0.7 + hit_amp * 0.55
	if absf(e) < 0.002:
		return
	var pitch = hit_dir.z * e     # +: öne itildi (arkadan vuruş) -> öne eğil
	var roll = -hit_dir.x * e
	var tw = hit_side * e
	var soft = maxf(0.0, e)
	if hit_kind == 0:
		# yüze: baş ve boyun vuruş yönünde savrulur, göğüs peşinden gider, çene yana döner; kollar açılarak geride kalır
		_add_local(sk, "Spine", Vector3(pitch * 0.2, 0.0, roll * 0.2), 1.0)
		_add_local(sk, "Chest", Vector3(pitch * 0.26, tw * 0.14, roll * 0.22), 1.0)
		_add_local(sk, "Neck", Vector3(pitch * 0.3, tw * 0.12, roll * 0.25), 1.0)
		_add_local(sk, "Head", Vector3(pitch * 0.5, tw * 0.38, roll * 0.3), 1.0)
		_add_local(sk, "LeftUpperArm", Vector3(-pitch * 0.55, 0.0, e * 0.4), 1.0)
		_add_local(sk, "RightUpperArm", Vector3(-pitch * 0.55, 0.0, -e * 0.4), 1.0)
		_add_local(sk, "LeftLowerArm", Vector3(0.0, 0.0, e * 0.3), 1.0)
		_add_local(sk, "RightLowerArm", Vector3(0.0, 0.0, -e * 0.3), 1.0)
	elif hit_kind == 1:
		# karna: gövde yumruğun üstüne katlanır (vuruşun geldiği yöne doğru eğilir), çene göğse iner, kollar karna toplanır
		_add_local(sk, "Spine", Vector3(-pitch * 0.42, 0.0, roll * 0.15), 1.0)
		_add_local(sk, "Chest", Vector3(-pitch * 0.34, tw * 0.08, roll * 0.12), 1.0)
		_add_local(sk, "Neck", Vector3(-pitch * 0.16, 0.0, 0.0), 1.0)
		_add_local(sk, "Head", Vector3(-pitch * 0.22, tw * 0.1, 0.0), 1.0)
		_add_local(sk, "LeftUpperArm", Vector3(pitch * 0.45, 0.0, -e * 0.18), 1.0)
		_add_local(sk, "RightUpperArm", Vector3(pitch * 0.45, 0.0, e * 0.18), 1.0)
		_add_local(sk, "LeftLowerArm", Vector3(0.0, 0.0, -e * 0.55), 1.0)
		_add_local(sk, "RightLowerArm", Vector3(0.0, 0.0, e * 0.55), 1.0)
	else:
		# kroşe: omuz hattı vuruşla döner, baş daha çok döner ve yana yatar, bir omuz düşer; kollar dönüşle savrulur
		_add_local(sk, "Spine", Vector3(pitch * 0.14, tw * 0.3, roll * 0.2 + tw * 0.1), 1.0)
		_add_local(sk, "Chest", Vector3(pitch * 0.16, tw * 0.34, roll * 0.2 + tw * 0.12), 1.0)
		_add_local(sk, "Neck", Vector3(pitch * 0.12, tw * 0.2, tw * 0.12), 1.0)
		_add_local(sk, "Head", Vector3(pitch * 0.2, tw * 0.42, tw * 0.22), 1.0)
		_add_local(sk, "LeftUpperArm", Vector3(-pitch * 0.3, 0.0, e * 0.3 + tw * 0.25), 1.0)
		_add_local(sk, "RightUpperArm", Vector3(-pitch * 0.3, 0.0, -e * 0.3 + tw * 0.25), 1.0)
		_add_local(sk, "LeftLowerArm", Vector3(0.0, 0.0, e * 0.25), 1.0)
		_add_local(sk, "RightLowerArm", Vector3(0.0, 0.0, -e * 0.25), 1.0)
	# her darbede dizler bir an boşalır, kalça hafif düşer (dimdik durmasın); ağır darbede aşağıdaki çöküş bunun üstüne biner
	if grounded and soft > 0.0 and hit_up <= 0.0:
		var hb0 = _fb(sk, "Hips")
		if hb0 >= 0:
			sk.set_bone_pose_position(hb0, sk.get_bone_pose_position(hb0) + Vector3(0, -0.05 * soft, 0))
		for sd in [["Left", 1.0], ["Right", -1.0]]:
			_rot_model(sk, sd[0] + "UpperLeg", Vector3(0.12 * sd[1], -0.75, 0.65), soft * 0.22)
			_rot_model(sk, sd[0] + "LowerLeg", Vector3(0.0, -0.9, -0.42), soft * 0.22)
	if hit_up > 0.0:   # havaya fırlatıldı: gövde geriye kavis, baş geri, kollar yukarı savrulur
		var u = e * hit_up
		_add_local(sk, "Spine", Vector3(-u * 0.35, 0, 0), 1.0)
		_add_local(sk, "Chest", Vector3(-u * 0.3, 0, 0), 1.0)
		_add_local(sk, "Head", Vector3(-u * 0.4, 0, 0), 1.0)
		_add_local(sk, "LeftUpperArm", Vector3(0, 0, u * 0.6), 1.0)
		_add_local(sk, "RightUpperArm", Vector3(0, 0, -u * 0.6), 1.0)
	if hit_heavy > 0.0:   # ağır darbe: dizler çöker, kalça düşer, gövde katlanır
		var hv = maxf(0.0, e) * hit_heavy
		var hb = _fb(sk, "Hips")
		if hb >= 0:
			sk.set_bone_pose_position(hb, sk.get_bone_pose_position(hb) + Vector3(0, -0.12 * hv, 0))
		for side in [["Left", 1.0], ["Right", -1.0]]:
			_rot_model(sk, side[0] + "UpperLeg", Vector3(0.12 * side[1], -0.6, 0.79), hv * 0.6)
			_rot_model(sk, side[0] + "LowerLeg", Vector3(0.0, -0.85, -0.52), hv * 0.6)
		_add_local(sk, "Spine", Vector3(hv * 0.3, 0, 0), 1.0)


## Blok duruşu: dövüş duruşunda dizler kırık, kalça alçak, gövde hafif öne kapalı, çene içeride; ön kollar yüzün önünde çapraz.
## Tutulan darbede (guard_hit) kollar yüze doğru ezilir, gövde geriye esner, dizler bir an daha çöker ve yaylanarak döner.
var guard_jolt := 0.0
var guard_kind := ""      # silahlı blok türü (CharacterModel yazar; "" = yumruk bloğu)
var guard_ax := {}
var guard_dbg := false   # test: _aim_weapon sonucu guard_dbg_out'a
var guard_dbg_out := {}        # taraf -> [silahın uzun ekseni, ince ekseni] (el kemiği uzayında)
const GUARD_LEGS = preload("res://scripts/combat/style_legs.gd")


func guard_hit(amp: float) -> void:
	guard_jolt = clampf(amp, 0.45, 1.0)


func _guard_pose(sk: Skeleton3D, w: float, dt: float) -> void:
	guard_jolt = move_toward(guard_jolt, 0.0, dt * 4.5)
	var j = guard_jolt * guard_jolt * (3.0 - 2.0 * guard_jolt)
	if guard_kind != "" and not guard_ax.is_empty():
		# silahlı blok: gövde DİK (kullanıcı 2026-12-05: "karakter eğilip bükülmüş, böyle mi olur blok"; ref lazimbabacum.png):
		# dizler hafif kırık, sırt / göğüs / boyun klibin eğilmesinden bağımsız dik, baş ileri bakar; darbe tutunca hafif geri esner
		if grounded:
			var hb2 = _fb(sk, "Hips")
			if hb2 >= 0:
				sk.set_bone_pose_position(hb2, sk.get_bone_pose_position(hb2) + Vector3(0, -(0.04 + 0.04 * j) * w, -0.04 * j * w))
			for b in GUARD_LEGS.FIGHT:
				_rot_model(sk, b, GUARD_LEGS.FIGHT[b], w * 0.55)
		_rot_model(sk, "Spine", Vector3(0, 1, 0.03 - 0.12 * j), w)
		_rot_model(sk, "Chest", Vector3(0, 1, 0.02 - 0.1 * j), w)
		_rot_model(sk, "Neck", Vector3(0, 1, 0.06), w)
		_rot_model(sk, "Head", Vector3(0, 1, 0.04), w)
		_weapon_guard(sk, w, j)
		return
	if grounded:
		var hb = _fb(sk, "Hips")
		if hb >= 0:
			sk.set_bone_pose_position(hb, sk.get_bone_pose_position(hb) + Vector3(0, -(0.1 + 0.06 * j) * w, -0.05 * j * w))
		for b in GUARD_LEGS.FIGHT:
			_rot_model(sk, b, GUARD_LEGS.FIGHT[b], w)
	_add_local(sk, "Spine", Vector3(deg_to_rad(9.0 - 16.0 * j), 0, 0), w)
	_add_local(sk, "Chest", Vector3(deg_to_rad(7.0 - 8.0 * j), deg_to_rad(-12.0), 0), w)
	_add_local(sk, "Neck", Vector3(deg_to_rad(10.0), deg_to_rad(12.0), 0), w)
	# sol kol önde (dış), sağ kol arkasında: bilekler burun hizasında çaprazlanır
	_rot_model(sk, "LeftUpperArm", Vector3(0.28, -0.42 + 0.12 * j, 0.86 - 0.2 * j), w)
	_rot_model(sk, "LeftLowerArm", Vector3(-0.52, 0.8, 0.3 - 0.35 * j), w)
	# sağ dirsek yana-öne açık, ön kol öne eğik: göğüs dönükken sağ omuz geride, eski yönlerle dirsek göğse, yumruk yüze giriyordu
	_rot_model(sk, "RightUpperArm", Vector3(-0.45, -0.25 + 0.12 * j, 0.86 - 0.2 * j), w)
	_rot_model(sk, "RightLowerArm", Vector3(0.48, 0.6, 0.64 - 0.35 * j), w)


## SİLAHLI BLOK (2026-12-05, oyuncu: "tüm silahlar aynı savunma duruşunu kullanıyor"): her silah türü kendi kanon savunmasıyla.
## guard_kind CharacterModel'den (silah türü), guard_ax = {taraf: [uzun eksen, ince eksen]} silahın el kemiği uzayındaki ekseni
## (mesh AABB'sinden: uzun = kabzadan uca, ince = yassı yüzün normali). Kollar konur, sonra el silahı istenen yöne çevirir.
##  blade : kunai dik tutulur, ağız yukarı, yüzün önünde; sol avuç sağ bileğe dayanır (Kakashi kunai karşılaması)
##  cross : iki bıçak / pençe / tonfa yüzün önünde X (çift silah)
##  sword : iki elle kılıç, kabza sağ göğüs önünde, uç sol üste çapraz; ağız düşmana (kesme karşılaması)
##  shield: geniş silah (Kubikiribōchō, Samehada, Gunbai, dev yelpaze) gövdenin önünde dik, yassı yüzü düşmana; sol avuç yüzeyine dayalı
##  pole  : asa / yay / tırpan / zincir iki elle yatay, baş hizasında (bō karşılaması)
## Darbe tutunca (j) kollar göğse ezilir. Yapay zekâ da aynı modeli kullanır (Enemy blokta aynı pozu açar).
func _weapon_guard(sk: Skeleton3D, w: float, j: float) -> void:
	var main_side := "Right" if guard_ax.has("Right") else "Left"
	if guard_ax.has("Right") and guard_ax.has("Left") and float(guard_ax["Left"][2]) > float(guard_ax["Right"][2]) * 1.5:
		main_side = "Left"   # yay: asıl silah sol eldeki (sağdaki ok)
	var m := 1.0 if main_side == "Right" else -1.0   # sol eldeki silahta kollar aynalanır
	var FWD := Vector3(0, 0, 1)
	match guard_kind:
		"blade":
			_rot_model(sk, main_side + "UpperArm", Vector3(-0.22 * m, -0.5 + 0.1 * j, 0.84 - 0.15 * j), w)
			_rot_model(sk, main_side + "LowerArm", Vector3(0.32 * m, 0.92, 0.2 - 0.25 * j), w)
			var os := "Left" if main_side == "Right" else "Right"
			_rot_model(sk, os + "UpperArm", Vector3(0.3 * m, -0.55 + 0.1 * j, 0.78 - 0.15 * j), w)
			_rot_model(sk, os + "LowerArm", Vector3(-0.78 * m, 0.42, 0.46 - 0.2 * j), w)
			_flat_hand(sk, os, Vector3(-0.55 * m, 0.75, 0.35), w)
			_aim_weapon(sk, main_side, Vector3(0.1 * m, 1.0, 0.25), Vector3(m, 0, 0), w)
		"cross":
			for sd in ["Right", "Left"]:
				var s := 1.0 if sd == "Right" else -1.0
				_rot_model(sk, sd + "UpperArm", Vector3(-0.38 * s, -0.4 + 0.1 * j, 0.83 - 0.15 * j), w)
				_rot_model(sk, sd + "LowerArm", Vector3(0.5 * s, 0.84, 0.2 - 0.25 * j), w)
				if guard_ax.has(sd):
					_aim_weapon(sk, sd, Vector3(-0.55 * s, 0.75, 0.35), Vector3(0, 0, 1), w)
		"sword":   # ref lazimbabacum.png: tek kol önde kılıcı göğüs hizasında tutar, uç yukarı-öne-içe; öbür kol gövde boyunca sarkar
			_rot_model(sk, "RightUpperArm", Vector3(-0.2, -0.55 + 0.1 * j, 0.81 - 0.1 * j), w)
			_rot_model(sk, "RightLowerArm", Vector3(0.18, 0.38, 0.91 - 0.25 * j), w)
			_rot_model(sk, "LeftUpperArm", Vector3(0.14, -0.99, 0.04), w)
			_rot_model(sk, "LeftLowerArm", Vector3(0.06, -0.98, 0.16), w)
			var lg := Vector3(0.35, 0.8, 0.48).normalized()
			_aim_weapon(sk, "Right", lg, lg.cross(FWD).normalized(), w)
		"rsword":   # ters tutuş bloğu (ref lazimbabacum.png): kol göğsün önünden çapraz, yumruk sol göğüs-omuz hizasında (yüksek),
			# ağız serçe parmak tarafından aşağı-sağa-öne iner, gövdeyi örter; öbür kol gövde boyunca sarkar
			_rot_model(sk, "RightUpperArm", Vector3(0.12, -0.42 + 0.1 * j, 0.9 - 0.1 * j), w)
			_rot_model(sk, "RightLowerArm", Vector3(0.82, 0.48, 0.32 - 0.2 * j), w)
			_rot_model(sk, "LeftUpperArm", Vector3(0.14, -0.99, 0.04), w)
			_rot_model(sk, "LeftLowerArm", Vector3(0.06, -0.98, 0.16), w)
			var rl := Vector3(-0.5, -0.72, 0.48).normalized()
			_aim_weapon(sk, "Right", rl, rl.cross(FWD).normalized(), w)
		"sword2":   # iki elle blok: eller göğüs önünde ortada, ağız dik-öne çapraz (sol el IK ile kabzada)
			_rot_model(sk, "RightUpperArm", Vector3(-0.1, -0.55 + 0.1 * j, 0.83 - 0.1 * j), w)
			_rot_model(sk, "RightLowerArm", Vector3(0.4, 0.45, 0.8 - 0.2 * j), w)
			_rot_model(sk, "LeftUpperArm", Vector3(0.25, -0.6 + 0.1 * j, 0.76 - 0.1 * j), w)
			_rot_model(sk, "LeftLowerArm", Vector3(-0.3, 0.5, 0.81 - 0.2 * j), w)
			var l2 := Vector3(0.3, 0.85, 0.42).normalized()
			_aim_weapon(sk, "Right", l2, l2.cross(FWD).normalized(), w)
		"shield":   # yelpaze / gunbai: el göğüs önünde, yüzey yüzün / göğsün önünde, yüzü düşmana (Temari yelpazesi, Madara gunbai)
			_rot_model(sk, main_side + "UpperArm", Vector3(-0.12 * m, -0.75, 0.65 - 0.1 * j), w)
			_rot_model(sk, main_side + "LowerArm", Vector3(0.55 * m, 0.2 + 0.15 * j, 0.81), w)
			var os2 := "Left" if main_side == "Right" else "Right"
			_rot_model(sk, os2 + "UpperArm", Vector3(0.3 * m, -0.45, 0.84), w)
			_rot_model(sk, os2 + "LowerArm", Vector3(-0.35 * m, 0.55, 0.76 - 0.25 * j), w)
			_flat_hand(sk, os2, Vector3(-0.15 * m, 0.95, 0.25), w)
			_aim_weapon(sk, main_side, Vector3(0.05 * m, 1.0, 0.12), FWD, w)
		"slab":   # dev ağız (Kubikiribōchō, Samehada...): kabza bel önünde, AĞIZ YUKARI kalkan gibi gövdenin önünde, yassı yüzü düşmana;
			# öbür avuç ağzın yüzüne dayalı (Zabuza karşılaması). 2026-12-05: ters tutuş (kabzayla blok) kullanıcı tarafından reddedildi
			_rot_model(sk, main_side + "UpperArm", Vector3(-0.12 * m, -0.9, 0.42 - 0.1 * j), w)
			_rot_model(sk, main_side + "LowerArm", Vector3(0.42 * m, -0.05 + 0.15 * j, 0.9), w)
			var os3 := "Left" if main_side == "Right" else "Right"
			_rot_model(sk, os3 + "UpperArm", Vector3(0.22 * m, -0.5, 0.84), w)
			_rot_model(sk, os3 + "LowerArm", Vector3(-0.28 * m, 0.45, 0.85 - 0.25 * j), w)
			_flat_hand(sk, os3, Vector3(-0.1 * m, 0.95, 0.3), w)
			_aim_weapon(sk, main_side, Vector3(0.03 * m, 1.0, 0.08), FWD, w)
		"pole":
			_rot_model(sk, main_side + "UpperArm", Vector3(-0.55 * m, -0.38 + 0.1 * j, 0.74 - 0.1 * j), w)
			_rot_model(sk, main_side + "LowerArm", Vector3(0.05 * m, 0.8, 0.6 - 0.25 * j), w)
			if main_side == "Left":
				_rot_model(sk, "RightUpperArm", Vector3(-0.55, -0.38, 0.74), w)
				_rot_model(sk, "RightLowerArm", Vector3(-0.05, 0.8, 0.6), w)
			_aim_weapon(sk, main_side, Vector3(m, 0.12, 0.05), FWD, w)


## Silahı tutan eli döndür: silahın uzun ekseni `long`, yassı yüz normali `thin` (iskelet uzayı, +Z ön) olsun
func _aim_weapon(sk: Skeleton3D, side: String, long: Vector3, thin: Vector3, w: float, axd := {}) -> void:
	var ax: Array = (axd if not axd.is_empty() else guard_ax).get(side, [])
	var hb = _fb(sk, side + "Hand")
	if ax.size() < 2 or hb < 0:
		return
	var B: Basis = sk.get_bone_global_pose(hb).basis.orthonormalized()
	var cur := _frame(B * (ax[0] as Vector3), B * (ax[1] as Vector3))
	var want := _frame(long, thin)
	var nb: Basis = (want * cur.inverse() * B).orthonormalized()
	var par = sk.get_bone_parent(hb)
	var pb: Basis = sk.get_bone_global_pose(par).basis.orthonormalized() if par >= 0 else Basis.IDENTITY
	sk.set_bone_pose_rotation(hb, sk.get_bone_pose_rotation(hb).slerp((pb.inverse() * nb).get_rotation_quaternion(), clampf(w, 0.0, 1.0)))
	if guard_dbg:
		var B2: Basis = sk.get_bone_global_pose(hb).basis.orthonormalized()
		guard_dbg_out[side] = [B2 * (ax[0] as Vector3), B2 * (ax[1] as Vector3), sk.get_bone_global_pose(hb).origin]


static func _frame(a: Vector3, b: Vector3) -> Basis:
	var z := a.normalized()
	var x := b - z * b.dot(z)
	if x.length() < 0.01:
		x = z.cross(Vector3.UP if absf(z.y) < 0.9 else Vector3.RIGHT)
	x = x.normalized()
	return Basis(x, z.cross(x), z)


## Kuklacı (kanon: Kankurō / Sasori): kollar göğüs hizasında öne uzanır, avuçlar aşağı, parmaklar açık ve ayrık; her parmak
## kendi ritminde kıvrılıp açılır (iplikleri oynatır), bilekler kuklayı yönlendirir gibi hafifçe salınır. pup_pull (kukla
## saldırı emri): eller sertçe geri-yukarı çekilir, parmaklar kapanır, sonra yavaşça yerine döner.
var pup_pull := 0.0
func _puppeteer_pose(sk: Skeleton3D, w: float, dt: float) -> void:
	pup_pull = move_toward(pup_pull, 0.0, dt * 3.2)
	var j := pup_pull * pup_pull * (3.0 - 2.0 * pup_pull)
	var br := sin(_t * 1.7) * 0.03
	_add_local(sk, "Chest", Vector3(deg_to_rad(-4.0 - 6.0 * j), 0, 0), w)
	for sd in ["Right", "Left"]:
		var sx := -1.0 if sd == "Right" else 1.0
		var ph := 0.0 if sd == "Right" else 1.3
		var sway := sin(_t * 1.3 + ph) * 0.07
		_rot_model(sk, sd + "UpperArm", Vector3(0.3 * sx, -0.08 + 0.3 * j + br, 0.95 - 0.35 * j), w)
		_rot_model(sk, sd + "LowerArm", Vector3((0.06 + sway) * sx, 0.12 + 0.6 * j, 1.0 - 0.35 * j), w)
		var hd := Vector3((0.05 + sway * 0.5) * sx, -0.38 + 0.55 * j, 0.92).normalized()   # avuç aşağı
		_rot_model(sk, sd + "Hand", hd, w)
		for fi in FINGERS.size():
			var spread := (float(fi) - 1.5) * 0.13 * sx   # yelpaze gibi açık (işaret parmağı başparmak yanında)
			var curl := deg_to_rad(14.0 + 26.0 * (0.5 + 0.5 * sin(_t * (4.6 + fi * 1.35) + fi * 1.9 + ph))) + j * deg_to_rad(40.0)
			var d0: Vector3 = Basis(Vector3.UP, spread) * hd
			var c := 0.0
			for seg in FINGER_SEG:
				c += curl * 0.5
				_rot_model(sk, sd + FINGERS[fi] + seg, Basis(Vector3.RIGHT, c) * d0, w)
		var tc := deg_to_rad(10.0 + 12.0 * (0.5 + 0.5 * sin(_t * 3.7 + ph))) + j * deg_to_rad(25.0)
		var td: Vector3 = (Basis(Vector3.UP, 0.55 * -sx) * hd + Vector3(0, -0.15, 0)).normalized()
		var tcum := 0.0
		for seg in THUMB_SEG:
			tcum += tc * 0.5
			_rot_model(sk, sd + "Thumb" + seg, Basis(Vector3.RIGHT, tcum) * td, w)


## El ve parmaklar verilen yönde dümdüz (yumruk değil, açık avuç)
func _flat_hand(sk: Skeleton3D, side: String, dir: Vector3, w: float) -> void:
	_rot_model(sk, side + "Hand", dir, w)
	for f in FINGERS:
		for seg in FINGER_SEG:
			_rot_model(sk, side + f + seg, dir, w)


## Striker süper zıplama şarjı: geniş, derin çömelme; gövde öne, baş ileri bakar, kollar kalçanın arkasına savrulmuş.
## Şarj doldukça daha da alçalır ve hafifçe titrer (yay gibi gerilmiş).
func _charge_pose(sk: Skeleton3D, w: float) -> void:
	var k = clampf(charge_k, 0.0, 1.0)
	var d = (0.55 + 0.45 * k) * w
	var tremble = sin(_t * 55.0) * 0.012 * k * k * w
	var hb = _fb(sk, "Hips")
	if hb >= 0:
		sk.set_bone_pose_position(hb, sk.get_bone_pose_position(hb) + Vector3(tremble, -0.34 * d, -0.06 * d))
	_add_local(sk, "Hips", Vector3(deg_to_rad(12), 0, 0), d)
	for side in [["Left", 1.0], ["Right", -1.0]]:
		var sx: float = side[1]
		# sol ayak bir adım önde, sağ geride (koşucu çıkışı)
		var fwd = 0.95 if sx > 0.0 else 0.6
		_rot_model(sk, side[0] + "UpperLeg", Vector3(0.32 * sx, -0.42, fwd), d)
		_rot_model(sk, side[0] + "LowerLeg", Vector3(0.05 * sx, -0.92, -0.38 if sx > 0.0 else -0.62), d)
		_rot_model(sk, side[0] + "Foot", Vector3(0.0, -0.4, 0.92), d)
	_add_local(sk, "Spine", Vector3(deg_to_rad(28), 0, 0), d)
	_add_local(sk, "Chest", Vector3(deg_to_rad(16), 0, 0), d)
	_add_local(sk, "Neck", Vector3(deg_to_rad(-26), 0, 0), d)
	_add_local(sk, "Head", Vector3(deg_to_rad(-12), 0, 0), d)
	# kollar geride ve aşağıda, hafif dışa açık; dirsek hafif kırık
	_rot_model(sk, "LeftUpperArm", Vector3(0.35, -0.5, -0.79), d)
	_rot_model(sk, "RightUpperArm", Vector3(-0.35, -0.5, -0.79), d)
	_rot_model(sk, "LeftLowerArm", Vector3(0.3, -0.4, -0.87), d)
	_rot_model(sk, "RightLowerArm", Vector3(-0.3, -0.4, -0.87), d)
	_flat_hand(sk, "Left", Vector3(0.28, -0.4, -0.87), d)
	_flat_hand(sk, "Right", Vector3(-0.28, -0.4, -0.87), d)


## Süper zıplamada süzülme: gövde öne yatık, kollar yanlara açık ve hafif geride (kanat gibi), bacaklar geride
## süzülür; rüzgârda hafif dalgalanır. glide_land ile inişe hazırlanır (dizler öne, kollar öne-yana dengede).
func _glide_pose(sk: Skeleton3D, w: float) -> void:
	var l = clampf(glide_land, 0.0, 1.0)
	var g = w * (1.0 - l)
	var wob = sin(_t * 3.1) * 0.06
	var wob2 = sin(_t * 4.3 + 1.0) * 0.05
	if g > 0.0:
		_add_local(sk, "Spine", Vector3(deg_to_rad(18), 0, 0), g)
		_add_local(sk, "Chest", Vector3(deg_to_rad(8), 0, 0), g)
		_add_local(sk, "Neck", Vector3(deg_to_rad(-22), 0, 0), g)
		_rot_model(sk, "LeftUpperArm", Vector3(0.78, -0.15 + wob, -0.6), g)
		_rot_model(sk, "RightUpperArm", Vector3(-0.78, -0.15 - wob, -0.6), g)
		_rot_model(sk, "LeftLowerArm", Vector3(0.7, -0.25 + wob2, -0.67), g)
		_rot_model(sk, "RightLowerArm", Vector3(-0.7, -0.25 - wob2, -0.67), g)
		_flat_hand(sk, "Left", Vector3(0.62, -0.32, -0.72), g)
		_flat_hand(sk, "Right", Vector3(-0.62, -0.32, -0.72), g)
		_rot_model(sk, "LeftUpperLeg", Vector3(0.12, -0.8, -0.58 + wob), g)
		_rot_model(sk, "RightUpperLeg", Vector3(-0.1, -0.97, 0.12 - wob), g)
		_rot_model(sk, "LeftLowerLeg", Vector3(0.05, -0.72, -0.69), g)
		_rot_model(sk, "RightLowerLeg", Vector3(-0.03, -0.75, -0.66), g)
		_rot_model(sk, "LeftFoot", Vector3(0.0, -0.85, -0.5), g)
		_rot_model(sk, "RightFoot", Vector3(0.0, -0.8, -0.2), g)
	var lw = w * l
	if lw > 0.0:
		# iniş hazırlığı: dizler yukarı/öne, gövde dik, kollar yanlarda öne açık
		_add_local(sk, "Spine", Vector3(deg_to_rad(10), 0, 0), lw)
		_rot_model(sk, "LeftUpperArm", Vector3(0.75, -0.35, 0.55), lw)
		_rot_model(sk, "RightUpperArm", Vector3(-0.75, -0.35, 0.55), lw)
		_rot_model(sk, "LeftLowerArm", Vector3(0.55, -0.15, 0.82), lw)
		_rot_model(sk, "RightLowerArm", Vector3(-0.55, -0.15, 0.82), lw)
		_rot_model(sk, "LeftUpperLeg", Vector3(0.2, -0.55, 0.81), lw)
		_rot_model(sk, "RightUpperLeg", Vector3(-0.15, -0.8, 0.45), lw)
		_rot_model(sk, "LeftLowerLeg", Vector3(0.05, -0.98, -0.1), lw)
		_rot_model(sk, "RightLowerLeg", Vector3(-0.03, -0.95, -0.3), lw)
		_rot_model(sk, "LeftFoot", Vector3(0.0, -0.3, 0.95), lw)
		_rot_model(sk, "RightFoot", Vector3(0.0, -0.3, 0.95), lw)


## Takla: top gibi toplanma; dizler göğse çekilir, baldırlar katlanır, kollar dizleri sarar, baş öne eğik
func _tuck_pose(sk: Skeleton3D, w: float) -> void:
	_add_local(sk, "Spine", Vector3(deg_to_rad(28), 0, 0), w)
	_add_local(sk, "Chest", Vector3(deg_to_rad(16), 0, 0), w)
	_add_local(sk, "Neck", Vector3(deg_to_rad(18), 0, 0), w)
	for side in [["Left", 1.0], ["Right", -1.0]]:
		var sx: float = side[1]
		_rot_model(sk, side[0] + "UpperLeg", Vector3(0.16 * sx, 0.3, 0.94), w)
		_rot_model(sk, side[0] + "LowerLeg", Vector3(0.05 * sx, -0.96, -0.28), w)
		_rot_model(sk, side[0] + "Foot", Vector3(0.0, -0.55, -0.83), w)
		_rot_model(sk, side[0] + "UpperArm", Vector3(0.3 * sx, -0.55, 0.78), w)
		_rot_model(sk, side[0] + "LowerArm", Vector3(-0.3 * sx, -0.8, 0.52), w)


## Chakra doldurma duruşu: ayaklar omuz genişliğinden açık, dizler hafif kırık, kalça biraz alçak (eller mühürde)
func _plant_pose(sk: Skeleton3D, w: float) -> void:
	var hb = _fb(sk, "Hips")
	if hb >= 0:
		sk.set_bone_pose_position(hb, sk.get_bone_pose_position(hb) + Vector3(0, -0.09 * w, 0))
	for side in [["Left", 1.0], ["Right", -1.0]]:
		var sx: float = side[1]
		_rot_model(sk, side[0] + "UpperLeg", Vector3(0.3 * sx, -0.93, 0.2), w)
		_rot_model(sk, side[0] + "LowerLeg", Vector3(0.14 * sx, -0.97, -0.2), w)
		_rot_model(sk, side[0] + "Foot", Vector3(0.15 * sx, -0.3, 0.94), w)
	_add_local(sk, "Spine", Vector3(deg_to_rad(6), 0, 0), w)
	_add_local(sk, "Neck", Vector3(deg_to_rad(-6), 0, 0), w)


## Jutsu pozu: gövde, kollar (sırayla), parmaklar
const TemelBMC = preload("res://scripts/combat/temel_bm.gd")
func play_keys(step: Dictionary, spd := 1.0) -> void:
	_key_chain = key_t >= 0.0   # önceki vuruş sürerken geldiyse boş duruşa dönmeden akarak devam
	var ks: Array = step.get("keys", [])
	if _key_chain and ks.size() > 0 and ks[0].get("m", false) and not key_anim.is_empty() and key_anim.get("keys", []).size() > 0 and key_anim["keys"][0].get("m", false):
		# ölçülmüş adımdan ölçülmüşe zincir: önceki adımın şu anki pozundan yeni adıma anahtar uzayında yumuşak geçiş
		step = TemelBMC.chained(TemelBMC.key_at(key_anim, key_t), step)
	_key_out = 0.0
	key_anim = step
	key_t = 0.0
	_rt_prev = Vector3.INF   # yeni adımın kök izi sıfırdan başlar: önceki adımın son kök konumu farkı bir karede ışınlama yapıyordu
	key_spd = spd


## Kombo bitince çağrılır: son poz 0.18 sn'de yumuşakça alttaki animasyona bırakılır
func stop_keys() -> void:
	if key_t >= 0.0 and _key_out <= 0.0:
		_key_out = 0.18


func _end_keys() -> void:
	key_t = -1.0
	_key_out = 0.0
	key_blade = Vector3.ZERO
	_key_bv = Vector3.ZERO
	_key_prev = Vector3.ZERO
	_lsm.clear()


var _key_out := 0.0


var _key_chain := false
const BodyMechC = preload("res://scripts/actors/body_mech.gd")
const StormMovesC = preload("res://scripts/combat/storm_moves.gd")
var _bm = null
var key_weapon_cb: Callable   # CharacterModel._key_blade_sk: silah yönü iskelet güncellemesi içinde
var _key_hold := 0.0
var _lsm := {}   # boştaki kolun yumuşatılmış yönleri
var _key_bv := Vector3.ZERO      # kılıç ucunun yumuşatılmış açısal hızı (gövde tepkisi için)
var _key_prev := Vector3.ZERO


## Küre üzerinde yön geçişi (sabit açısal hız)
static func _sl(a: Vector3, b: Vector3, u: float) -> Vector3:
	var an = a.normalized()
	var bn = b.normalized()
	if an.dot(bn) < -0.995:
		bn = (bn + Vector3(0.0, 0.08, 0.0)).normalized()   # tam ters yönde belirsiz yay: üstten geç
	return an.slerp(bn, u)


static func _cr(a, b, c, d, u: float):
	# Catmull-Rom: anahtarların içinden kesintisiz hızla geçer (her anahtarda durup kalkmaz)
	return 0.5 * ((b * 2.0) + (c - a) * u + (a * 2.0 - b * 5.0 + c * 4.0 - d) * u * u + (b * 3.0 - a - c * 3.0 + d) * u * u * u)


## Anahtar karelerden akıcı animasyon + gövdenin kılıca tepkisi (burulma, öne yüklenme)
func _apply_keys(sk: Skeleton3D, dt: float) -> void:
	var ln: float = key_anim["len"]
	# son pozda bekler (sıradaki vuruş gelene ya da kombo bitene kadar); boş duruşa dönüp zıplamaz
	key_t = minf(key_t + dt * key_spd * time_comp, ln)
	_key_hold = _key_hold + dt if key_t >= ln else 0.0
	if _key_hold > 0.7 and _key_out <= 0.0:
		_key_out = 0.18   # güvenlik: kombo sistemi bırakmadıysa (vurulma vb.) kendiliğinden bırak
	var w_out = 1.0
	if _key_out > 0.0:
		_key_out -= dt
		if _key_out <= 0.0:
			_end_keys()
			return
		w_out = _key_out / 0.18
	var keys: Array = key_anim["keys"]
	var n = keys.size()
	var i = 0
	while i < n - 1 and keys[i + 1]["t"] <= key_t:
		i += 1
	var k0: Dictionary = keys[maxi(i - 1, 0)]
	var k1: Dictionary = keys[i]
	var k2: Dictionary = keys[mini(i + 1, n - 1)]
	var k3: Dictionary = keys[mini(i + 2, n - 1)]
	var u = 0.0 if k2["t"] <= k1["t"] else clampf((key_t - k1["t"]) / (k2["t"] - k1["t"]), 0.0, 1.0)
	if key_anim.get("bm", false):
		# gövde mekaniği anahtarları (BodyMech): kalça/göğüs zinciri + IK uzuvlar
		if _bm == null:
			_bm = BodyMechC.new()
		_bm.apply(self, sk, k0, k1, k2, k3, u, (1.0 if _key_chain else clampf(key_t / 0.08, 0.0, 1.0)) * w_out, dt * key_spd * time_comp, _key_chain)   # animasyon zamanı (ağır çekimde yaylar da yavaşlar)
		key_blade = Vector3.ZERO
		if k1.has("bl") and k2.has("bl"):
			_bm_blade(sk, k1, k2, u, dt * key_spd * time_comp)   # silahlı gövde mekaniği: ağız yönü (bilek silaha uyar)
		return
	var cp = {}
	for nm in ["crouch", "hips_yaw", "spine", "neck"]:
		cp[nm] = _cr(float(k0.get(nm, 0.0)), float(k1.get(nm, 0.0)), float(k2.get(nm, 0.0)), float(k3.get(nm, 0.0)), u)
	cp["crouch"] = clampf(cp["crouch"], 0.0, 1.0)
	var raw_yaw: float = cp["hips_yaw"]
	cp["hips_yaw"] = wrapf(raw_yaw, -180.0, 180.0)   # tam tur dönüş: sayısal yol dönüşü verir, uygulanan açı sarılır
	# dönüş (|yaw| > 60): kollar, bacaklar ve kılıç gövdeyle birlikte döner (yönler gövdeye göre tarif edildi)
	var spin = Basis(Vector3.UP, deg_to_rad(raw_yaw)) if absf(raw_yaw) > 60.0 else Basis.IDENTITY
	var blade: Vector3 = spin * _sl(k1["blade"], k2["blade"], u)
	# gövde tepkisi: kılıç ucunun hızına göre öne yüklenme / geriye esneme ve savuruş yönüne burulma
	if dt > 0.0 and _key_prev != Vector3.ZERO:
		_key_bv = _key_bv.lerp((blade - _key_prev) / dt, clampf(dt * 12.0, 0.0, 1.0))
	_key_prev = blade
	var lean_add = clampf(-_key_bv.y * 4.0, -10.0, 16.0)
	var twist = clampf(blade.x * 22.0 + _key_bv.x * 5.0, -35.0, 35.0)
	cp["twist"] = twist
	cp["spine"] = cp["spine"] + lean_add
	cp["neck"] = cp["neck"] - lean_add * 0.6
	cp["roll"] = clampf(-blade.x * 10.0 - _key_bv.x * 2.0, -14.0, 14.0)   # yana savuruşta gövde o yana yatar
	var lean_b = Basis.IDENTITY
	var arms = []
	var b0: Dictionary = k0["b"]
	var b1: Dictionary = k1["b"]
	var b2: Dictionary = k2["b"]
	var b3: Dictionary = k3["b"]
	for bone in b1:
		var d: Vector3 = spin * _sl(b1[bone], b2.get(bone, b1[bone]), u)
		if bone == "LeftUpperArm" or bone == "LeftLowerArm":
			# boştaki kol: yeni pozuna gecikmeli, yumuşak gider (her anahtarda sıçrayıp random görünmesin)
			if _lsm.has(bone) and _key_chain or (_lsm.has(bone) and key_t > 0.02):
				d = (_lsm[bone] as Vector3).slerp(d.normalized(), clampf(dt * 7.0, 0.0, 1.0))
			_lsm[bone] = d
		if bone == "Spine" or bone == "Chest":
			d = lean_b * d
		if bone.ends_with("UpperLeg") or bone.ends_with("LowerLeg"):
			# adım: bu iki anahtar arasında ayak yer değiştiriyorsa (üst bacak yönü çok değişiyor) ayak kaymaz —
			# diz kalkar, ayak havadan geçip basar (tüm silah animasyonları)
			var side_pre = "Left" if bone.begins_with("Left") else "Right"
			var ul = side_pre + "UpperLeg"
			var ua: Vector3 = b1.get(ul, Vector3.ZERO)
			var ue: Vector3 = b2.get(ul, Vector3.ZERO)
			if ua != Vector3.ZERO and ue != Vector3.ZERO:
				var move = ua.normalized().distance_to(ue.normalized())
				if move > 0.35:
					var lift = sin(u * PI) * clampf((move - 0.35) * 1.4, 0.0, 0.6)
					if bone.ends_with("UpperLeg"):
						d = (d.normalized() + Vector3(0, 0.55, 0.45) * lift).normalized()
					else:
						d = (d.normalized() + Vector3(0, 0.1, -0.75) * lift).normalized()
		arms.append([bone, d])
	# silah ağırlığı: kollar ve silah ucu yaylı izler — ağır silahta gecikip hedefi aşar, sonra oturur; hafifte keskin
	var om = lerpf(36.0, 13.0, key_mass)
	var ze = lerpf(0.95, 0.5, key_mass)
	if not _key_chain and key_t < 0.03:
		_spr.clear()
	for a in arms:
		if String(a[0]).ends_with("Arm") and dt > 0.0:
			a[1] = _spring(a[0], a[1], om, ze, dt)
	if dt > 0.0:
		blade = _spring("_blade", blade, om, ze, dt).normalized()
	cp["arms"] = arms
	key_blade = blade
	key_roll = _cr(float(k0.get("roll", 0.0)), float(k1.get("roll", 0.0)), float(k2.get("roll", 0.0)), float(k3.get("roll", 0.0)), u)
	var w_in = 1.0 if _key_chain else clampf(key_t / 0.08, 0.0, 1.0)
	var w = w_in * w_out
	_apply_cast(sk, w, cp)
	_key_feet(sk, w, cp, raw_yaw, dt)
	if key_weapon_cb.is_valid():
		key_weapon_cb.call(sk, blade)


## Gövde mekaniği silah adımı: ağız yönü ("bl", model uzayı) iki anahtar arasında küresel geçer, silah ağırlığıyla yaylı izler
## (ağır silah gecikip taşar), hız kenar yönü için ölçülür; silah iskelet güncellemesinin içinde yerleşir (CharacterModel._key_blade_sk)
func _bm_blade(sk: Skeleton3D, k1: Dictionary, k2: Dictionary, u: float, dt: float) -> void:
	var a: Vector3 = k1["bl"]
	var b: Vector3 = k2["bl"]
	var ms: bool = k1.get("m", false)   # ölçülmüş sık anahtar: asanın yönü kayıttan, yumuşatma ve yay gecikmesi yok
	var uu := u if ms else u * u * (3.0 - 2.0 * u)
	var blade: Vector3 = _sl(a, b, uu)
	key_lo = lerpf(float(k1["lo"]), float(k2.get("lo", k1["lo"])), uu) if k1.has("lo") else -9.0
	var om = lerpf(30.0, 11.0, key_mass)
	var ze = lerpf(0.9, 0.5, key_mass)
	if not _key_chain and key_t < 0.03:
		_spr.erase("_blade")
		_key_prev = Vector3.ZERO
	if dt > 0.0:
		if not ms:
			blade = _spring("_blade", blade, om, ze, dt).normalized()
		if _key_prev != Vector3.ZERO:
			_key_bv = _key_bv.lerp((blade - _key_prev) / dt, clampf(dt * 12.0, 0.0, 1.0))
	_key_prev = blade
	key_blade = blade
	key_roll = lerpf(float(k1.get("roll", 0.0)), float(k2.get("roll", 0.0)), uu)
	if key_weapon_cb.is_valid():
		key_weapon_cb.call(sk, blade)


var _spr := {}   # kemik -> [konum, hız] (yön yayı)
func _spring(key: String, target: Vector3, om: float, ze: float, dt: float) -> Vector3:
	if not _spr.has(key):
		_spr[key] = [target, Vector3.ZERO]
		return target
	var st: Array = _spr[key]
	var x: Vector3 = st[0]
	var v: Vector3 = st[1]
	var steps = maxi(1, int(ceil(dt / 0.008)))
	var h = dt / steps
	for i in steps:
		var acc = (target - x) * om * om - v * 2.0 * ze * om
		v += acc * h
		x += v * h
	st[0] = x
	st[1] = v
	return x if x.length() > 0.001 else target


## Ayaklar gövdeyi izler (tüm anahtar animasyonlar): gövde döndükçe ayaklar kısmen döner (topuk üstünde pivot), öne yüklenince
## arka topuk kalkar (ayak ucuna basar), geriye yaslanınca ön ayak ucu kalkar; vuruş anında (silah ucu hızlıyken) kalça çöker,
## sonra yaylanır — bacaklar kalas gibi sabit kalmasın
var _key_bob := 0.0
func _key_feet(sk: Skeleton3D, w: float, cp: Dictionary, yaw: float, dt: float) -> void:
	if w <= 0.0:
		return
	var lean: float = float(cp.get("spine", 0.0))
	var pivot = deg_to_rad(clampf(yaw, -70.0, 70.0)) * 0.35
	for side in ["Left", "Right"]:
		var fb = _fb(sk, side + "Foot")
		var ub = _fb(sk, side + "UpperLeg")
		if fb < 0 or ub < 0:
			continue
		var fdir: Vector3 = sk.get_bone_global_pose(fb).basis.y.normalized()
		# ayak ileri mi geride mi: kalçadan ayak bileğine yatay z
		var back = sk.get_bone_global_pose(fb).origin.z < sk.get_bone_global_pose(ub).origin.z - 0.05
		var d = Basis(Vector3.UP, pivot) * fdir
		if back and lean > 8.0:
			d = Basis(Vector3.RIGHT, deg_to_rad(clampf((lean - 8.0) * 1.1, 0.0, 34.0))) * d   # arka topuk kalkar
		elif not back and lean < -6.0:
			d = Basis(Vector3.RIGHT, -deg_to_rad(clampf((-lean - 6.0) * 0.9, 0.0, 22.0))) * d   # ön ayak ucu kalkar
		_rot_model(sk, side + "Foot", d, w)
	# vuruş çökmesi: silah ucu hızı yüksekken kalça kısa süre alçalır, sonra yaylanır
	var spd = _key_bv.length()
	_key_bob = lerpf(_key_bob, clampf((spd - 4.0) * 0.012, 0.0, 0.07), clampf(dt * (14.0 if spd > 4.0 else 5.0), 0.0, 1.0))
	if _key_bob > 0.001:
		var hb = _fb(sk, "Hips")
		if hb >= 0:
			sk.set_bone_pose_position(hb, sk.get_bone_pose_position(hb) + Vector3(0, -_key_bob * w, 0))


func _apply_cast(sk: Skeleton3D, w: float, cp_in := {}) -> void:
	var cp = cp_in if not cp_in.is_empty() else cast_pose
	var cr: float = cp.get("crouch", 0.0) * w
	if cr > 0.0:
		# çömelme: kalça alçalır, uyluklar öne, baldırlar geriye (ayaklar yerde kalır)
		var hb = _fb(sk, "Hips")
		if hb >= 0:
			sk.set_bone_pose_position(hb, sk.get_bone_pose_position(hb) + Vector3(0, -0.32 * cr, 0.05 * cr))
		for side in [["Left", 1.0], ["Right", -1.0]]:
			_rot_model(sk, side[0] + "UpperLeg", Vector3(0.12 * side[1], -0.45, 0.88), cr)
			_rot_model(sk, side[0] + "LowerLeg", Vector3(0.0, -0.9, -0.42), cr)
			_rot_model(sk, side[0] + "Foot", Vector3(0.0, -0.45, 0.89), cr)
	if cp.get("hips_yaw", 0.0) != 0.0:
		_add_local(sk, "Hips", Vector3(0, deg_to_rad(cp["hips_yaw"]), 0), w)
	if cp.get("spine", 0.0) != 0.0:
		var sp = deg_to_rad(cp["spine"])
		if cp.has("roll"):
			# anahtar animasyon: eğimin bir kısmı kalçadan (pelvis öne devrilir), kalanı bel/göğüs; yana yatma bel/göğüste
			var rl = deg_to_rad(cp["roll"])
			_add_local(sk, "Hips", Vector3(sp * 0.25, 0, 0), w)
			_add_local(sk, "Spine", Vector3(sp * 0.4, 0, rl * 0.5), w)
			_add_local(sk, "Chest", Vector3(sp * 0.35, 0, rl * 0.5), w)
		else:
			_add_local(sk, "Spine", Vector3(sp * 0.5, 0, 0), w)
			_add_local(sk, "Chest", Vector3(sp * 0.5, 0, 0), w)
	if cp.get("neck", 0.0) != 0.0:
		_add_local(sk, "Neck", Vector3(deg_to_rad(cp["neck"]), 0, 0), w)
	if cp.get("twist", 0.0) != 0.0:
		# omuzlar savuruş yönüne burulur (yön kemikleri bunu korur)
		_add_local(sk, "Spine", Vector3(0, deg_to_rad(cp["twist"]) * 0.4, 0), w)
		_add_local(sk, "Chest", Vector3(0, deg_to_rad(cp["twist"]) * 0.6, 0), w)
	for a in cp.get("arms", []):
		_rot_model(sk, a[0], a[1], w)
	for side in ["L", "R"]:
		var f: Array = cp.get("f" + side, [])
		if f.size() < 5:
			continue
		var pre = "Left" if side == "L" else "Right"
		var sgn = 1.0 if side == "L" else -1.0
		for i in 4:
			for seg in FINGER_SEG:
				_add_local(sk, pre + FINGERS[i] + seg, Vector3(f[i] * 0.55 * sgn, 0, 0), w)
		# başparmak: avuca doğru katla
		for seg in THUMB_SEG:
			_add_local(sk, pre + "Thumb" + seg, Vector3(f[4] * 0.4 * sgn, 0, -f[4] * 0.3), w)


## Kemiği, model uzayında verilen yöne (kemik +Y ekseni = kemik doğrultusu) döndürür.
## C++ hızlandırma (native/, CwNative): eklenti yoksa (Android) betik yolu. CW_NONATIVE=1 betik yolunu zorlar
static var _nat = ClassDB.instantiate("CwNative") if ClassDB.class_exists("CwNative") and OS.get_environment("CW_NONATIVE") == "" else null
func _rot_model(sk: Skeleton3D, bone: String, dir_model: Vector3, w: float) -> void:
	var bi = _fb(sk, bone)
	if bi < 0:
		return
	if _nat != null:
		_nat.rot_model(sk, bi, dir_model, w)
		return
	var gp = sk.get_bone_global_pose(bi)
	var cur_dir = gp.basis.y.normalized()
	var want = dir_model.normalized()
	# model ileri -Z: modelimiz 180° döndürülmüş olduğundan +Z = karakterin önü
	var q = Quaternion(cur_dir, want)
	var parent = sk.get_bone_parent(bi)
	var parent_basis = sk.get_bone_global_pose(parent).basis if parent >= 0 else Basis.IDENTITY
	var new_global = Basis(q) * gp.basis
	var local = (parent_basis.inverse() * new_global).get_rotation_quaternion()
	var cur = sk.get_bone_pose_rotation(bi)
	sk.set_bone_pose_rotation(bi, cur.slerp(local, clampf(w, 0, 1)))


## Lay Low (sinme): 2026-12-13 kullanıcı "yere bakmasın karşıya baksın, havalı dursun". Çömelme klibinin kamburu açılır,
## göğüs dikleşir, baş kalkıp ileri bakar; sağ el göğüs önünde kunai hazır, sol el geride-aşağıda açık avuç (dengede)
var lay_still := false   # Lay Low'da duruyor: ninja çömelmesine iner (Player._animate)
var _ls_t := 0.0
func _lay_low_pose(sk: Skeleton3D, w: float) -> void:
	var dt := get_process_delta_time()
	_ls_t = clampf(_ls_t + (dt if lay_still else -dt * 2.0), 0.0, 1.0)
	if _ls_t > 0.0:
		_squat_pose(sk, w)
		return
	_add_local(sk, "Spine", Vector3(deg_to_rad(-3), 0, 0), w)
	_add_local(sk, "Chest", Vector3(deg_to_rad(-6), 0, 0), w)
	_add_local(sk, "UpperChest", Vector3(deg_to_rad(-4), 0, 0), w)
	_add_local(sk, "Neck", Vector3(deg_to_rad(-13), 0, 0), w)
	_add_local(sk, "Head", Vector3(deg_to_rad(-13), 0, 0), w)
	var wa := w * 0.85
	_rot_model(sk, "RightUpperArm", Vector3(-0.22, -0.88, 0.42).normalized(), wa)
	_rot_model(sk, "RightLowerArm", Vector3(0.35, -0.4, 0.85).normalized(), wa)
	_rot_model(sk, "LeftUpperArm", Vector3(0.35, -0.82, -0.45).normalized(), wa)
	_rot_model(sk, "LeftLowerArm", Vector3(0.15, -0.75, -0.65).normalized(), wa)
	_flat_hand(sk, "Left", Vector3(0.1, -0.85, -0.5).normalized(), wa)


## Durunca ninja çömelmesi (kullanıcı ref qnq.png, 2026-12-13): ayaklar yerde, dizler iki yana açık, gövde hafif öne, ön kollar
## dizlerin üstünden içeri sarkar, eller önde; baş eğik ama bakış ileride. İniş hareketi: 0.25 sn'de çöker, hafif esner, oturur.
func _squat_pose(sk: Skeleton3D, w: float) -> void:
	var t := _ls_t
	var k := smoothstep(0.0, 0.25, t)
	var dip := sin(clampf((t - 0.15) / 0.3, 0.0, 1.0) * PI) * 0.35   # inişte dizler bir an fazla bükülür (yaylanma)
	var s := k * w
	var u := Vector3(0.48, 0.32 - dip * 0.12, 0.8).normalized()
	var l := Vector3(0.1, -0.9, -0.42).normalized()
	var hb := _fb(sk, "Hips")
	var ul := _fb(sk, "LeftUpperLeg")
	var ll := _fb(sk, "LeftLowerLeg")
	var fb := _fb(sk, "LeftFoot")
	if hb >= 0 and ul >= 0 and ll >= 0 and fb >= 0:
		var L1 := sk.get_bone_global_rest(ul).origin.distance_to(sk.get_bone_global_rest(ll).origin)
		var L2 := sk.get_bone_global_rest(ll).origin.distance_to(sk.get_bone_global_rest(fb).origin)
		var drop := (L1 + L2) * 0.97 - (-(L1 * u.y + L2 * l.y))   # ayak bileği yerde kalsın diye kalçanın inmesi gereken
		var hp := sk.get_bone_pose_position(hb)
		var rest_y := sk.get_bone_rest(hb).origin.y
		hp.y = lerpf(hp.y, rest_y - drop, s)
		hp.z = lerpf(hp.z, sk.get_bone_rest(hb).origin.z - 0.1, s)
		sk.set_bone_pose_position(hb, hp)
		sk.set_bone_pose_rotation(hb, sk.get_bone_pose_rotation(hb).slerp(sk.get_bone_rest(hb).basis.get_rotation_quaternion(), s))
	for sd in [["Left", 1.0], ["Right", -1.0]]:
		var x: float = sd[1]
		_rot_model(sk, sd[0] + "UpperLeg", Vector3(u.x * x, u.y, u.z), s)
		_rot_model(sk, sd[0] + "LowerLeg", Vector3(l.x * x, l.y, l.z), s)
		_rot_model(sk, sd[0] + "Foot", Vector3(0.28 * x, -0.42, 0.86).normalized(), s)
	_add_local(sk, "Spine", Vector3(deg_to_rad(14), 0, 0), s)
	_add_local(sk, "Chest", Vector3(deg_to_rad(10), 0, 0), s)
	_add_local(sk, "Neck", Vector3(deg_to_rad(-6), 0, 0), s)
	_add_local(sk, "Head", Vector3(deg_to_rad(-14), 0, 0), s)
	for sd in [["Left", 1.0], ["Right", -1.0]]:
		var x: float = sd[1]
		_rot_model(sk, sd[0] + "UpperArm", Vector3(0.32 * x, -0.62, 0.72).normalized(), s)
		_rot_model(sk, sd[0] + "LowerArm", Vector3(-0.38 * x, -0.82, 0.42).normalized(), s)
		_rot_model(sk, sd[0] + "Hand", Vector3(-0.12 * x, -0.97, 0.18).normalized(), s)


func _add_local(sk: Skeleton3D, bone: String, euler: Vector3, w: float) -> void:
	var bi = _fb(sk, bone)
	if bi < 0:
		return
	if _nat != null:
		_nat.add_local(sk, bi, euler, w)
		return
	var cur = sk.get_bone_pose_rotation(bi)
	sk.set_bone_pose_rotation(bi, cur * Quaternion.from_euler(euler * w))


# ------------------------------------------------------------------ adımla ilerleme (root motion)
## Anahtar animasyonda yere basan ayak (alçaktaki, kalkık olmayan) yerinde kalsın: o ayağın model uzayındaki kayması kadar
## gövde ters yönde ilerler -> root_vel (dünya, yatay). Saldırı kodu bunu hıza ekler (ayak kayması biter, adımlar "basar").
var _rm_prev_l := Vector3.INF
var _rm_prev_r := Vector3.INF
var root_vel_m := Vector3.ZERO   # ölçülmüş adımın açık kök izi (dünya hızı): hedefe yakınken de uygulanır (yana / dönüş kayması)
var _rt_prev := Vector3.INF
var rt_now := Vector3.ZERO   # ölçülmüş adımın şimdiye kadarki kök kayması (model uzayı, +Z ileri)
func _root_motion(sk: Skeleton3D, dt: float) -> void:
	if key_t < 0.0 or key_anim.is_empty() or dt <= 0.0:
		root_vel = root_vel.lerp(Vector3.ZERO, clampf(dt * 10.0, 0.0, 1.0))
		root_vel_m = Vector3.ZERO
		rt_now = Vector3.ZERO
		_rt_prev = Vector3.INF
		_rm_prev_l = Vector3.INF
		return
	var ks: Array = key_anim.get("keys", [])
	if ks.size() > 1 and ks[0].has("rt"):
		# ölçülmüş adım: kök izi anahtarlarda (model uzayı, yetişkin metre); ayak izinden tahmin yapılmaz
		var i := 0
		while i < ks.size() - 2 and float(ks[i + 1]["t"]) <= key_t:
			i += 1
		var a: Dictionary = ks[i]
		var b: Dictionary = ks[i + 1]
		var u := clampf((key_t - float(a["t"])) / maxf(0.0001, float(b["t"]) - float(a["t"])), 0.0, 1.0)
		var s: float = _bm._s if _bm != null and _bm._s > 0.0 else 1.0
		var rt: Vector3 = (a["rt"] as Vector3).lerp(b["rt"], u) * s
		if _rt_prev != Vector3.INF:
			var v: Vector3 = sk.global_transform.basis * ((rt - _rt_prev) / dt)
			v.y = 0.0
			root_vel_m = v
		_rt_prev = rt
		rt_now = rt
		root_vel = Vector3.ZERO
		return
	var lf = _fb(sk, "LeftFoot")
	var rf = _fb(sk, "RightFoot")
	if lf < 0 or rf < 0:
		return
	var pl = sk.get_bone_global_pose(lf).origin
	var pr = sk.get_bone_global_pose(rf).origin
	if _rm_prev_l != Vector3.INF:
		# yere basan ayak = gövdeye göre GERİYE kayan ayak (adım atan ayak öne gider); beden onun kaydığı kadar ileri gider.
		# Yalnız ileri: saldırırken rakipten asla uzaklaşmaz (havadaki ayağı basan sanıp geri itiyordu)
		var dl = pl - _rm_prev_l
		var dr = pr - _rm_prev_r
		var dm = dl if dl.z < dr.z else dr
		var vm = -dm / dt
		vm.y = 0
		vm.z = maxf(0.0, vm.z)
		vm.x *= 0.5
		var v = sk.global_transform.basis * vm
		v.y = 0
		if v.length() > 5.0:
			v = v.normalized() * 5.0
		root_vel = root_vel.lerp(v, clampf(dt * 18.0, 0.0, 1.0))
	_rm_prev_l = pl
	_rm_prev_r = pr


# ------------------------------------------------------------------ ayak yerleştirme (iki kemik IK)
## Her ayak altındaki zemine (arazi + çarpışma yüzeyi) basar: eğimde, basamakta ayaklar havada kalmaz / gömülmez; aşağıda kalan
## ayak için kalça alçalır. Animasyonun kaldırdığı ayak (adım) yüksekliğini korur. Ayak yönü korunur.
var _ankle_h := -1.0
static var _main_id := OS.get_main_thread_id()
func _main_thread() -> bool:
	return OS.get_thread_caller_id() == _main_id


## ---- DOĞAL YÜRÜYÜŞ (2026-12-11): hazır yürüme / koşu klibi gerçek insan kaydıyla (LaFAN1 yürüme + koşu, 26 + 50 döngü) ölçüldü;
## klipte eksik / fazla olan gövde hareketi adım evresine göre eklenir: kalça dönüşü (klipte ±1°, gerçekte ±10°), omuz yatması
## (koşuda ±23° yerine ±4°), zıplama (hafif koşuda 4 kat fazla), öne eğilme. Ayaklar klibin bastığı yerde kalır (bacak IK).
## Katsayılar: adım evresinin 1. harmoniği (dönüş / yatma) ve 2. harmoniği (kalça yüksekliği, bacak boyu birimi) farkı (gerçek − klip).
## ph0: klipte sol topuğun yere değdiği ilerleme. Ölçüm araçları _tmp/gait (dump.gd, feat.py, harm.py).
const GAIT := {
	"walk": {"py": [9.6, 0.9], "pr": [1.57, 1.77], "sy": [3.8, 0.5], "sr": [1.05, -2.58], "hb": [0.002, -0.024], "ln": 0.0, "ph0": 0.075},
	"jog": {"py": [-1.97, -2.84], "pr": [-2.58, 5.76], "sy": [14.18, -26.19], "sr": [-11.37, 15.84], "hb": [0.112, 0.045], "ln": -10.0, "ua": 9.0, "la": 0.0, "ph0": 0.0357},
	"run": {"py": [-1.86, -5.42], "pr": [-2.05, 7.05], "sy": [3.08, -16.02], "sr": [-13.83, 16.99], "hb": [0.074, 0.019], "ln": -20.0, "ua": 8.0, "la": 0.0, "ph0": 0.05}}
## ua / la: koşuda kollar gövdeye (oyuncu: "dirsekler çok açık, gövde çok yatıyor"; ölçüm: bilek gövde ortasından omuz eninin
## 1.03-1.12 katı uzakta, gerçek koşuda 0.70-0.83; dirsek 0.95, gerçek 0.83-0.93). ln: eğilme 17 / 26° → 12 / 17°
var gait_on := false     # 2026-12-11 oyuncu: "animasyonu tamamen eskiye çevir (koşu vs), bu halini beğenmedim" — kapalı: klip olduğu gibi
var gait_clip := ""     # CharacterModel her kare: çalan yürüme klibi ("" = yok)
var gait_ph := 0.0      # klibin ilerlemesi 0..1
var _gait_w := 0.0
var _gait_last := ""
var _gait_cm = null
var _gait_leg := -1.0


## ---- DÖNÜŞTE AĞIRLIK: hızla dönen beden virajın içine yatar (merkezcil denge: tan θ = v·ω / g), yatma yaylı ve gecikmeli
## (kütle hemen dönmez, biraz taşar), kalça içe kayar ki ayaklar gövdenin altında kalsın; baş dönülen yöne önden bakar.
## Oyuncu + NPC aynı (model hareketinden ölçülür). Havada / anahtar animasyonda (vuruş) yok.
var bank_on := false   # 2026-12-11 oyuncu: "ağırlığı sağa sola kaymaya vermişsin, F1 arabası gibi" — kapalı
var _bk_fw := Vector3.ZERO
var _bk_pos := Vector3.ZERO
var _bk_w := 0.0       # yumuşatılmış dönüş hızı (rad/sn)
var _bk_ang := 0.0     # yatma açısı (yay)
var _bk_vel := 0.0
var _bk_look := 0.0


func _bank(sk: Skeleton3D, dt: float) -> void:
	if not bank_on or dt <= 0.0:
		return
	if _gait_cm == null or not is_instance_valid(_gait_cm):
		_gait_cm = sk.get_parent()
		while _gait_cm != null and not _gait_cm.has_method("anim_progress"):
			_gait_cm = _gait_cm.get_parent()
		if _gait_cm == null:
			return
	var cm3 := _gait_cm as Node3D
	var fw_w := -cm3.global_transform.basis.z
	fw_w.y = 0.0
	if fw_w.length() < 0.01:
		return
	fw_w = fw_w.normalized()
	var pos := cm3.global_position
	if _bk_fw == Vector3.ZERO:
		_bk_fw = fw_w
		_bk_pos = pos
		return
	var om := _bk_fw.signed_angle_to(fw_w, Vector3.UP) / dt   # + = sola dönüş
	var vel := Vector2(pos.x - _bk_pos.x, pos.z - _bk_pos.z).length() / dt
	_bk_fw = fw_w
	_bk_pos = pos
	if vel > 40.0:   # ışınlanma / yer değiştirme
		vel = 0.0
		om = 0.0
	_bk_w = lerpf(_bk_w, clampf(om, -8.0, 8.0), 1.0 - exp(-dt * 10.0))
	var on: bool = key_t < 0.0 and weights.get("leap", 0.0) < 0.3 and weights.get("cast", 0.0) < 0.3 and weights.get("seal", 0.0) < 0.3
	var tgt := clampf(atan(vel * _bk_w / 9.8) * 0.35, deg_to_rad(-8.0), deg_to_rad(8.0)) if on and vel > 0.8 else 0.0   # 2026-12-11 oyuncu: "shift'te bile aşırı lean" (28° → 8°)
	# yay: kütle gecikir ve az taşar (sönüm 0.55)
	var k := 70.0
	_bk_vel += (k * (tgt - _bk_ang) - 2.0 * 0.55 * sqrt(k) * _bk_vel) * dt
	_bk_ang += _bk_vel * dt
	_bk_look = lerpf(_bk_look, clampf(_bk_w * 0.11, -0.35, 0.35) if on else 0.0, 1.0 - exp(-dt * 8.0))
	if absf(_bk_ang) < 0.002 and absf(_bk_look) < 0.002:
		return
	var hips := _fb(sk, "Hips")
	if hips < 0:
		return
	var toS: Basis = sk.global_transform.basis.inverse() * cm3.global_transform.basis
	var up := (toS * Vector3.UP).normalized()
	var fw := (toS * Vector3.FORWARD).normalized()
	var side := up.cross(fw)
	if _gait_leg < 0.0:
		var ul := _fb(sk, "LeftUpperLeg")
		var lf := _fb(sk, "LeftFoot")
		_gait_leg = sk.get_bone_global_rest(ul).origin.distance_to(sk.get_bone_global_rest(lf).origin) if ul >= 0 and lf >= 0 else 0.9
	# bütün beden ayak tabanı çevresinde içe yatar: kalça döner + içe kayar (ayaklar yerinde kalır), üst gövde biraz daha az yatar (denge)
	_grot(sk, hips, Basis(up.cross(side).normalized(), _bk_ang))
	var hpar := sk.get_bone_parent(hips)
	var hP := sk.get_bone_global_pose(hpar).basis if hpar >= 0 else Basis.IDENTITY
	var sh := side * sin(_bk_ang) * _gait_leg + up * (cos(_bk_ang) - 1.0) * _gait_leg
	sk.set_bone_pose_position(hips, sk.get_bone_pose_position(hips) + hP.inverse() * sh)
	_grot(sk, _fb(sk, "Chest"), Basis(up.cross(side).normalized(), -_bk_ang * 0.25))
	# baş dönüşe önden bakar, yatmayı yarı düzeltir (göz ufka)
	_grot(sk, _fb(sk, "Neck"), Basis(side.cross(fw).normalized(), _bk_look) * Basis(up.cross(side).normalized(), -_bk_ang * 0.35))


func _grot(sk: Skeleton3D, bi: int, R: Basis) -> void:
	if bi < 0:
		return
	var G := sk.get_bone_global_pose(bi).basis.orthonormalized()
	var par := sk.get_bone_parent(bi)
	var P := sk.get_bone_global_pose(par).basis.orthonormalized() if par >= 0 else Basis.IDENTITY
	sk.set_bone_pose_rotation(bi, (P.inverse() * R * G).get_rotation_quaternion())


func _gait(sk: Skeleton3D, dt: float) -> void:
	var want := 1.0 if gait_on and gait_clip != "" and key_t < 0.0 else 0.0
	for wk in ["ninja_run", "leap", "cast", "seal", "guard", "sneak"]:
		want = minf(want, 1.0 - clampf(float(weights.get(wk, 0.0)), 0.0, 1.0))
	if gait_clip != "":
		if gait_clip != _gait_last and _gait_w > 0.05:
			want = 0.0   # klip değişti: eski katsayılarla sön, sonra yenisiyle gel
		else:
			_gait_last = gait_clip
	_gait_w = move_toward(_gait_w, want, dt * 5.0)
	if _gait_w < 0.01 or not GAIT.has(_gait_last):
		return
	if _gait_cm == null or not is_instance_valid(_gait_cm):
		_gait_cm = sk.get_parent()
		while _gait_cm != null and not _gait_cm.has_method("anim_progress"):
			_gait_cm = _gait_cm.get_parent()
		if _gait_cm == null:
			return
	var g: Dictionary = GAIT[_gait_last]
	var w := _gait_w
	var a := TAU * (gait_ph - float(g["ph0"]))
	var c := cos(a)
	var sn := sin(a)
	var hv := func(k: String) -> float: return deg_to_rad(float(g[k][0]) * c + float(g[k][1]) * sn) * w
	var hips := _fb(sk, "Hips")
	var lf := _fb(sk, "LeftFoot")
	var rf := _fb(sk, "RightFoot")
	if hips < 0 or lf < 0 or rf < 0:
		return
	var toS: Basis = sk.global_transform.basis.inverse() * (_gait_cm as Node3D).global_transform.basis
	var up := (toS * Vector3.UP).normalized()
	var fw := (toS * Vector3.FORWARD).normalized()
	var side := up.cross(fw)   # karakterin solu
	if _gait_leg < 0.0:
		var ul := _fb(sk, "LeftUpperLeg")
		_gait_leg = sk.get_bone_global_rest(ul).origin.distance_to(sk.get_bone_global_rest(lf).origin) if ul >= 0 else 0.9
	# ayakların klipteki yeri (sonra bacak IK ile geri konur)
	var fpos := [sk.get_bone_global_pose(lf).origin, sk.get_bone_global_pose(rf).origin]
	var fbas := [sk.get_bone_global_pose(lf).basis, sk.get_bone_global_pose(rf).basis]
	# kalça: dönüş + yatma + yükseklik
	var Q := Basis(side.cross(fw).normalized(), hv.call("py")) * Basis(side.cross(up).normalized(), hv.call("pr") * 0.0)   # yana yatma: oyuncu "düz yolda sağa sola kayıyor"
	_grot(sk, hips, Q)
	var dh := (float(g["hb"][0]) * cos(2.0 * a) + float(g["hb"][1]) * sin(2.0 * a)) * _gait_leg * w
	var hpar := sk.get_bone_parent(hips)
	var hP := sk.get_bone_global_pose(hpar).basis if hpar >= 0 else Basis.IDENTITY
	sk.set_bone_pose_position(hips, sk.get_bone_pose_position(hips) + hP.inverse() * (up * dh))
	# gövde: kalça dönüşünü geri al (üst gövde klipteki gibi kalsın) + omuz dönüşü / yatması / eğilme farkı, omurgaya yayılır
	var C := Basis(side.cross(fw).normalized(), hv.call("sy") * 0.5) * Basis(side.cross(up).normalized(), hv.call("sr") * 0.0) * Basis(up.cross(fw).normalized(), deg_to_rad(float(g["ln"])) * w * 0.0)
	_grot(sk, _fb(sk, "Spine"), C * Q.inverse())
	_grot(sk, _fb(sk, "Chest"), C)
	# kollar gövdeye yakın sallanır: üst kol dirseği, ön kol bileği orta çizgiye çeker (global, öne eksen çevresinde)
	if g.has("ua"):
		var ax := up.cross(side).normalized()
		for sd in [["Left", 1.0], ["Right", -1.0]]:
			_grot(sk, _fb(sk, String(sd[0]) + "UpperArm"), Basis(ax * float(sd[1]), deg_to_rad(float(g["ua"])) * w))
			_grot(sk, _fb(sk, String(sd[0]) + "LowerArm"), Basis(ax * float(sd[1]), deg_to_rad(float(g["la"])) * w))
	# baş: omuzun yeni dönüşüne karşı bakış sabit kalır
	_grot(sk, _fb(sk, "Neck"), (C * C).inverse().slerp(Basis.IDENTITY, 0.3))
	# ayaklar klibin bastığı yerde: bacak IK + ayak yönü korunur
	var sides := ["Left", "Right"]
	for i in 2:
		_leg_ik(sk, sides[i], fpos[i])
		var fb: int = lf if i == 0 else rf
		var par := sk.get_bone_parent(fb)
		var pb: Basis = sk.get_bone_global_pose(par).basis.orthonormalized() if par >= 0 else Basis.IDENTITY
		sk.set_bone_pose_rotation(fb, (pb.inverse() * (fbas[i] as Basis).orthonormalized()).get_rotation_quaternion())


func _foot_ik(sk: Skeleton3D) -> void:
	if not foot_ik:
		return
	var owner3d = sk.get_parent()
	while owner3d and not (owner3d is CharacterBody3D):
		owner3d = owner3d.get_parent()
	if owner3d == null:
		return
	var gr = owner3d.get("grounded")
	if not (bool(gr) if gr != null else (owner3d as CharacterBody3D).is_on_floor()):
		return   # havada / zıplarken yok (oyuncu/düşman kendi zemin bilgisini tutar)
	var cam = get_viewport().get_camera_3d() if get_viewport() else null
	if cam and cam.global_position.distance_to(owner3d.global_position) > (35.0 if owner3d == Game.player else 12.0):
		return   # uzaktakiler için atla (maliyet); oyuncu dışındakilerde 12 m (kalabalık savaşta kişi başı iki ışın)
	var gt: Transform3D = sk.global_transform
	if _ankle_h < 0.0:
		var a = _fb(sk, "LeftFoot")
		if a < 0:
			return
		_ankle_h = (gt * sk.get_bone_global_rest(a).origin).y - owner3d.global_position.y
		if _ankle_h <= 0.0 or _ankle_h > 0.4:
			_ankle_h = 0.08
	var root_y: float = owner3d.global_position.y
	var space = owner3d.get_world_3d().direct_space_state if _main_thread() else null   # iş parçacığında fizik sorgusu yok: yalnız arazi yüksekliği
	var targets_ik = {}
	var drop = 0.0
	for side in ["Left", "Right"]:
		var fb = _fb(sk, side + "Foot")
		if fb < 0:
			return
		var P: Vector3 = gt * sk.get_bone_global_pose(fb).origin
		var lift = maxf(0.0, (P.y - root_y) - _ankle_h)   # animasyonun kaldırdığı yükseklik
		if lift > 0.12:
			continue   # havadaki ayak (tekme, adım): zemine oturtma yok; bacağı yeniden bükmek dizi ters çeviriyordu
		var gy = Game.ground_height(P.x, P.z)
		var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(P.x, root_y + 0.6, P.z), Vector3(P.x, root_y - 0.7, P.z), 1, [owner3d.get_rid()])) if space != null else {}
		if not hit.is_empty():
			gy = maxf(gy, float(hit["position"].y)) if absf(float(hit["position"].y) - root_y) < 0.6 else gy
		elif gy < root_y - 0.6:
			continue   # arazi ayağın çok altında (iç mekân / köprü / çatı) ve ışın yok: zemin bilinmiyor, ayak animasyondaki gibi kalır
		var dy = clampf(gy - root_y, -0.45, 0.45)
		if absf(dy) < 0.015:
			continue
		targets_ik[side] = [fb, P + Vector3(0, dy + (0.0 if lift > 0.06 else 0.0), 0)]
		drop = minf(drop, dy)
	if targets_ik.is_empty():
		return
	if drop < -0.01:   # alçaktaki ayağa uzanabilmek için kalça iner
		var hb = _fb(sk, "Hips")
		if hb >= 0:
			sk.set_bone_pose_position(hb, sk.get_bone_pose_position(hb) + Vector3(0, drop / maxf(0.01, gt.basis.get_scale().y), 0))
	var inv = gt.affine_inverse()
	for side in targets_ik:
		var fb: int = targets_ik[side][0]
		var keep: Basis = sk.get_bone_global_pose(fb).basis
		_leg_ik(sk, side, inv * (targets_ik[side][1] as Vector3))
		var par = sk.get_bone_parent(fb)
		var pb: Basis = sk.get_bone_global_pose(par).basis if par >= 0 else Basis.IDENTITY
		sk.set_bone_pose_rotation(fb, (pb.inverse() * keep).get_rotation_quaternion())


func _leg_ik(sk: Skeleton3D, side: String, tgt: Vector3) -> void:
	var ub = _fb(sk, side + "UpperLeg")
	var lb = _fb(sk, side + "LowerLeg")
	var fb = _fb(sk, side + "Foot")
	if ub < 0 or lb < 0 or fb < 0:
		return
	var S = sk.get_bone_global_pose(ub).origin
	var E = sk.get_bone_global_pose(lb).origin
	var H = sk.get_bone_global_pose(fb).origin
	var a = S.distance_to(E)
	var b = E.distance_to(H)
	var d = tgt - S
	var dist = clampf(d.length(), 0.05, a + b - 0.002)
	var dn = d.normalized()
	# diz hep öne (hafif dışa) bakar: düz bacakta mevcut diz yönü belirsiz kalıp diz yana açılıyordu
	var pole = Vector3(0.12 if side == "Left" else -0.12, 0.0, 1.0)
	var bent = (E - (S + (H - S) * 0.5))
	if bent.length() > 0.03 and bent.normalized().z > 0.3:
		pole = bent   # animasyon dizi zaten belirgin öne kırmışsa onu koru
	var perp = pole - dn * pole.dot(dn)
	if perp.length() < 0.001:
		perp = Vector3(0, 0, 1)
	perp = perp.normalized()
	var cos_a = clampf((a * a + dist * dist - b * b) / (2.0 * a * dist), -1.0, 1.0)
	var knee = S + (dn * cos_a + perp * sqrt(1.0 - cos_a * cos_a)) * a
	_rot_model(sk, side + "UpperLeg", knee - S, 1.0)
	var E2 = sk.get_bone_global_pose(lb).origin
	_rot_model(sk, side + "LowerLeg", (S + dn * dist) - E2, 1.0)

## Kemik numarası önbelleği: kemik adıyla arama (dize -> StringName -> karma) her karakterde her kare onlarca kez yapılıyordu
var _fb_c := {}
var _fb_sk: Skeleton3D = null

func _fb(sk: Skeleton3D, bone: String) -> int:
	if sk != _fb_sk:
		_fb_c.clear()
		_fb_sk = sk
	var v = _fb_c.get(bone)
	if v == null:
		v = sk.find_bone(bone)
		_fb_c[bone] = v
	return v


## Sürüm 2 canavar pelerininde DÖRT AYAK koşu (2026-12-08 kullanıcı: "çömelik duruşta köpek gibi 4 elle yürümeli, normal koşuyor").
## Kalça alçak, gövde öne yatık, baş kalkık; kollar ön bacak gibi: koşu klibinin adım fazıyla TIRIS (sol kol sağ bacakla birlikte
## öne), yere değen avuç açık ve aşağı bakar. Faz sahibi model yazar (koşu klibinin konumu): kollar bacaklarla aynı ritim.
var quad_ph := 0.0


func _quad_run(sk: Skeleton3D, w: float) -> void:
	var hb := _fb(sk, "Hips")
	if hb >= 0 and grounded:
		sk.set_bone_pose_position(hb, sk.get_bone_pose_position(hb) + Vector3(0, -0.38 * w, 0))
	var bob := absf(sin(quad_ph)) * 0.06
	_add_local(sk, "Spine", Vector3(deg_to_rad(58.0) + bob, 0, 0), w)
	_add_local(sk, "Chest", Vector3(deg_to_rad(8.0) - bob * 0.5, 0, 0), w)
	_add_local(sk, "Neck", Vector3(deg_to_rad(-52.0), 0, 0), w)
	for side in ["Left", "Right"]:
		var sd := 1.0 if side == "Left" else -1.0
		# sol kol sağ bacakla aynı fazda (tırıs): koşu klibinde sol bacak öne -> sağ kol geride
		var k := 0.5 + 0.5 * sin(quad_ph + (0.0 if side == "Left" else PI))   # 1 = kol en önde (yere uzanır), 0 = geride (itmiş)
		var lift := maxf(0.0, cos(quad_ph + (0.0 if side == "Left" else PI))) * 0.35   # öne savrulurken yerden kalkar
		var up := Vector3(0.22 * sd, -0.82 + lift * 0.5, 0.55).lerp(Vector3(0.2 * sd, -0.97, -0.12), 1.0 - k).normalized()
		var lo := Vector3(0.06 * sd, -0.9 + lift, 0.42).lerp(Vector3(0.05 * sd, -0.98, 0.05), 1.0 - k).normalized()
		_rot_model(sk, side + "UpperArm", up, w)
		_rot_model(sk, side + "LowerArm", lo, w)
		_flat_hand(sk, side, Vector3(0, -0.95, 0.3).normalized(), w)
