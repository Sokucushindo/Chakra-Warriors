class_name BijuuArts
extends RefCounted
## Kuyruklu canavarların kendine özgü teknikleri (animedeki gibi): her canavarın üç imza tekniği + kendi pençe/vuruş tarzı.
## Hem oyuncu jinchūriki'si (pelerin / tam dönüşüm, BeastCloak), hem vahşi canavar boss'ları (TailedBeast), hem düşman
## jinchūriki'ler (Enemy "beast") aynı kodu kullanır; ölçek (s) insan boyu = 1, dev canavar ≈ boy / 10.
## Her teknik gerçek bir etki bırakır: gömme/bağlama, kör etme, aşındırma, yavaşlatma, lav/sümük/mercan zemini, çekip çarpma...
##   use(user, beast_id, key, ctx)   ctx: {"s": ölçek, "dmg": ana vuruş hasarı, "from": çıkış noktası, "aim": hedef nokta, "tgt": hedef}

const TECHS := {
	"shukaku": [
		{"key": "renkudan", "name": "Fūton: Renkūdan", "desc": "Sıkıştırılmış hava mermisi: ağaçları devirir, hedefi savurur", "cd": 6.0, "cost": 18.0},
		{"key": "sabaku_taiso", "name": "Sabaku Taisō", "desc": "Kum tsunamisi: yolundakileri kuma gömer (hareketsiz)", "cd": 10.0, "cost": 26.0},
		{"key": "suna_tate", "name": "Suna no Tate", "desc": "Kum kubbesi: gelen mermileri yutar, hasarı yarıya indirir", "cd": 16.0, "cost": 22.0},
		{"key": "ryusa_soso", "name": "Ryūsa Bakuryū: Sabaku Sōsō", "desc": "Yer kum seline döner: alandaki herkes kuma gömülür, kum sıkışıp ezer; alan uzun süre bataklık kum kalır", "cd": 22.0, "cost": 60.0, "epic": true},
		{"key": "renkudan_rensha", "name": "Fūton: Renkūdan Rensha", "desc": "Art arda beş dev hava mermisi yelpaze gibi", "cd": 16.0, "cost": 45.0, "epic": true},
		{"key": "suna_sasandan", "name": "Fūton: Sasandan", "desc": "Rüzgârla saçma gibi kum taneleri: kanına giren kum hedefi ağırlaştırır", "cd": 7.0, "cost": 20.0},
		{"key": "suna_shuriken", "name": "Suna Shuriken", "desc": "Hedefe kıvrılarak uçan altı dönen kum yıldızı", "cd": 8.0, "cost": 22.0},
		{"key": "sabaku_kyu", "name": "Sabaku Kyū", "desc": "Yerden dev kum eli fışkırır, hedefi avucuna alıp sıkar", "cd": 14.0, "cost": 34.0},
		{"key": "tanuki_neiri", "name": "Tanuki Neiri no Jutsu", "desc": "Bilerek uyursun (savunmasız), Shukaku uyanır: 14 sn güç + kum yaraları kapatır", "cd": 30.0, "cost": 30.0},
		{"key": "suna_shigure", "name": "Suna Shigure", "desc": "Hedefin üstüne kum yağmuru: alan yavaşlar, taneler yaralar", "cd": 16.0, "cost": 36.0, "epic": true},
	],
	"matatabi": [
		{"key": "neko_pounce", "name": "Bakeneko Sıçrayışı", "desc": "Mavi alevli kedi sıçrayışı + üç pençe yarığı", "cd": 5.0, "cost": 14.0},
		{"key": "aobi_dama", "name": "Ao-bi Dama", "desc": "Mavi ateş topları: düştüğü yer uzun süre yanar", "cd": 8.0, "cost": 22.0},
		{"key": "kaen_breath", "name": "Kaen: Mavi Alev Nefesi", "desc": "Sürekli mavi alev akışı, yakar", "cd": 12.0, "cost": 28.0},
		{"key": "aobi_rinkaku", "name": "Ao-bi Rinkaku", "desc": "Hedefin çevresine kaçış yolu bırakmayan mavi alev halkası; ortası patlar", "cd": 22.0, "cost": 55.0, "epic": true},
		{"key": "bakeneko_rengeki", "name": "Bakeneko Rengeki", "desc": "Hedefe üç kez art arda mavi alevli sıçrayış, ardında alev izi", "cd": 16.0, "cost": 45.0, "epic": true},
		{"key": "byoen_hoka", "name": "Byōen Hōka", "desc": "Ağızdan binayı yıkıp betonu eriten dev ateş topu (kanon: Yugito, Matatabi'ye dönüşmüşken)", "cd": 10.0, "cost": 30.0},
		{"key": "daibyo_sogeki", "name": "Daibyō Sōgeki", "desc": "İki dev mavi alevli pençe çapraz iner, hedef havaya savrulur", "cd": 6.0, "cost": 18.0},
		{"key": "nibi_rengokuen", "name": "Nibi: Rengokuen", "desc": "Hedefin altından sarmal mavi alev hortumu: içe çeker, yakar, patlar", "cd": 22.0, "cost": 55.0, "epic": true},
		{"key": "nezumi_kedama", "name": "Nezumi Kedama", "desc": "Mavi alevli kıl yumağı fareler zikzak koşup hedefe yapışır ve patlar", "cd": 10.0, "cost": 24.0},
		{"key": "hiso", "name": "Hisō", "desc": "Yüksek sıçrayış, pençeler açık dalış: yere çakar", "cd": 9.0, "cost": 22.0},
	],
	"isobu": [
		{"key": "sango", "name": "Sango: Mercan Büyütme", "desc": "Yerden mercan fışkırır: hedefi hapseder, mercan duvar olarak kalır", "cd": 9.0, "cost": 22.0},
		{"key": "shell_roll", "name": "Kabuk Yuvarlanışı", "desc": "Dikenli kabukla yuvarlanarak ezip geçer", "cd": 7.0, "cost": 18.0},
		{"key": "kiri_genjutsu", "name": "Kiri no Genjutsu", "desc": "Yanılsama sisi: düşmanlar hedef şaşırır, yavaşlar", "cd": 15.0, "cost": 26.0},
		{"key": "sango_mori", "name": "Sango Mori", "desc": "Sarmal büyüyen mercan ormanı: yakalananlar sıkışır, mercanlar siper olarak kalır", "cd": 22.0, "cost": 55.0, "epic": true},
		{"key": "suiro_kyudan", "name": "Suirō Kyūdan", "desc": "Hedef dev su küresine hapsolur, nefessiz kalır; küre patlayınca savrulur", "cd": 18.0, "cost": 50.0, "epic": true},
		{"key": "chodan_koro", "name": "Chōdan Kōro", "desc": "Yükseğe sıçrar, kabuğuyla hedefe çakılır: mercan dikenleri fışkırır", "cd": 14.0, "cost": 32.0},
		{"key": "daikaisuidan", "name": "Suiton: Daikaisuidan", "desc": "Ağızdan dev su kütlesi mermisi: çarpınca dalga olup geri iter, ıslatır", "cd": 10.0, "cost": 26.0},
		{"key": "kagenade", "name": "Kagenade", "desc": "Kuyrukla yeri süpüren yarım daire: yerdekileri biçip düşürür", "cd": 7.0, "cost": 18.0},
		{"key": "daibakufu", "name": "Suiton: Daibakufu", "desc": "Önüne dev şelale dalgası kopar, yolundakileri sürükler", "cd": 20.0, "cost": 50.0, "epic": true},
		{"key": "ko_bunshin", "name": "Sanbi Ko-Bunshin", "desc": "Dört minik dikenli kaplumbağa klon koşup ısırır, yavaşlatır", "cd": 12.0, "cost": 24.0},
	],
	"son_goku": [
		{"key": "kakogan", "name": "Yōton: Kakōgan", "desc": "Lav kaya mermileri: düştüğü yerde lav gölü kalır", "cd": 6.0, "cost": 18.0},
		{"key": "funkatsu", "name": "Yōton: Funkatsu", "desc": "Yer patlar, lav fışkırıkları düşmanı havaya fırlatır", "cd": 11.0, "cost": 28.0},
		{"key": "yoton_yoroi", "name": "Yōton no Yoroi", "desc": "Lav zırhı: hasar azalır, değen düşman yanar", "cd": 18.0, "cost": 24.0},
		{"key": "kazan_u", "name": "Yōton: Kazan-u", "desc": "Gökten lav kayası yağmuru: düştükleri yer lav gölüne döner", "cd": 22.0, "cost": 60.0, "epic": true},
		{"key": "yoton_funka", "name": "Yōton: Funka", "desc": "Yer çizgi hâlinde yarılır, art arda lav sütunları fışkırır", "cd": 18.0, "cost": 50.0, "epic": true},
		{"key": "kakazan", "name": "Yōton: Kakazan", "desc": "Beden yanardağ olur: çevreye yay çizen lav bombaları, düştükleri yer lav gölü", "cd": 24.0, "cost": 58.0, "epic": true},
		{"key": "enen_hoka", "name": "En'en Hōka", "desc": "Ağızdan lavlı alev seli: düştüğü çizgide yer yarılıp tutuşur", "cd": 9.0, "cost": 24.0},
		{"key": "shakugaryugan", "name": "Yōton: Shakugaryūgan", "desc": "Art arda yay çizen kızgın lav kayaları", "cd": 8.0, "cost": 22.0},
		{"key": "yoken_rengeki", "name": "Yōken Rengeki", "desc": "Lav kaplı yumruklarla dört darbe; sonuncusu savurur", "cd": 6.0, "cost": 16.0},
		{"key": "yoganryu", "name": "Yōton: Yōganryū", "desc": "Yer yarılır, önüne lav nehri akar: içinde kalan yanar, yavaşlar", "cd": 15.0, "cost": 36.0},
	],
	"kokuo": [
		{"key": "futton_boil", "name": "Futton: Kaishin", "desc": "Kaynar buhar bulutu: içindekiler haşlanır, savunması erir", "cd": 10.0, "cost": 24.0},
		{"key": "horn_ram", "name": "Boynuz Hücumu", "desc": "Buhar itişli dev hücum: her şeyi savurur", "cd": 6.0, "cost": 16.0},
		{"key": "steam_burst", "name": "Jōki Bōi: Buhar Patlaması", "desc": "Bedenden çevreye buhar patlaması", "cd": 9.0, "cost": 20.0},
		{"key": "futton_mojo", "name": "Futton: Mōjō", "desc": "Bedenden dev kaynar buhar fırtınası: yakındakiler haşlanıp savrulur, alan kaynar", "cd": 22.0, "cost": 55.0, "epic": true},
		{"key": "gokaku_totsugeki", "name": "Gōkaku Totsugeki", "desc": "Buhar itişli üç boynuz hücumu art arda", "cd": 16.0, "cost": 45.0, "epic": true},
		{"key": "tsunoori", "name": "Tsunoori", "desc": "Boynuzla yukarı savurma: korumayı kırar, sersemletir", "cd": 6.0, "cost": 16.0},
		{"key": "kairiki_muso", "name": "Futton: Kairiki Musō", "desc": "Chakra kaynar: 10 sn yakın dövüş çok ağırlaşır, hızlanırsın", "cd": 22.0, "cost": 28.0},
		{"key": "joki_no_yoroi", "name": "Jōki no Yoroi", "desc": "Buhar zırhı: yakına gelen her saldırgan haşlanıp savrulur", "cd": 20.0, "cost": 26.0},
		{"key": "fungokyaku", "name": "Fungōkyaku", "desc": "Buharla atılıp tek tekmeyle hedefi uzağa uçurur", "cd": 8.0, "cost": 20.0},
		{"key": "joki_ho", "name": "Futton: Jōki Hō", "desc": "Ağızdan basınçlı buhar topu: çarptığı yerde haşlayan bulut", "cd": 9.0, "cost": 22.0},
	],
	"saiken": [
		{"key": "fukuso", "name": "Fukuso: Asit Baloncukları", "desc": "Süzülen baloncuklar patlayınca aşındırır (zırh erir)", "cd": 7.0, "cost": 18.0},
		{"key": "slime", "name": "Yapışkan Sümük", "desc": "Geniş sümük gölü: içindekiler saplanıp yavaşlar", "cd": 11.0, "cost": 22.0},
		{"key": "acid_mist", "name": "Asit Sisi", "desc": "Yakıcı yeşil sis bulutu", "cd": 13.0, "cost": 24.0},
		{"key": "fukuso_arashi", "name": "Fukuso Arashi", "desc": "Gökyüzünü dolduran asit baloncuğu fırtınası", "cd": 20.0, "cost": 55.0, "epic": true},
		{"key": "nenko_shinshoku", "name": "Nenkō Shinshoku", "desc": "Öne yayılan sümük seli: yollar yapışır, değen zırh erir", "cd": 18.0, "cost": 50.0, "epic": true},
		{"key": "hiruma", "name": "Hiruma", "desc": "Sülük gibi sümük iplikleri yapışır: hedefin chakrasını ve canını emer", "cd": 12.0, "cost": 24.0},
		{"key": "chirokyu", "name": "Chirōkyū", "desc": "Ağızdan yoğun asit gazı konisi: değdiğini çürütür", "cd": 11.0, "cost": 26.0},
		{"key": "mizuame_nabara", "name": "Suiton: Mizuame Nabara", "desc": "Yere yapışkan şurup yayılır: basan saplanıp kalır", "cd": 14.0, "cost": 26.0},
		{"key": "shabondama", "name": "Shabondama no Ninjutsu", "desc": "Hedef dev sabun köpüğüne hapsolur, süzülür, patlayınca yere çakılır", "cd": 16.0, "cost": 30.0},
		{"key": "homatsu", "name": "Suiton: Hōmatsu no Jutsu", "desc": "Yüzlerce küçük köpük: görüşü kapatır, yavaşlatır", "cd": 14.0, "cost": 24.0, "epic": true},
	],
	"chomei": [
		{"key": "hane_flight", "name": "Hane: Böcek Kanatları", "desc": "Kanatlanıp havada süzül (Boşluk: yüksel)", "cd": 14.0, "cost": 20.0},
		{"key": "rinpun", "name": "Rinpun Hikōmei", "desc": "Pul tozu + kör eden ışık patlaması", "cd": 10.0, "cost": 22.0},
		{"key": "mushi_swarm", "name": "Mushi Dama: Böcek Sürüsü", "desc": "Güdümlü böcek sürüsü ısırır, chakra emer", "cd": 8.0, "cost": 18.0},
		{"key": "rinpun_kosen", "name": "Rinpun Kōsen", "desc": "Alanı pul tozu sisi kaplar, art arda kör eden ışık patlamaları", "cd": 22.0, "cost": 55.0, "epic": true},
		{"key": "mushi_arashi", "name": "Mushi Arashi", "desc": "Beş güdümlü böcek sürüsü birden", "cd": 18.0, "cost": 50.0, "epic": true},
		{"key": "mushikui", "name": "Mushikui", "desc": "Çenelerle atılıp ısırır: yara kanar", "cd": 6.0, "cost": 16.0},
		{"key": "gekito_yokaku", "name": "Gekitō Yōkaku", "desc": "Parlayan boynuzla düz çizgide delip geçen hücum", "cd": 9.0, "cost": 22.0},
		{"key": "kokun", "name": "Kokūn", "desc": "İpek kozaya kapanırsın: içindeyken vurulamazsın, çıkınca yaraların kapanmış", "cd": 28.0, "cost": 30.0},
		{"key": "chakra_kyushu", "name": "Chakura Kyūshū", "desc": "Çevredeki düşmanların chakrası ışık zerreleri olarak sana akar", "cd": 18.0, "cost": 10.0},
		{"key": "hane_arashi", "name": "Fūton: Hane Arashi", "desc": "Altı kanat bir kez çırpılır: önündeki her şey savrulur", "cd": 12.0, "cost": 30.0, "epic": true},
	],
	"gyuki": [
		{"key": "sumi", "name": "Sumi Fūin: Mürekkep Püskürtme", "desc": "Mürekkep jeti: kör eder, yavaşlatır, zemini kaplar", "cd": 8.0, "cost": 18.0},
		{"key": "tako_ude", "name": "Tako Ude: Lariat", "desc": "Dokunaç uzanır, yakalar, çekip yere çarpar", "cd": 7.0, "cost": 20.0},
		{"key": "tako_bunshin", "name": "Tako Bunshin", "desc": "Mürekkep bulutunda klonlar bırakıp kaçış", "cd": 16.0, "cost": 26.0},
		{"key": "sumi_nami", "name": "Sumi Nami", "desc": "Öne kopan mürekkep tsunamisi: kör eder, yavaşlatır, zemini mürekkebe boğar", "cd": 20.0, "cost": 55.0, "epic": true},
		{"key": "hachi_ude", "name": "Hachibi Ude Rengeki", "desc": "Sekiz dokunaç hedefin çevresine art arda iner, yeri yarar", "cd": 16.0, "cost": 50.0, "epic": true},
		{"key": "manjigatame", "name": "Fūinjutsu: Manjigatame", "desc": "Mürekkep hedefi sarar, üç saniyede mühürler: chakrası emilir, teknik yapamaz", "cd": 24.0, "cost": 40.0, "epic": true},
		{"key": "hachimaki", "name": "Bijū Hachimaki", "desc": "Kuyruklar hedefi sarıp düğümler, sıkıştırıp ezer", "cd": 14.0, "cost": 30.0},
		{"key": "sumi_bunshin", "name": "Sumi Bunshin no Jutsu", "desc": "Üç mürekkep klonu koşup vurur, değince mürekkep olup kör eder", "cd": 12.0, "cost": 26.0},
		{"key": "tsuno_tsuki", "name": "Tsuno Tsuki", "desc": "Boğa boynuzlarıyla tosla: önündekini havaya fırlatır", "cd": 6.0, "cost": 16.0},
		{"key": "hachibi_kaiten", "name": "Hachibi Kaiten", "desc": "Sekiz kuyrukla bir tur dön: yakındaki herkes savrulur", "cd": 8.0, "cost": 20.0},
	],
	"kurama": [
		{"key": "chakra_kaina", "name": "Chakra Kolu", "desc": "Dev chakra eli uzanır, yakalar, çekip ezer", "cd": 6.0, "cost": 18.0},
		{"key": "biju_hoko", "name": "Bijū Hōkō: Kükreme", "desc": "Koni şok dalgası: savurur, sersemletir, ağaçları yatırır", "cd": 9.0, "cost": 20.0},
		{"key": "bijudama_rasengan", "name": "Bijūdama Rasengan", "desc": "Dönen canavar topu: dev kubbe patlaması, çoklu vuruş (Rasenshuriken bilmek gerekir)", "cd": 14.0, "cost": 36.0},
		{"key": "kyubi_biso", "name": "Kyūbi Bisō", "desc": "Dokuz kuyruk sırayla yeri döver: önündeki her şey savrulur", "cd": 18.0, "cost": 55.0, "epic": true},
		{"key": "bijudama_rendan", "name": "Bijūdama Rendan", "desc": "Art arda üç dev Kuyruklu Canavar Topu", "cd": 28.0, "cost": 90.0, "epic": true},
		{"key": "kokuho", "name": "Kokuhō", "desc": "Ağızdan art arda üç hızlı sıkıştırılmış chakra mermisi", "cd": 8.0, "cost": 26.0},
		{"key": "kyubi_tatsumaki", "name": "Kyūbi no Tatsumaki", "desc": "Hedefin yerinde chakra hortumu: içe çeker, sonunda savurur", "cd": 18.0, "cost": 44.0},
		{"key": "fu_kanchi", "name": "Fu no Kanjō Kanchi", "desc": "Düşmanlık sezisi: saklananlar açığa çıkar, gizlenme bozulur", "cd": 25.0, "cost": 12.0},
		{"key": "kyubi_soga", "name": "Kyūbi Sōga", "desc": "İki pençe art arda biçer, ikincisi yere çakar", "cd": 6.0, "cost": 18.0},
		{"key": "biju_rasenshuriken", "name": "Bijū Rasenshuriken", "desc": "Canavar chakrasıyla dev Rasenshuriken: hedefte rüzgâr bıçaklı fırtına (Rasenshuriken şart)", "cd": 30.0, "cost": 85.0, "epic": true},
	],
	# On Kuyruk (kanon): dağları silen dev Bijūdama, kükreme şok dalgası, Tenpenchii (doğal afetler: yıldırım, hortum, deprem)
	"jubi": [
		{"key": "jubi_bijudama", "name": "Jūbi Bijūdama", "desc": "Ağzında uzun uzun toplanan dev Kuyruklu Canavar Topu: düştüğü yeri siler", "cd": 16.0, "cost": 80.0},
		{"key": "biju_hoko", "name": "Bijū Hōkō: Kükreme", "desc": "Koni şok dalgası: savurur, sersemletir, ağaçları yatırır", "cd": 9.0, "cost": 20.0},
		{"key": "shinju_ne", "name": "Shinju no Ne", "desc": "Yerden Shinju kökleri fışkırır: yakındaki düşmanları sarıp bağlar, chakralarını emer", "cd": 12.0, "cost": 40.0},
		{"key": "jubi_gowan", "name": "Jūbi Gōwan", "desc": "On Kuyruk'un dev kolu gökten iner: yumruk yeri çökertir, çevresini savurur", "cd": 10.0, "cost": 32.0},
		{"key": "tenpenchii", "name": "Tenpenchii", "desc": "Doğal afetler: gök kararır, yıldırımlar düşer, hortumlar gezer, yer sarsılıp yarılır", "cd": 30.0, "cost": 120.0, "epic": true},
		{"key": "bijudama_rendan", "name": "Bijūdama Rendan", "desc": "Art arda üç dev Kuyruklu Canavar Topu", "cd": 28.0, "cost": 90.0, "epic": true},
	],
}

## Tam dönüşüm / boss pençesi: canavara özgü vuruş tarzı [element, renk, ek etki]
const MELEE := {
	"shukaku": ["fuuton", Color(0.86, 0.72, 0.48), "sand"], "matatabi": ["katon", Color(0.35, 0.55, 1.0), "burn"],
	"isobu": ["suiton", Color(0.45, 0.85, 0.8), "coral"], "son_goku": ["yoton", Color(1.0, 0.45, 0.1), "burn"],
	"kokuo": ["futton", Color(0.97, 0.95, 0.92), "steam"], "saiken": ["suiton", Color(0.7, 0.95, 0.8), "acid"],
	"chomei": ["fuuton", Color(0.6, 1.0, 0.45), "wind"], "gyuki": ["raiton", Color(0.25, 0.15, 0.3), "ink"],
	"kurama": ["katon", Color(1.0, 0.5, 0.12), "burn"], "raiju": ["raiton", Color(0.5, 0.75, 1.0), "shock"],
}

const SAND := Color(0.86, 0.72, 0.48)
const MAX_FIELDS := 14
static var _fields := 0
static var _epic_t := {}   # canavar türü -> son epik teknik zamanı (ms)


## Tekniğin canavar hareketi: [rig hareketi, süre sn, etkinin çıktığı an (0..1)] — tam dönüşümdeki oyuncu ve dünya canavarı aynı tabloyu kullanır
const ANIM := {
	"renkudan": ["cast", 1.0, 0.36], "aobi_dama": ["cast", 1.0, 0.36], "slime": ["cast", 1.0, 0.36], "sumi": ["cast", 1.0, 0.36],
	"bijudama_rasengan": ["cast", 1.1, 0.36], "mushi_swarm": ["cast", 1.0, 0.36], "fukuso": ["cast", 1.0, 0.36],
	"renkudan_rensha": ["cast", 1.4, 0.3], "bijudama_rendan": ["cast", 1.4, 0.3],
	"kaen_breath": ["breath", 1.8, 0.18], "futton_boil": ["breath", 1.6, 0.18], "steam_burst": ["breath", 1.4, 0.2], "acid_mist": ["breath", 1.6, 0.18],
	"rinpun": ["breath", 1.6, 0.18], "rinpun_kosen": ["breath", 1.8, 0.18], "sumi_nami": ["breath", 1.8, 0.18], "futton_mojo": ["breath", 1.8, 0.18],
	"kiri_genjutsu": ["breath", 1.8, 0.18], "fukuso_arashi": ["breath", 1.8, 0.18], "mushi_arashi": ["breath", 1.8, 0.18], "nenko_shinshoku": ["breath", 1.8, 0.18],
	"biju_hoko": ["roar", 1.4, 0.3],
	"sabaku_taiso": ["rear", 1.4, 0.58], "ryusa_soso": ["rear", 1.5, 0.58], "sango": ["rear", 1.3, 0.58], "sango_mori": ["rear", 1.5, 0.58],
	"funkatsu": ["rear", 1.4, 0.58], "kazan_u": ["rear", 1.5, 0.58], "yoton_funka": ["rear", 1.5, 0.58], "suiro_kyudan": ["rear", 1.4, 0.58],
	"aobi_rinkaku": ["rear", 1.4, 0.58],
	"suna_tate": ["guard", 1.3, 0.25], "yoton_yoroi": ["guard", 1.3, 0.25], "tako_bunshin": ["guard", 1.3, 0.25],
	"neko_pounce": ["charge", 1.0, 0.0], "bakeneko_rengeki": ["charge", 1.0, 0.0], "shell_roll": ["charge", 2.2, 0.146], "horn_ram": ["charge", 1.0, 0.0],
	"gokaku_totsugeki": ["charge", 1.0, 0.0], "hane_flight": ["charge", 1.0, 0.0],
	"kyubi_biso": ["tails", 1.2, 0.45], "hachi_ude": ["tails", 1.2, 0.45], "tako_ude": ["tails", 1.2, 0.45], "chakra_kaina": ["tails", 1.2, 0.45],
	"kakogan": ["slam", 1.1, 0.5],
	# 6-10. teknikler (BijuuArtsB, 2026-12-10)
	"suna_sasandan": ["cast", 1.0, 0.36], "suna_shuriken": ["cast", 1.0, 0.36], "sabaku_kyu": ["rear", 1.4, 0.58], "tanuki_neiri": ["guard", 1.3, 0.25], "suna_shigure": ["rear", 1.4, 0.58], "daibyo_sogeki": ["charge", 1.0, 0.0], "nibi_rengokuen": ["rear", 1.4, 0.58], "nezumi_kedama": ["cast", 1.0, 0.36], "hiso": ["charge", 1.0, 0.0], "chodan_koro": ["charge", 1.0, 0.0], "daikaisuidan": ["cast", 1.0, 0.36], "kagenade": ["tails", 1.2, 0.45], "daibakufu": ["breath", 1.6, 0.18], "ko_bunshin": ["cast", 1.0, 0.36], "kakazan": ["rear", 1.4, 0.58], "enen_hoka": ["breath", 1.6, 0.18], "shakugaryugan": ["cast", 1.0, 0.36], "yoken_rengeki": ["charge", 1.0, 0.0], "yoganryu": ["slam", 1.1, 0.5], "tsunoori": ["charge", 1.0, 0.0], "kairiki_muso": ["guard", 1.3, 0.25], "joki_no_yoroi": ["guard", 1.3, 0.25], "fungokyaku": ["charge", 1.0, 0.0],
	"joki_ho": ["breath", 1.6, 0.18], "hiruma": ["breath", 1.6, 0.18], "chirokyu": ["breath", 1.6, 0.18], "mizuame_nabara": ["cast", 1.0, 0.36], "shabondama": ["cast", 1.0, 0.36], "homatsu": ["breath", 1.6, 0.18], "mushikui": ["charge", 1.0, 0.0], "gekito_yokaku": ["charge", 1.0, 0.0], "kokun": ["guard", 1.3, 0.25], "chakra_kyushu": ["breath", 1.6, 0.18], "hane_arashi": ["breath", 1.6, 0.18], "manjigatame": ["breath", 1.6, 0.18], "hachimaki": ["tails", 1.2, 0.45], "sumi_bunshin": ["cast", 1.0, 0.36], "tsuno_tsuki": ["charge", 1.0, 0.0], "hachibi_kaiten": ["tails", 1.2, 0.45], "kokuho": ["roar", 1.2, 0.3], "kyubi_tatsumaki": ["tails", 1.2, 0.45], "fu_kanchi": ["roar", 1.2, 0.3], "kyubi_soga": ["charge", 1.0, 0.0], "biju_rasenshuriken": ["cast", 1.0, 0.36],
}


static func anim(key: String) -> Array:
	return ANIM.get(key, ["cast", 1.0, 0.36])


static func techs(id: String) -> Array:
	return TECHS.get(id, [])


static func tech(id: String, key: String) -> Dictionary:
	for t in techs(id):
		if t["key"] == key:
			return t
	return {}


static func use(user: Node3D, id: String, key: String, ctx: Dictionary) -> void:
	if not is_instance_valid(user):
		return
	var c = ctx.duplicate()
	c["s"] = float(c.get("s", 1.0))
	c["dmg"] = float(c.get("dmg", 40.0))
	if not c.has("from"):
		c["from"] = user.global_position + Vector3.UP * 1.4
	if not c.has("aim"):
		c["aim"] = c["from"] + _fwd(user) * 20.0
	match key:
		"renkudan": _renkudan(user, c)
		"jubi_bijudama": _jubi_bijudama(user, c)
		"tenpenchii": _tenpenchii(user, c)
		"shinju_ne": _shinju_ne(user, c)
		"jubi_gowan": _jubi_gowan(user, c)
		"sabaku_taiso": _sabaku_taiso(user, c)
		"suna_tate": _suna_tate(user, c)
		"neko_pounce": _neko_pounce(user, c)
		"aobi_dama": _aobi_dama(user, c)
		"byoen_hoka": _byoen_hoka(user, c)
		"kaen_breath": _kaen_breath(user, c)
		"sango": _sango(user, c)
		"shell_roll": _shell_roll(user, c)
		"kiri_genjutsu": _kiri_genjutsu(user, c)
		"kakogan": _kakogan(user, c)
		"funkatsu": _funkatsu(user, c)
		"yoton_yoroi": _yoton_yoroi(user, c)
		"futton_boil": _futton_boil(user, c)
		"horn_ram": _horn_ram(user, c)
		"steam_burst": _steam_burst(user, c)
		"fukuso": _fukuso(user, c)
		"slime": _slime(user, c)
		"acid_mist": _acid_mist(user, c)
		"hane_flight": _hane_flight(user, c)
		"rinpun": _rinpun(user, c)
		"mushi_swarm": _mushi_swarm(user, c)
		"sumi": _sumi(user, c)
		"tako_ude": _tako_ude(user, c)
		"tako_bunshin": _tako_bunshin(user, c)
		"chakra_kaina": _chakra_kaina(user, c)
		"biju_hoko": _biju_hoko(user, c)
		"bijudama_rasengan": _bijudama_rasengan(user, c)
		"ryusa_soso": _ryusa_soso(user, c)
		"renkudan_rensha": _renkudan_rensha(user, c)
		"aobi_rinkaku": _aobi_rinkaku(user, c)
		"bakeneko_rengeki": _bakeneko_rengeki(user, c)
		"sango_mori": _sango_mori(user, c)
		"suiro_kyudan": _suiro_kyudan(user, c)
		"kazan_u": _kazan_u(user, c)
		"yoton_funka": _yoton_funka(user, c)
		"futton_mojo": _futton_mojo(user, c)
		"gokaku_totsugeki": _gokaku_totsugeki(user, c)
		"fukuso_arashi": _fukuso_arashi(user, c)
		"nenko_shinshoku": _nenko_shinshoku(user, c)
		"rinpun_kosen": _rinpun_kosen(user, c)
		"mushi_arashi": _mushi_arashi(user, c)
		"sumi_nami": _sumi_nami(user, c)
		"hachi_ude": _hachi_ude(user, c)
		"kyubi_biso": _kyubi_biso(user, c)
		"bijudama_rendan": _bijudama_rendan(user, c)
		_:
			if LazyFx.g("BijuuArtsB").has(key):
				LazyFx.g("BijuuArtsB").use(user, key, c)   # 6-10. teknikler
	var t = tech(id, key)
	if not t.is_empty() and user is Player:
		Combat.popup_text(user.global_position + Vector3.UP * (2.6 + c["s"]), t["name"], MELEE.get(id, MELEE["kurama"])[1].lightened(0.3))


# ================================================================== ortak yardımcılar
## Shukaku'nun Blender'da üretilmiş teknik efektleri (BeastBL.fx): varsa tekniğin görüntüsü onlardan, vuruş kuralları aynı
static func _bl_on(n: String) -> bool:
	return load("res://scripts/actors/beast_bl.gd").fx_has("shukaku", n)


static func _blk(s: float) -> float:
	return load("res://scripts/actors/beast_bl.gd").fx_k("shukaku", s)


static func _blx(n: String, at: Vector3, fwd: Vector3, s: float, mul := 1.0, parent: Node3D = null, loop := false, speed := 1.0, hold := -1, hold_for := 0.0) -> Node3D:
	return load("res://scripts/actors/beast_bl.gd").fx("shukaku", n, at, fwd, s, mul, parent, loop, speed, hold, hold_for)


## Matatabi'nin Blender efektleri (model metresi: kafa tepesi 40.1 m)
static func _mo(n: String) -> bool:
	return load("res://scripts/actors/beast_bl.gd").fx_has("matatabi", n)


static func _mk(s: float) -> float:
	return load("res://scripts/actors/beast_bl.gd").fx_k("matatabi", s)


static func _mx(n: String, at: Vector3, fwd: Vector3, s: float, mul := 1.0, parent: Node3D = null, loop := false, speed := 1.0) -> Node3D:
	return load("res://scripts/actors/beast_bl.gd").fx("matatabi", n, at, fwd, s, mul, parent, loop, speed)


## herhangi bir canavarın Blender efekti (id: canavar)
static func _xo(id: String, n: String) -> bool:
	return load("res://scripts/actors/beast_bl.gd").fx_has(id, n)


static func _xk(id: String, s: float) -> float:
	return load("res://scripts/actors/beast_bl.gd").fx_k(id, s)


static func _xx(id: String, n: String, at: Vector3, fwd: Vector3, s: float, mul := 1.0, parent: Node3D = null, loop := false, speed := 1.0, hold := -1, hold_for := 0.0) -> Node3D:
	return load("res://scripts/actors/beast_bl.gd").fx(id, n, at, fwd, s, mul, parent, loop, speed, hold, hold_for)


## mercanın çarpışması kalır, görüntüsü Blender efektinden gelir
static func _coral_body(at: Vector3, h: float, life: float) -> void:
	var cb: Node3D = _coral(at, h, life, CORAL)
	if cb:
		for mi in cb.find_children("*", "MeshInstance3D", true, false):
			mi.visible = false


## döngülü efekti süresi dolunca kaldır
## Kurama'nın Blender efekti yalnız dev Kurama'nın kendisinde (aynı teknikleri insan boyunda kullanan jinchūriki eski görüntüde kalır)
static func _kb(user: Node3D, n: String) -> bool:
	var b := _bid(user)
	if b == "" and user is Player and user.combat and user.combat.modes and user.combat.modes.cloak and user.combat.modes.cloak.level > 0:
		b = String(user.combat.modes.cloak.beast_id())   # Kyūbi pelerini (tam dönüşüm öncesi) de Kurama'nın kendi efektleriyle
	return b == "kurama" and _xo("kurama", n)


## kullanıcının Blender canavar modeli (canavarın kendisi ya da tam dönüşmüş jinchūriki); yoksa ""
static func _bid(user: Node3D) -> String:
	var rg = user.get("rig")
	if rg != null and is_instance_valid(rg) and rg.get("id") != null:
		var b := String(rg.id)
		return "jubi" if b.begins_with("jubi") else b
	return ""


static func _jb(user: Node3D, n: String) -> bool:
	return _bid(user) == "jubi" and _xo("jubi", n)


## Blender canavarının sağ eli (yoksa null)
static func _rhand(user: Node3D) -> Node3D:
	var rg = user.get("rig")
	if rg != null and is_instance_valid(rg) and rg.get("arms") != null and not rg.arms.is_empty() and rg.arms[0].has("hand"):
		return rg.arms[0]["hand"]
	return null


static func _inv_mat() -> Material:
	var inv := StandardMaterial3D.new()
	inv.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	inv.albedo_color = Color(1, 1, 1, 0)
	return inv


static func _free_after(n: Node, t: float) -> void:
	if n == null:
		return
	var w: WeakRef = weakref(n)
	_tree().create_timer(t).timeout.connect(func():
		var o = w.get_ref()
		if o:
			o.queue_free())


static func _fwd(user: Node3D) -> Vector3:
	if user.has_method("face_dir"):
		return user.face_dir()
	return -user.global_transform.basis.z


static func _flat(v: Vector3) -> Vector3:
	v.y = 0.0
	return v.normalized() if v.length() > 0.001 else Vector3.FORWARD


static func _gp(p: Vector3) -> Vector3:
	return Game.jutsu_floor_at(p)


static func _shake(a: float) -> void:
	if Game.world:
		Game.world.env.add_shake(a)


static func _hit(user: Node3D, pos: Vector3, r: float, info: Dictionary, excl: Array = []) -> Array:
	if not is_instance_valid(user):
		return []
	return Combat.hit_sphere(user, pos, r, info, excl)


## Hasar vermeden, küre içindeki düşman savaşçılar
static func _foes(user: Node3D, pos: Vector3, r: float) -> Array:
	var out = []
	if not is_instance_valid(user):
		return out
	for f in _tree().get_nodes_in_group("fighters"):
		if Combat.hostile(user, f) and not f.is_dead() and Combat.capsule_hit(pos, f, r):
			out.append(f)
	return out


static func _is_giant(f: Node) -> bool:
	# dev canavarlar ve dev çağrılar (küçük çağrılar da hit_test taşır: boyla ayır)
	return f.has_method("hit_test") and (not f is Summon or float(f.height) >= 8.0)


## Kullanıcının görünen boyu (tam dönüşümde canavar modeli, boss'ta dev gövde)
static func _body_h(user: Node3D, c: Dictionary) -> float:
	if c.has("base_h"):
		return float(c["base_h"]) / 0.45
	var h = user.get("height")
	return float(h) if h != null else 1.8


## Çıkış noktası: sürekli tekniklerde (nefes, püskürtme) her an yeniden hesaplanır
static func _live_from(user: Node3D, c: Dictionary, s: float) -> Vector3:
	if c.get("from_fn") is Callable and (c["from_fn"] as Callable).is_valid():
		return c["from_fn"].call()
	if user.get("rig") and is_instance_valid(user.rig):
		return user.rig.mouth_pos()
	return user.global_position + Vector3.UP * 1.5 * minf(s, 3.0) + _fwd(user) * 0.8 * s


## Hareketsiz bırak (gömme, hapsetme, yakalama). Dev canavarlar etkilenmez; oyuncuya daha kısa.
static func _bind(f: Node3D, t: float) -> void:
	if _is_giant(f):
		return
	f.apply_status("bind", t * (0.55 if f is Player else 1.0))


## Kör et: düşman hedefini kaybeder; oyuncunun ekranı bembeyaz/kapkara olur
static func _blind(f: Node3D, t: float, col := Color(1, 1, 0.92, 0.75)) -> void:
	if f is Player:
		_tint(col, minf(t, 2.2))
		f.apply_status("stun", minf(0.7, t * 0.3))
	elif f.has_method("lose_target"):
		f.lose_target(t)
		f.apply_status("stun", t * 0.35)
		Combat.popup_text(f.global_position + Vector3.UP * (f.height + 1.0), "KÖR!", Color(1, 1, 0.7))


static func _tint(col: Color, dur: float) -> void:
	if Game.world == null:
		return
	Game.world.env.flash_tint(col, dur)


## Aşındırma (Saiken asidi, Kokuō buharı): oyuncuda zırh erir, düşmanda süreli eriyen can + yavaşlık
static func _corrode(f: Node3D, dur: float, dps: float, col: Color, label := "AŞINDI!") -> void:
	if f is Player:
		Buffs.add("bijuu_asit", dur, {"armor": 1.35})
		_tint(Color(col.r, col.g, col.b, 0.22), 0.6)
		return
	if _is_giant(f) or f.get_meta("corroding", false):
		return
	f.set_meta("corroding", true)
	f.apply_status("slow", dur * 0.6)
	Combat.popup_text(f.global_position + Vector3.UP * (f.height + 1.0), label, col.lightened(0.3))
	var st = {"t": 0.0}
	var tm = Timer.new()
	tm.wait_time = 0.5
	tm.autostart = true
	f.add_child(tm)
	tm.timeout.connect(func():
		st["t"] += 0.5
		if not is_instance_valid(f) or f.is_dead():
			return
		if not f.get_meta("corroding", false):   # arındı (Kakuzu kalbiyle dirilme / hastanede uyanma): aşınma biter
			tm.queue_free()
			return
		f.hp -= dps * 0.5
		Combat.damage_number(f.global_position + Vector3.UP * f.height, dps * 0.5, col)
		if col.s < 0.15:
			LazyFx.g("BijuKokuoFX").cloud(f.global_position + Vector3.UP * f.height * 0.6, 0.4, 0.5, 0.8)
		else:
			LazyFx.g("BijuSaikenFX").fizz(f.global_position + Vector3.UP * f.height * 0.6, col)
		if f.hp <= 0.0 and f.has_method("die"):
			f.hp = 0.0
			f.die({})
		if st["t"] >= dur:
			f.set_meta("corroding", false)
			tm.queue_free())


## Süreli zemin/alan: her `every` saniyede fn(node, geçen) çağırır, `dur` sonunda kendini siler
static func _ticker(pos: Vector3, dur: float, every: float, fn: Callable) -> Node3D:
	var n = Node3D.new()
	_scene().add_child(n)
	n.global_position = pos
	_fields += 1
	n.tree_exited.connect(func(): _fields = maxi(0, _fields - 1))
	var st = {"t": 0.0}
	var tm = Timer.new()
	tm.wait_time = every
	tm.autostart = true
	n.add_child(tm)
	tm.timeout.connect(func():
		st["t"] += every
		fn.call(n, st["t"])
		if st["t"] >= dur:
			n.queue_free())
	return n


## Sis / buhar hacmi: yarı saydam kubbe (içinden de görünür) + kenarında dönen bulutlar; yavaşça belirir ve söner
static func _fog(center: Vector3, R: float, col: Color, alpha: float, dur: float) -> void:
	var m = StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, 0.0)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var dome = _mi(_sph(0.5, 24, 12), m)
	_scene().add_child(dome)
	dome.global_position = center
	dome.scale = Vector3(R * 2.0, R * 0.9, R * 2.0)
	var tw = dome.create_tween()
	tw.tween_property(m, "albedo_color:a", alpha, 0.6)
	tw.tween_interval(maxf(0.1, dur - 1.4))
	tw.tween_property(m, "albedo_color:a", 0.0, 0.8)
	tw.tween_callback(dome.queue_free)


static func _fade_free(n: Node3D, after: float, sink := true) -> void:
	var tw = n.create_tween()
	tw.tween_interval(after)
	if sink:
		tw.tween_property(n, "scale", Vector3(n.scale.x, 0.02, n.scale.z), 0.6).set_ease(Tween.EASE_IN)
	else:
		tw.tween_property(n, "scale", Vector3.ONE * 0.01, 0.4)
	tw.tween_callback(n.queue_free)


static func _mi(mesh: Mesh, mat: Material) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func _scene() -> Node:
	return (Engine.get_main_loop() as SceneTree).current_scene


static func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


static func _sph(r := 0.5, seg := 24, rings := 12) -> SphereMesh:
	var key = "sph_%.2f_%d_%d" % [r, seg, rings]
	if not _mats.has(key):
		var sm = SphereMesh.new()
		sm.radius = r
		sm.height = r * 2.0
		sm.radial_segments = seg
		sm.rings = rings
		_mats[key] = sm
	return _mats[key]


static var _mats := {}
static func _toon(col: Color) -> Material:
	var k = "t%s" % col
	if not _mats.has(k):
		_mats[k] = Props.toon_color(col)
	return _mats[k]


## Yarı saydam parlak yüzey (sümük, mercan kristali, kubbe, mürekkep)
static func _glass(col: Color, alpha: float, emit := 0.0) -> StandardMaterial3D:
	var k = "g%s%.2f%.2f" % [col, alpha, emit]
	if not _mats.has(k):
		var m = StandardMaterial3D.new()
		m.albedo_color = Color(col.r, col.g, col.b, alpha)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.15
		m.metallic_specular = 0.9
		m.rim_enabled = true
		m.rim = 0.6
		if emit > 0.0:
			m.emission_enabled = true
			m.emission = col
			m.emission_energy_multiplier = emit
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mats[k] = m
	return _mats[k]


static func _cone(r0: float, r1: float, h: float, seg := 7) -> CylinderMesh:
	var k = "cone%.2f%.2f%.2f%d" % [r0, r1, h, seg]
	if not _mats.has(k):
		var cm = CylinderMesh.new()
		cm.bottom_radius = r0; cm.top_radius = r1; cm.height = h; cm.radial_segments = seg; cm.rings = 1
		_mats[k] = cm
	return _mats[k]


## Sürekli akış konisi (nefes / püskürtme): ağızdan hedefe uzanan, akan malzemeli koni; her tikte yeniden yönlenir
static func _stream(mat: Material, r_end: float) -> MeshInstance3D:
	var cm = CylinderMesh.new()
	cm.top_radius = 0.12
	cm.bottom_radius = 1.0
	cm.height = 1.0
	cm.radial_segments = 14
	cm.rings = 3
	cm.cap_top = false
	cm.cap_bottom = false
	var mi = _mi(cm, mat)
	_scene().add_child(mi)
	mi.set_meta("r_end", r_end)
	return mi


static func _aim_stream(mi: MeshInstance3D, from: Vector3, dir: Vector3, length: float, k: float) -> void:
	if not is_instance_valid(mi):
		return
	var mid = from + dir * length * 0.5
	var up = Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT
	# silindirin Y ekseni akış yönü: tepe (ince) ağızda, taban (geniş) uzakta
	var b = Basis.looking_at(dir, up) * Basis(Vector3.RIGHT, PI * 0.5)
	var r = float(mi.get_meta("r_end")) * k
	mi.global_transform = Transform3D(b.orthonormalized(), mid)
	mi.scale = Vector3(r, length, r)
	mi.rotate_object_local(Vector3.UP, k * 9.0)


## Projeksiyon mermisi (görsel düğüm verilir)
static func _shot(user: Node3D, from: Vector3, vel: Vector3, r: float, info: Dictionary, visual: Node3D, on_hit: Callable, grav := 0.0, life := 4.0) -> Projectile:
	var pr = Projectile.new()
	pr.shooter = user
	pr.vel = vel
	pr.radius = r
	pr.life = life
	pr.gravity = grav
	pr.info = info
	if visual:
		pr.add_child(visual)
	pr.on_hit = on_hit
	_scene().add_child(pr)
	pr.global_position = from
	return pr


## Kullanıcıyı bir noktaya taşı (sıçrayış/hücum/yuvarlanma): yol boyu on_step(k, pos), sonda on_done(pos)
class Mover extends Node:
	var user: Node3D
	var a := Vector3.ZERO
	var b := Vector3.ZERO
	var dur := 0.5
	var arc := 0.0
	var t := 0.0
	var on_step := Callable()
	var on_done := Callable()

	func _physics_process(dt: float) -> void:
		if not is_instance_valid(user) or user.is_dead():
			queue_free()
			return
		t += dt
		var k = clampf(t / dur, 0.0, 1.0)
		var p = a.lerp(b, k) + Vector3.UP * arc * 4.0 * k * (1.0 - k)
		p.y = maxf(p.y, Game.jutsu_floor_at(p).y)
		if user is CharacterBody3D and user.collision_mask != 0:
			var col = user.move_and_collide(p - user.global_position)
			user.velocity = Vector3.ZERO
			if col and arc <= 0.0 and k > 0.15:
				k = 1.0   # duvara çarptı: hücum burada biter
		else:
			user.global_position = p
		if on_step.is_valid():
			on_step.call(k, user.global_position)
		if k >= 1.0:
			if on_done.is_valid():
				on_done.call(user.global_position)
			queue_free()


static func _move(user: Node3D, to: Vector3, dur: float, arc: float, on_step := Callable(), on_done := Callable()) -> void:
	var m = Mover.new()
	m.user = user
	m.a = user.global_position
	m.b = to
	m.dur = dur
	m.arc = arc
	m.on_step = on_step
	m.on_done = on_done
	_scene().add_child(m)
	if user is Player:
		user.input_locked = maxf(user.input_locked, dur)


## Uzanan dokunaç / chakra kolu: uca doğru incelen boğumlu kol hedefe uzanır, yakalarsa geri çeker, sonra bırakır
class Reach extends Node3D:
	var user: Node3D
	var base_fn := Callable()
	var tip_to := Vector3.ZERO
	var target: Node3D = null
	var n := 14
	var radius := 0.4
	var mat: Material
	var segs: Array = []
	var t := 0.0
	var out_t := 0.32
	var hold_t := 0.2
	var back_t := 0.45
	var reached := false
	var grabbed: Node3D = null
	var on_reach := Callable()   # func(tip: Vector3) -> Node3D (yakalanan ya da null)
	var on_back := Callable()    # func(grabbed: Node3D)
	var claws := 0
	var claw_mat: Material
	var tipnode: Node3D
	var wiggle := 1.0

	func _ready() -> void:
		for i in n:
			var mi = BijuuArts._mi(BijuuArts._sph(0.5, 14, 7), mat)
			add_child(mi)
			segs.append(mi)
		tipnode = Node3D.new()
		add_child(tipnode)
		for k in claws:
			var cl = BijuuArts._mi(BijuuArts._cone(0.5, 0.02, 1.0, 6), claw_mat if claw_mat else mat)
			var a = (float(k) - (claws - 1) * 0.5) * 0.45
			cl.rotation = Vector3(-PI * 0.5 + 0.35, a, 0)
			cl.position = Vector3(sin(a), 0, -0.6) * radius
			cl.scale = Vector3(radius * 0.45, radius * 2.2, radius * 0.45)
			tipnode.add_child(cl)

	func _goal() -> Vector3:
		if target and is_instance_valid(target) and not target.is_dead():
			return target.global_position + Vector3.UP * float(target.height) * 0.5
		return tip_to

	func _process(dt: float) -> void:
		if not is_instance_valid(user) or t > out_t + hold_t + back_t + 1.5:   # süre sınırı: bir geri çağrı hata verse de kol sahnede donup kalmaz
			queue_free()
			return
		t += dt
		var base: Vector3 = base_fn.call()
		var goal = _goal()
		var e := 0.0
		if t < out_t:
			e = ease(t / out_t, 0.4)
		elif t < out_t + hold_t:
			e = 1.0
			if not reached:
				reached = true
				if on_reach.is_valid():
					grabbed = on_reach.call(goal)
		elif t < out_t + hold_t + back_t:
			e = 1.0 - ease((t - out_t - hold_t) / back_t, 1.8)
		else:
			# önce silin: çarpma geri çağrısı hata verirse queue_free'ye hiç varılmıyor, kol her karede aynı yerde donup ekranda
			# kalıyordu (Kage zirvesi yolunda dev sarı chakra eli, 2026-12-06)
			queue_free()
			if on_back.is_valid():
				on_back.call(grabbed if is_instance_valid(grabbed) else null)   # yakalanan yok olduysa (öldü/silindi) serbest bırakılmış nesne geçmesin
			return
		var tip = base.lerp(goal, e)
		if grabbed and is_instance_valid(grabbed) and t >= out_t + hold_t and not BijuuArts._is_giant(grabbed):
			grabbed.global_position = tip - Vector3.UP * float(grabbed.height) * 0.5
			if grabbed is CharacterBody3D:
				grabbed.velocity = Vector3.ZERO
		var dist = base.distance_to(tip)
		var mid = base.lerp(tip, 0.5) + Vector3.UP * dist * 0.22
		var side = (tip - base).cross(Vector3.UP).normalized()
		var prev = base
		for i in n:
			var k = float(i + 1) / n
			var p = base.lerp(mid, k).lerp(mid.lerp(tip, k), k)
			p += side * sin(t * 9.0 + k * 7.0) * wiggle * radius * 1.5 * sin(k * PI)
			var seg: MeshInstance3D = segs[i]
			seg.global_position = (prev + p) * 0.5
			var L = maxf(prev.distance_to(p) * 1.35, radius * 0.6)
			var r = radius * lerpf(1.0, 0.55, k)
			if prev.distance_to(p) > 0.01:
				seg.global_basis = Basis.looking_at((p - prev).normalized(), Vector3.UP if absf((p - prev).normalized().y) < 0.95 else Vector3.RIGHT)
			seg.scale = Vector3(r * 2.0, r * 2.0, L)
			prev = p
		tipnode.global_position = prev
		if base.distance_to(prev) > 0.1:
			tipnode.look_at(prev + (prev - base).normalized(), Vector3.UP)


static func _reach(user: Node3D, base_fn: Callable, target: Node3D, tip_to: Vector3, radius: float, mat: Material, on_reach: Callable, on_back: Callable, claws := 0, claw_mat: Material = null) -> Reach:
	var r = Reach.new()
	r.user = user
	r.base_fn = base_fn
	r.target = target
	r.tip_to = tip_to
	r.radius = radius
	r.mat = mat
	r.on_reach = on_reach
	r.on_back = on_back
	r.claws = claws
	r.claw_mat = claw_mat
	var d = (base_fn.call() as Vector3).distance_to(tip_to if target == null else target.global_position)
	r.out_t = clampf(d / 90.0, 0.2, 0.55)
	_scene().add_child(r)
	return r


## Nişan yönündeki en yakın düşman (yoksa null)
static func _pick(user: Node3D, c: Dictionary, rng: float) -> Node3D:
	var tg0 = c.get("tgt")
	if is_instance_valid(tg0) and tg0 is Node3D and not tg0.is_dead():   # silinmiş hedefte "is" hata veriyordu
		if (c["tgt"] as Node3D).global_position.distance_to(user.global_position) < rng * 1.3:
			return c["tgt"]
	var dir = _flat(c["aim"] - user.global_position)
	return Combat.nearest_enemy(user, rng, dir, 0.55)


# ================================================================== SHUKAKU — kum ve rüzgar
static func _renkudan(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var from: Vector3 = c["from"]
	var dir = (c["aim"] - from).normalized()
	var pre := "renkudan_rensha_" if bool(c.get("rensha", false)) else "renkudan_"
	var bl := _bl_on(pre + "bullet")
	if bl:
		_blx(pre + "muzzle", from, dir, s)
	else:
		LazyFx.g("BijuShukakuFX").air_launch(from, dir, s)
	Sfx.play("wind", from, 0.6)
	var vis = null if bl else LazyFx.g("BijuShukakuFX").air_bullet(1.4 * s)
	var st = {"r": 0.0}
	var dmg: float = c["dmg"]
	var info = {"dmg": dmg, "element": "fuuton", "knock": 30.0, "launch": 7.0, "kind": "heavy", "hitstop": 0.08}
	var boom = func(pos: Vector3, _t: Node3D) -> void:
		if bl:
			_blx(pre + "impact", pos, dir, s)
		else:
			LazyFx.g("BijuShukakuFX").air_boom(pos, s)
		# patlama doğrudan vurulanı ikinci kez vurmaz (eskiden mermi + patlama aynı hedefe x1.6)
		var ex = st["pr"].hit_list if st.has("pr") and is_instance_valid(st["pr"]) else []
		_hit(user, pos, 6.0 * s, {"dmg": dmg * 0.5, "element": "fuuton", "knock": 42.0, "launch": 10.0, "kind": "heavy"}, ex)
		Sfx.play("boom", pos, 0.8)
		_shake(0.5 + s * 0.1)
	var pr = _shot(user, from + dir * s, dir * 75.0, 0.7 * s, info, vis, boom)
	st["pr"] = pr
	if bl:
		_blx(pre + "bullet", from, dir, s, 1.0 if pre == "renkudan_rensha_" else 0.6, pr, true)   # mermi kendi gövdesiyle (dönen hava/kum burgusu)
		return
	# arkasında hava basıncı halkaları
	pr.on_tick = func(p: Projectile, dt: float) -> void:
		st["r"] += dt
		if st["r"] > 0.07:
			st["r"] = 0.0
			LazyFx.g("BijuShukakuFX").air_wake(p.global_position, p.vel.normalized(), s)


static func _sabaku_taiso(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var o = _gp(user.global_position)
	var dir = _flat(c["aim"] - o)
	var L = 26.0 * s
	var W = 4.5 * s
	var n = 14
	var hitlist: Array = [user]
	var dmg: float = c["dmg"]
	var mat = _toon(SAND)
	Sfx.play("earth", o, 0.6)
	var bl := _bl_on("sabaku_taiso_wave")
	var wk := 1.0
	if bl:
		# kum dalgası duvarı: boyu ve akışı vuruş şeridine uydurulur (dalga önü yerel 8 + 150 m, 2.5 sn)
		var kk := _blk(s)
		wk = (L + 2.0 * s) / (158.0 * kk)
		var wv = _blx("sabaku_taiso_wave", o, dir, s, wk)
		if wv:
			wv.basis.x *= clampf(W * 2.2 / (110.0 * kk * wk), 0.35, 1.0)
	for i in n:
		var t_i: float = 0.05 * i
		if bl:
			t_i = maxf(0.0, ((2.0 * s + L * float(i) / n) / (_blk(s) * wk) - 8.0) / 150.0 * 2.5)
		_tree().create_timer(t_i).timeout.connect(func():
			if not is_instance_valid(user):
				return
			var p = _gp(o + dir * (2.0 * s + L * float(i) / n))
			var side = dir.cross(Vector3.UP)
			for k in (0 if bl else 3):
				var m = _mi(_sph(0.5, 12, 6), mat)
				_scene().add_child(m)
				m.global_position = p + side * (k - 1) * W * 0.5 + Vector3.DOWN * s
				m.scale = Vector3(W * 0.7, 0.1, W * 0.6)
				m.rotation = Vector3(0, 0, 0)
				m.look_at(m.global_position + dir, Vector3.UP)
				m.rotate_object_local(Vector3.RIGHT, -0.45)   # dalga öne kıvrılır
				var tw = m.create_tween()
				tw.tween_property(m, "scale", Vector3(W * 0.75, 5.0 * s * randf_range(0.85, 1.2), W * 0.65), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				tw.tween_property(m, "scale", Vector3(W * 0.85, 1.4 * s, W * 0.75), 0.5)
				_fade_free(m, 3.5)
			if not bl:
				LazyFx.g("BijuShukakuFX").wave_spray(p + Vector3.UP * 2.0 * s, W, s, dir)
			var hits = _hit(user, p + Vector3.UP * s, W, {"dmg": dmg / 3.0, "element": "doton", "knock": 4.0, "kind": "light"}, hitlist)
			for f in hits:
				hitlist.append(f)
				_sand_coffin(f, 2.6, hitlist.size() <= 2))
	_shake(0.4 + 0.1 * s)


## Kum tabutu: hedefi saran kum kabuğu, bağlı kaldığı süre kadar durur sonra dağılır
static func _sand_coffin(f: Node3D, t: float, label := true) -> void:
	_bind(f, t)
	if _is_giant(f):
		return
	var m = _mi(_sph(0.5, 14, 7), _toon(SAND.darkened(0.05)))
	f.add_child(m)
	m.position = Vector3.UP * float(f.height) * 0.4
	m.scale = Vector3(1.2, 0.05, 1.2) * float(f.height)
	var tw = m.create_tween()
	tw.tween_property(m, "scale", Vector3(0.75, 0.95, 0.75) * float(f.height), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(t * (0.55 if f is Player else 1.0))
	tw.tween_callback(func():
		if is_instance_valid(m):
			LazyFx.g("BijuShukakuFX").sand_fall(m.global_position, 1.0)
			m.queue_free())
	if label:
		Combat.popup_text(f.global_position + Vector3.UP * (float(f.height) + 1.0), "KUMA GÖMÜLDÜ!", SAND)


static func _suna_tate(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var r = maxf(2.4 * s, _body_h(user, c) * 0.55) if (c.has("base_h") or _is_giant(user)) else 2.4 * s
	var dur = 7.0
	var dome = _mi(_sph(0.5, 24, 12), _glass(SAND, 0.32, 0.15))
	var root = Node3D.new()
	_scene().add_child(root)
	root.add_child(dome)
	dome.scale = Vector3.ONE * 0.1
	var tw = dome.create_tween()
	tw.tween_property(dome, "scale", Vector3(r * 2.0, r * 1.7, r * 2.0), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _bl_on("suna_tate"):
		# eğri kum duvarı yükselir, süre boyunca durur, sonunda tepeden dökülerek çöker
		dome.visible = false
		root.global_position = user.global_position + Vector3.UP * r * 0.55
		var wall = _blx("suna_tate", root.global_position, _fwd(user), s, r / (27.0 * _blk(s)), root, false, 1.0, 30, maxf(0.0, dur - 1.7))
		if wall:
			wall.position = Vector3.DOWN * r * 0.55
	else:
		LazyFx.g("BijuShukakuFX").dome_grains(root, r)
	if user is Player:
		Buffs.add("suna_tate", dur, {"armor": 0.5})
	Sfx.play("earth", user.global_position, 0.9)
	var st = {"spin": 0.0}
	var n = _ticker(user.global_position, dur, 0.05, func(_n: Node3D, el: float) -> void:
		if not is_instance_valid(user) or user.is_dead() or not is_instance_valid(root):
			return
		var cpos = user.global_position + Vector3.UP * r * 0.55
		root.global_position = cpos
		st["spin"] += 0.08
		dome.rotation.y = st["spin"]
		# gelen düşman mermilerini kum yutar
		for pr in _tree().get_nodes_in_group("projectiles"):
			if pr is Projectile and not pr.dead and pr.shooter != user and is_instance_valid(pr.shooter) and Combat.hostile(user, pr.shooter):
				if pr.global_position.distance_to(cpos) < r * 1.05:
					LazyFx.g("BijuShukakuFX").sand_fall(pr.global_position, s, 10)
					Sfx.play("block", pr.global_position, 0.7)
					pr.queue_free()
		if el >= dur - 0.1:
			root.queue_free())
	n.tree_exited.connect(func():
		if is_instance_valid(root):
			root.queue_free())


# ================================================================== MATATABI — mavi alev kedisi
const BLUE := Color(0.3, 0.5, 1.0)


static func _claw_marks(pos: Vector3, dir: Vector3, s: float, preset := "blue") -> void:
	if preset == "blue":
		LazyFx.g("BijuMatatabiFX").claw_marks(pos, dir, s)
	else:
		LazyFx.g("BijuKuramaFX").claw_marks(pos, dir, s, Color(1.0, 0.45, 0.1))


static func _neko_pounce(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var tgt = _pick(user, c, 30.0 * s)
	var to: Vector3 = tgt.global_position if tgt else c["aim"]
	var d = _flat(to - user.global_position)
	var dist = minf(user.global_position.distance_to(to), 28.0 * s)
	var end = _gp(user.global_position + d * maxf(dist - 1.2 * s, 2.0))
	var dmg: float = c["dmg"]
	Sfx.play("whoosh", user.global_position, 0.7)
	var st = {"r": 0.0}
	var bl := _mo("neko_pounce")
	var step = func(_k: float, p: Vector3) -> void:
		st["r"] += 1
		if not bl and int(st["r"]) % 2 == 0:
			LazyFx.g("BijuMatatabiFX").wisp(p + Vector3.UP * s, s)
	var land = func(p: Vector3) -> void:
		if bl:
			# üç pençe yarığı + konma halkası (yarık 22 m model) vuruş alanına uydurulur
			_mx("neko_pounce", _gp(p), d, s, 6.0 * s / (22.0 * _mk(s)))
		else:
			_claw_marks(p + d * 1.5 * s + Vector3.UP * 1.2 * s, d, s)
		_hit(user, p + d * 1.8 * s + Vector3.UP * s, 3.8 * s, {"dmg": dmg, "element": "katon", "burn": 3.0, "knock": 16.0, "launch": 5.0, "kind": "heavy", "dir": d, "hitstop": 0.07})
		if not bl:
			LazyFx.g("BijuMatatabiFX").land_ring(p, s)
		Sfx.play("hit_heavy", p, 0.9)
		_shake(0.35)
	_move(user, end, 0.5, 5.0 * s, step, land)


## Yerde uzun süre yanan mavi alev öbeği
static func _blue_patch(user: Node3D, pos: Vector3, s: float, dps: float, dur := 6.0, preset := "blue") -> void:
	if _fields >= MAX_FIELDS:
		return
	var gp = _gp(pos)
	var col = BLUE if preset == "blue" else Color(1.0, 0.45, 0.1)
	if preset == "blue" and _mo("aobi_dama_burn"):
		_free_after(_mx("aobi_dama_burn", gp, Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU), s, 2.6 * s / (6.0 * _mk(s)), null, true), dur)
	else:
		LazyFx.g("BijuMatatabiFX").burn_patch(gp, s, dur)
	_ticker(gp, dur, 0.5, func(_n: Node3D, _e: float) -> void:
		_hit(user, gp + Vector3.UP * s, 2.4 * s, {"dmg": dps * 0.5, "element": "katon", "burn": 2.0, "knock": 0.0, "kind": "light"}))


static func _aobi_dama(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var from: Vector3 = c["from"]
	var aim: Vector3 = c["aim"]
	var dmg: float = c["dmg"]
	Sfx.play("fire", from, 0.8)
	for i in 5:
		_tree().create_timer(0.09 * i).timeout.connect(func():
			if not is_instance_valid(user):
				return
			var side = _flat(aim - from).cross(Vector3.UP)
			var tg = aim + side * (i - 2) * 3.0 * s + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * s
			var tt = clampf(from.distance_to(tg) / 45.0, 0.45, 1.4)
			var g = 22.0
			var vel = (tg - from) / tt + Vector3.UP * g * tt * 0.5
			var bl := _mo("aobi_dama_ball")
			var oh = func(pos: Vector3, _t: Node3D) -> void:
				if not bl:
					LazyFx.g("BijuMatatabiFX").pop(pos, s)
				_blue_patch(user, pos, s, dmg * 0.12)
			var pr = _shot(user, from, vel, 0.7 * s, {"dmg": dmg * 0.45, "element": "katon", "burn": 3.0, "knock": 10.0, "launch": 3.0, "kind": "heavy"}, null if bl else LazyFx.g("BijuMatatabiFX").fireball(0.8 * s), oh, g, 3.0)
			if bl and pr:
				_mx("aobi_dama_ball", pr.global_position, vel.normalized(), s, 0.9 * s / (2.6 * _mk(s)), pr, true))


## Byōen Hōka (kanon: Yugito, Matatabi'ye tam dönüşmüşken): dev canavarın ağzından tek, dev ateş topu; Gōkakyū'nün ateş topu
## dili (sarmal gövde + akan taç) ve Storm patlaması; binayı yıkacak güçte. Oyuncu ve düşman jinchūriki aynı yoldan kullanır.
static func _byoen_hoka(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var from: Vector3 = c["from"]
	var aim: Vector3 = c["aim"]
	var dmg: float = c["dmg"]
	var R = 2.6 * s
	var dir = (aim - from).normalized()
	Sfx.play("roar", from, 1.0)
	Sfx.play("fire", from, 0.6)
	var host = user.get_tree().current_scene
	if _mo("byoen_hoka_ball"):
		# kendi ateş topu (r 9 m model) ve binayı eriten patlama (kubbe R 26 m model)
		var oh2 = func(pos: Vector3, _t: Node3D) -> void:
			_mx("byoen_hoka_impact", _gp(pos), dir, s, R * 1.6 / (26.0 * _mk(s)))
			WorldDamage.impact(pos, R * 1.6, {"dmg": dmg, "element": "katon", "kind": "heavy"})
			if Game.world:
				Game.world.env.add_shake(0.9)
		var pr2 = _shot(user, from + dir * R * 1.2, dir * 26.0 * maxf(0.6, sqrt(s)), R * 0.8, {"dmg": dmg * 1.1, "element": "katon", "burn": 3.0, "knock": 16.0, "launch": 6.0, "kind": "heavy"}, null, oh2, 0.0, 3.5)
		if pr2:
			_mx("byoen_hoka_ball", pr2.global_position, dir, s, R / (9.0 * _mk(s)), pr2, true)
		return
	LazyFx.g("KatonLib").flash_ball(user.get_tree().current_scene, from + dir * R, R * 1.2, LazyFx.g("KatonLib").PAL_FIRE)
	var ball = LazyFx.g("KatonLib").fireball_node(R, LazyFx.g("KatonLib").PAL_FIRE, 1.0)
	var oh = func(pos: Vector3, _t: Node3D) -> void:
		LazyFx.g("KatonLib").fireball_impact(host, pos, R * 1.2, LazyFx.g("KatonLib").PAL_FIRE)
		LazyFx.g("KatonLib").scorch(host, LazyFx.g("KatonLib").floor_at(pos), R * 2.2, 8.0)
		WorldDamage.impact(pos, R * 1.6, {"dmg": dmg, "element": "katon", "kind": "heavy"})
		if Game.world:
			Game.world.env.add_shake(0.9)
	var pr = _shot(user, from + dir * R * 1.2, dir * 26.0 * maxf(0.6, sqrt(s)), R * 0.8, {"dmg": dmg * 1.1, "element": "katon", "burn": 3.0, "knock": 16.0, "launch": 6.0, "kind": "heavy"}, ball, oh, 0.0, 3.5)
	var tst = {}
	if pr:
		var old_tick = pr.on_tick
		pr.on_tick = func(pp: Projectile, dt: float) -> void:
			if old_tick.is_valid():
				old_tick.call(pp, dt)
			LazyFx.g("KatonLib").fireball_tick(host, ball, pp.global_position, pp.vel, R, tst, dt, LazyFx.g("KatonLib").PAL_FIRE)


static func _kaen_breath(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var dmg: float = c["dmg"]
	var dur = 1.6
	var aim: Vector3 = c["aim"]
	var fixed_from: Vector3 = c["from"]
	Sfx.play("fire", fixed_from, 0.6)
	if user is Player:
		user.input_locked = maxf(user.input_locked, dur)
	var hitc = {"n": 0}
	var bl := _mo("kaen_breath")
	# kendi alev akışı (60 m koni model): 17 s boyuna uydurulur, her karede ağız ve hedef yönüne oturur
	var kk := 17.0 * s / 60.0 if bl else 0.0
	var fl = _mx("kaen_breath", fixed_from, (aim - fixed_from).normalized(), s, kk / _mk(s), null, true) if bl else null
	var jet = null if bl else _stream(LazyFx.g("BijuMatatabiFX").breath_mat(), 3.2 * s)
	var tk = _ticker(fixed_from, dur, 0.04, func(_n: Node3D, el: float) -> void:
		if not is_instance_valid(user):
			return
		var from = _live_from(user, c, s)
		var dir = (aim - from).normalized()
		if bl:
			if is_instance_valid(fl):
				var up := Vector3.UP if absf(dir.y) < 0.95 else Vector3.FORWARD
				fl.global_transform = Transform3D(Basis.looking_at(dir, up).scaled(Vector3.ONE * kk * minf(1.0, 0.3 + el / 0.25)), from)
		else:
			_aim_stream(jet, from + dir * 0.6 * s, dir, 17.0 * s * minf(1.0, el / 0.2), clampf(minf(el / 0.15, (dur - el) / 0.2), 0.05, 1.0))
		if int(el / 0.04) % 2 == 1:
			return
		if not bl:
			LazyFx.g("BijuMatatabiFX").breath_tongues(from + dir * 6.0 * s, dir, s)
		hitc["n"] += 1
		if int(hitc["n"]) % 2 == 0:
			for k in 3:
				var dd = (4.0 + k * 6.0) * s
				_hit(user, from + dir * dd, (1.5 + k * 1.0) * s, {"dmg": dmg * 0.06, "element": "katon", "burn": 3.0, "knock": 2.0, "kind": "light"}))
	tk.tree_exited.connect(func():
		if is_instance_valid(jet):
			jet.queue_free()
		if is_instance_valid(fl):
			fl.queue_free())


# ================================================================== ISOBU — mercan ve su
const CORAL := Color(1.0, 0.55, 0.55)
const CORAL2 := Color(0.45, 0.85, 0.8)


## Mercan dalı: üç kollu sivri mercan + çarpıştırıcı (yol keser)
static func _coral(at: Vector3, h: float, life: float, col: Color) -> Node3D:
	var root = StaticBody3D.new()
	root.collision_layer = 1
	_scene().add_child(root)
	root.global_position = at
	var mat = _toon(col)
	var trunk = _mi(_cone(0.45, 0.12, 1.0, 7), mat)
	trunk.position = Vector3.UP * 0.5
	var arm = Node3D.new()
	arm.add_child(trunk)
	for k in 3:
		var br = _mi(_cone(0.22, 0.03, 0.7, 6), mat)
		var a = k * TAU / 3.0 + randf()
		br.position = Vector3(cos(a) * 0.18, 0.45 + k * 0.15, sin(a) * 0.18)
		br.rotation = Vector3(sin(a) * 0.8, 0, -cos(a) * 0.8)
		arm.add_child(br)
	var tip = _mi(_sph(0.5, 8, 4), _glass(CORAL2.lightened(0.3), 0.85, 0.4))
	tip.position = Vector3.UP * 1.0
	tip.scale = Vector3.ONE * 0.22
	arm.add_child(tip)
	root.add_child(arm)
	var cs = CollisionShape3D.new()
	var sh = CylinderShape3D.new()
	sh.radius = 0.35 * h * 0.5
	sh.height = h
	cs.shape = sh
	cs.position = Vector3.UP * h * 0.5
	root.add_child(cs)
	arm.scale = Vector3(h * 0.5, 0.05, h * 0.5)
	arm.rotation = Vector3(randf_range(-0.2, 0.2), randf() * TAU, randf_range(-0.2, 0.2))
	var tw = arm.create_tween()
	tw.tween_property(arm, "scale", Vector3(h * 0.5, h, h * 0.5), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(life)
	tw.tween_property(arm, "scale", Vector3(h * 0.5, 0.02, h * 0.5), 0.5)
	tw.tween_callback(root.queue_free)
	return root


static func _sango(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var tgt = _pick(user, c, 45.0 * s)
	var center = _gp(tgt.global_position if tgt else c["aim"])
	var R = 6.5 * s
	var dmg: float = c["dmg"]
	Sfx.play("earth", center, 1.2)
	var bl := _xo("isobu", "sango")
	if bl:
		# ön ayaklardan hedefe mercan dizisi + kafes (model: kafes 120 m önde, r 12 m)
		var o0: Vector3 = _gp(user.global_position)
		var dd: Vector3 = _flat(center - o0)
		var dist: float = Vector2(center.x - o0.x, center.z - o0.z).length()
		_xx("isobu", "sango", o0, dd, s, clampf(dist / (120.0 * _xk("isobu", s)), 0.3, 2.0))
		for i in 8:
			var a3 = TAU * i / 8.0
			_later(0.6, user, func():
				_coral_body(_gp(center + Vector3(cos(a3), 0, sin(a3)) * R * 0.8), 3.0 * s, 6.5))
	for i in (0 if bl else 12):
		_tree().create_timer(0.03 * i).timeout.connect(func():
			var a = randf() * TAU
			var rr = R * sqrt(randf())
			var p = _gp(center + Vector3(cos(a), 0, sin(a)) * rr)
			_coral(p + Vector3.DOWN * 0.3 * s, randf_range(2.2, 4.2) * s, 8.0, CORAL if i % 3 else CORAL2))
	if not bl:
		LazyFx.g("BijuIsobuFX").sango_burst(center + Vector3.UP * s, R, s)
	var hits = _hit(user, center + Vector3.UP * s, R, {"dmg": dmg * 0.75, "element": "suiton", "knock": 3.0, "launch": 6.0, "kind": "heavy"})
	for f in hits:
		_bind(f, 3.0)
		if not _is_giant(f) and not bl:
			for k in 5:
				var a2 = k * TAU / 5.0
				var cr = _mi(_cone(0.25, 0.02, 1.0, 6), _glass(CORAL2.lightened(0.2), 0.9, 0.5))
				f.add_child(cr)
				cr.position = Vector3(cos(a2) * 0.45, float(f.height) * 0.45, sin(a2) * 0.45)
				cr.rotation = Vector3(sin(a2) * 0.5, 0, -cos(a2) * 0.5)
				cr.scale = Vector3(1, float(f.height) * 0.9, 1)
				_fade_free(cr, 2.8, false)
			Combat.popup_text(f.global_position + Vector3.UP * (float(f.height) + 1.0), "MERCANA HAPSOLDU!", CORAL2)


static func _shell_roll(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var d = _flat(c["aim"] - user.global_position)
	var end = _gp(user.global_position + d * 30.0 * s)
	var dmg: float = c["dmg"]
	# tam dönüşümde (ya da dev canavarın kendisinde) gövde modeli gizlenir, kabuk topu gövde boyunda olur
	var rig: Node3D = null
	if user is Player:
		var cl = user.combat.modes.cloak
		if cl != null and cl.level == 6 and is_instance_valid(cl.rig):
			rig = cl.rig
	elif "rig" in user and is_instance_valid(user.rig):
		rig = user.rig
	var R = 1.3 * s
	# Blender modeli kendi yuvarlanma hareketini oynar: gövde gizlenmez, çevresine su girdabı
	var blr: bool = rig != null and rig.get("bl_ap") != null and _xo("isobu", "shell_roll_spin")
	var spin: Node3D = null
	if blr:
		# girdap kabuğun ortasında (kalça yüksekliği), gövdeyle dönmez
		spin = _xx("isobu", "shell_roll_spin", _gp(user.global_position), d, s, 1.0, user, true)
		if spin != null and rig.get("hips") != null and is_instance_valid(rig.hips):
			spin.global_position = Vector3(user.global_position.x, rig.hips.global_position.y, user.global_position.z)
	if rig != null and not blr:
		R = maxf(R, float(rig.height_m) * 0.42)
		rig.visible = false
	var shell: Node3D = null
	if not blr:
		shell = BeastIsobu.shell_ball(R)   # Isobu'nun kendi kabuğu (model ile aynı)
		_scene().add_child(shell)
		shell.rotation.y = atan2(-d.x, -d.z)
	else:
		R = maxf(R, float(rig.height_m) * 0.42)
	var hitlist: Array = [user]
	Sfx.play("whoosh", user.global_position, 0.5)
	var st = {"n": 0}
	var mv = true
	if user is Player:
		mv = user.model.visible
		user.model.visible = false
	var step = func(_k: float, p: Vector3) -> void:
		if is_instance_valid(shell):
			shell.global_position = p + Vector3.UP * R
			shell.rotate(d.cross(Vector3.UP).normalized(), -0.45)
		st["n"] += 1
		if true:   # her adımda yokla: küçük kabuk yakındaki rakibin içinden atlayıp geçmesin (vurulan listede, iki kez işlemez)
			if not blr and int(st["n"]) % 9 == 0:
				LazyFx.g("BijuIsobuFX").splash(_gp(p - d * 2.0 * s), 0.6 * s)
			var hits = _hit(user, p + Vector3.UP * maxf(s, R * 0.6), maxf(maxf(2.6 * s, R * 1.3), float(c.get("hit_r", 0.0))), {"dmg": dmg * 0.7, "element": "suiton", "knock": float(c.get("knock", 30.0)), "launch": 9.0, "kind": "heavy", "dir": d, "hitstop": 0.05, "stun": float(c.get("stun", 0.0)), "hard_down": bool(c.get("hard_down", false))}, hitlist)
			hitlist.append_array(hits)
	var done = func(p: Vector3) -> void:
		if is_instance_valid(shell):
			shell.queue_free()
		if is_instance_valid(user) and user is Player:
			user.model.visible = mv
		if is_instance_valid(rig):
			rig.visible = true
		if is_instance_valid(spin):
			spin.queue_free()
		if not blr:
			LazyFx.g("BijuIsobuFX").splash(_gp(p + d * 2.0 * s), 1.4 * s)
		_shake(0.4)
	# Blender modelinde takla kareleri 14-84 (2.2 sn'lik hareketin 1.6 sn'si): itiş taklayla aynı sürer
	_move(user, end, 1.6 if blr else 0.9, 0.0, step, done)


static func _kiri_genjutsu(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var center = _gp(c["aim"] if user is Player or not _is_giant(user) else user.global_position)
	var R = 13.0 * s
	var dur = 8.0
	Sfx.play("genjutsu", center, 0.7)
	var fooled := {}
	if _xo("isobu", "kiri_genjutsu"):
		# sis açılır (r 90 m model), sonra süre boyunca dönen sis halkası
		var km: float = R / (90.0 * _xk("isobu", s))
		_xx("isobu", "kiri_genjutsu", center, _flat(center - user.global_position), s, km)
		_later(3.0, user, func():
			_free_after(_xx("isobu", "kiri_genjutsu_loop", center, Vector3.FORWARD, s, km, null, true), dur - 3.0))
	else:
		_fog(center, R, Color(0.75, 0.95, 0.95), 0.42, dur)
		LazyFx.g("BijuIsobuFX").mist(center, R, s, dur)
	_ticker(center, dur, 0.5, func(_n: Node3D, el: float) -> void:
		for f in _foes(user, center + Vector3.UP * s, R):
			f.apply_status("slow", 1.0)
			if f is Player:
				_tint(Color(0.55, 0.85, 0.85, 0.35), 0.6)
				if randf() < 0.2:
					f.apply_status("stun", 0.4)   # yanılsama: sendeleme
			elif f.has_method("lose_target"):
				f.lose_target(1.0)
				if not fooled.has(f):
					fooled[f] = true
					Combat.popup_text(f.global_position + Vector3.UP * (float(f.height) + 1.0), "YANILSAMA!", CORAL2))


# ================================================================== SON GOKŪ — lav
const LAVA := Color(1.0, 0.42, 0.08)


## Lav gölü: yerde parlayan lav + alev dilleri, içine basan yanar
static func _lava_pool(user: Node3D, pos: Vector3, s: float, dps: float, dur := 7.0, show := true) -> void:
	if _fields >= MAX_FIELDS:
		return
	var gp = _gp(pos)
	if show and _xo("son_goku", "kakogan_pool"):
		# Son Gokū'nun kendi lav gölü (model hasar alanı r 8 m)
		_free_after(_xx("son_goku", "kakogan_pool", gp, Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU), s, 2.5 * s / (8.0 * _xk("son_goku", s)), null, true), dur)
	elif show:
		var disc = _mi(_sph(0.5, 20, 6), LazyFx.g("BijuSonGokuFX").lava_mat(0.0))   # sarı-turuncu erimiş lav, içinde kırık kaya
		_scene().add_child(disc)
		disc.global_position = gp + Vector3.UP * 0.05
		disc.scale = Vector3(0.2, 0.05, 0.2)
		var tw = disc.create_tween()
		tw.tween_property(disc, "scale", Vector3(5.0 * s, 0.12 * s, 5.0 * s), 0.3)
		_fade_free(disc, dur, false)
	_ticker(gp, dur, 0.5, func(_n: Node3D, _e: float) -> void:
		for f in _hit(user, gp + Vector3.UP * 0.5 * s, 2.5 * s, {"dmg": dps * 0.5, "element": "yoton", "burn": 2.5, "knock": 0.0, "kind": "light"}):
			f.apply_status("slow", 0.6))


static func _kakogan(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var from: Vector3 = c["from"]
	var aim: Vector3 = c["aim"]
	var dmg: float = c["dmg"]
	Sfx.play("fire", from, 0.5)
	var bl := _xo("son_goku", "kakogan_bullet")
	var kk := _xk("son_goku", s)
	for i in 5:
		_tree().create_timer(0.12 * i).timeout.connect(func():
			if not is_instance_valid(user):
				return
			var tg = aim + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 5.0 * s
			var tt = clampf(from.distance_to(tg) / 40.0, 0.5, 1.6)
			var g = 26.0
			var vel = (tg - from) / tt + Vector3.UP * g * tt * 0.5
			if bl:
				_xx("son_goku", "kakogan_muzzle", from, vel.normalized(), s, 1.1 * s / (4.5 * kk))
			var vis = null if bl else LazyFx.g("BijuSonGokuFX").lava_rock(1.1 * s)   # ateş topu değil: pürüzlü lav kayası
			var oh = func(pos: Vector3, _t: Node3D) -> void:
				if bl:
					_xx("son_goku", "kakogan_impact", _gp(pos), _flat(vel), s, 2.5 * s / (9.0 * kk))
				else:
					LazyFx.g("BijuSonGokuFX").splash(pos, 0.9 * s)
				_lava_pool(user, pos, s * 0.8, dmg * 0.14)
			var pr = _shot(user, from, vel, 0.6 * s, {"dmg": dmg * 0.5, "element": "yoton", "burn": 3.0, "knock": 12.0, "launch": 4.0, "kind": "heavy"}, vis, oh, g, 3.5)
			if bl and pr:
				_xx("son_goku", "kakogan_bullet", pr.global_position, vel.normalized(), s, 1.1 * s / (4.5 * kk), pr, true))


static func _funkatsu(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var tgt = _pick(user, c, 45.0 * s)
	var center = _gp(tgt.global_position if tgt else c["aim"])
	var dmg: float = c["dmg"]
	var bl := _xo("son_goku", "funkatsu_eruption")
	if bl:
		# ışınlı çatlaklar + beş lav fışkırığı (model alan r 22 m)
		_xx("son_goku", "funkatsu_eruption", center, _flat(center - user.global_position), s, 8.0 * s / (22.0 * _xk("son_goku", s)))
	var pts = [center]
	for i in 5:
		var a = randf() * TAU
		pts.append(_gp(center + Vector3(cos(a), 0, sin(a)) * randf_range(3.0, 8.0) * s))
	for i in pts.size():
		var p: Vector3 = pts[i]
		_tree().create_timer(0.14 * i).timeout.connect(func():
			if not bl:
				LazyFx.g("BijuSonGokuFX").fissure(p, 3.0 * s, 3.0))
		_tree().create_timer(0.14 * i + 0.45).timeout.connect(func():
			if not is_instance_valid(user):
				return
			# yerden fışkıran lav sütunu: koni mesh/alev yok — yapışkan lav seli yukarı fışkırır, lav parçaları ve kırık kaya saçılır
			if not bl:
				LazyFx.g("BijuSonGokuFX").geyser(p, 11.0 * s, 1.4 * s)
			_hit(user, p + Vector3.UP * 1.5 * s, 2.6 * s, {"dmg": dmg * 0.4, "element": "yoton", "burn": 4.0, "knock": 4.0, "launch": 18.0, "kind": "heavy"})
			Sfx.play("boom", p, 1.1)
			_shake(0.3))


static func _yoton_yoroi(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var dur = 8.0
	var dmg: float = c["dmg"]
	var root = Node3D.new()
	user.add_child(root)
	var h = _body_h(user, c)
	var big = c.has("base_h") or _is_giant(user)
	# Blender modelinin kendi lav zırhı (biçim anahtarı armor_on) varsa o açılır
	var arm: MeshInstance3D = null
	for mi in user.find_children("*lava_armor*", "MeshInstance3D", true, false):
		arm = mi
	var nk := 0 if arm != null else 7
	if arm != null:
		arm.visible = true
		var ia: int = arm.find_blend_shape_by_name("armor_on")
		if ia >= 0:
			arm.set_blend_shape_value(ia, 0.0)
			var tw0 := arm.create_tween()
			tw0.tween_method(func(v: float): if is_instance_valid(arm): arm.set_blend_shape_value(ia, v), 0.0, 1.0, 0.9)
			tw0.tween_interval(maxf(0.1, dur - 1.8))
			tw0.tween_method(func(v: float): if is_instance_valid(arm): arm.set_blend_shape_value(ia, v), 1.0, 0.0, 0.9)
			tw0.tween_callback(func(): if is_instance_valid(arm): arm.visible = false)
		_xx("son_goku", "yoton_yoroi_burst", _gp(user.global_position), _fwd(user), s)
		_free_after(_xx("son_goku", "yoton_yoroi_drip", _gp(user.global_position), _fwd(user), s, 1.0, user, true), dur)
	for k in nk:
		# lav zırhı: alev dilleri değil — bedene yapışmış pürüzlü erimiş lav kütleleri (içinde kırık kaya)
		var lb = MB.new()
		lb.add("boulder", Vector3.ZERO, Vector3.ONE, Color.WHITE, Vector3.ZERO, k % 6)
		var t = _mi(lb.build(null), LazyFx.g("BijuSonGokuFX").lava_mat(0.45))
		var a = k * TAU / 7.0
		t.position = Vector3(cos(a) * 0.45 * s, h * (0.2 + 0.1 * (k % 3)), sin(a) * 0.45 * s)
		t.position = Vector3(cos(a) * (0.45 * s if not big else h * 0.3), h * (0.2 + 0.1 * (k % 3)), sin(a) * (0.45 * s if not big else h * 0.3))
		t.scale = Vector3(0.6, 1.4, 0.6) * (s * 0.7 if not big else h * 0.25)
		root.add_child(t)
	if user is Player:
		Buffs.add("yoton_yoroi", dur, {"armor": 0.6, "melee": 1.3})
	Sfx.play("fire", user.global_position, 0.5)
	if arm == null:
		LazyFx.g("BijuSonGokuFX").heat_ring(user.global_position, 5.0 * s)
	_ticker(user.global_position, dur, 0.4, func(_n: Node3D, el: float) -> void:
		if not is_instance_valid(user):
			return
		if arm == null:
			LazyFx.g("BijuSonGokuFX").drip(user.global_position + Vector3.UP * h * 0.6, s * 0.8)   # zırhtan damlayan lav
		_hit(user, user.global_position + Vector3.UP * h * 0.5, maxf(2.3 * s, h * 0.45 if big else 0.0), {"dmg": dmg * 0.05, "element": "yoton", "burn": 3.0, "knock": 3.0, "kind": "light"})
		if el >= dur - 0.4 and is_instance_valid(root):
			root.queue_free())


# ================================================================== KOKUŌ — buhar (Futton)
const STEAM := Color(0.97, 0.95, 0.92)


static func _steam_cloud(pos: Vector3, s: float, R: float, life: float) -> void:
	LazyFx.g("BijuKokuoFX").cloud(pos, s, R, life)


static func _futton_boil(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var tgt = _pick(user, c, 45.0 * s)
	var center = _gp(tgt.global_position if tgt else c["aim"])
	var R = 8.0 * s
	var dur = 7.0
	var dmg: float = c["dmg"]
	Sfx.play("water", center, 0.5)
	var bl := _xo("kokuo", "futton_boil")
	if bl:
		# yerde kaynayan disk + tencere gibi yükselip çöken buhar yumruları (Blender; model r 16 m)
		_free_after(_xx("kokuo", "futton_boil", center, _flat(center - user.global_position), s, R / (16.0 * _xk("kokuo", s)), null, true), dur)
	else:
		LazyFx.g("BijuKokuoFX").ring(center, R * 2.0)
		_fog(center, R, Color(1.0, 0.95, 0.93), 0.5, dur)
		_steam_cloud(center + Vector3.UP * s, s, R, 1.8)
	_ticker(center, dur, 0.5, func(_n: Node3D, el: float) -> void:
		if not bl and fmod(el, 1.0) < 0.25:
			_steam_cloud(center + Vector3.UP * s, s, R, 1.8)
		for f in _hit(user, center + Vector3.UP * s, R, {"dmg": dmg * 0.07, "element": "futton", "knock": 0.0, "kind": "light"}):
			f.apply_status("slow", 0.8)
			_corrode(f, 4.0, dmg * 0.05, Color(1.0, 0.75, 0.6), "HAŞLANIYOR!"))


static func _horn_ram(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var d = _flat(c["aim"] - user.global_position)
	var end = _gp(user.global_position + d * 32.0 * s)
	var dmg: float = c["dmg"]
	var hitlist: Array = [user]
	Sfx.play("whoosh", user.global_position, 0.45)
	var bl := _xo("kokuo", "horn_ram_jet")
	var rg = user.get("rig")
	if bl:
		# kalçadan ve arka toynaklardan geriye fışkıran basınçlı buhar jetleri (Blender), hücum boyunca
		var hp: Node3D = rg.hips if rg != null and is_instance_valid(rg) and rg.get("hips") != null else user
		_free_after(_xx("kokuo", "horn_ram_jet", hp.global_position, d, s, 1.0, hp, true), 0.65)
	var st = {"n": 0}
	var step = func(_k: float, p: Vector3) -> void:
		st["n"] += 1
		if not bl and int(st["n"]) % 2 == 0:
			_steam_cloud(p - d * 2.0 * s + Vector3.UP * s, s * 0.6, 2.0 * s, 0.9)
		var hits = _hit(user, p + d * 1.5 * s + Vector3.UP * s, 2.8 * s, {"dmg": dmg, "element": "futton", "knock": 45.0, "launch": 12.0, "kind": "heavy", "dir": d, "hitstop": 0.1}, hitlist)
		if not hits.is_empty():
			hitlist.append_array(hits)
			if bl and _xo("kokuo", "horn_ram_impact"):
				# boynuz teması: sıcak parlama + öne açılan kaynar buhar (model r 14 m)
				_xx("kokuo", "horn_ram_impact", p + d * 2.0 * s + Vector3.UP * s, d, s, 3.0 * s / (14.0 * _xk("kokuo", s)))
			else:
				LazyFx.g("BijuKokuoFX").flash(p + d * 2.0 * s + Vector3.UP * s, 3.0 * s)
			_shake(0.6)
	var done = func(p: Vector3) -> void:
		if not bl:
			_steam_cloud(p + Vector3.UP * s, s, 4.0 * s, 1.4)
	_move(user, end, 0.6, 0.0, step, done)


static func _steam_burst(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var o = user.global_position + Vector3.UP * s
	var R = 8.0 * s
	var dmg: float = c["dmg"]
	if _xo("kokuo", "steam_burst"):
		# bedenin her yerinden fışkıran jetler + dışa savrulan kaynar yumrular (Blender; model r 40 m)
		_xx("kokuo", "steam_burst", _gp(user.global_position), _fwd(user), s, R / (40.0 * _xk("kokuo", s)))
	else:
		LazyFx.g("BijuKokuoFX").flash(o, 3.0 * s, 0.3)
		LazyFx.g("BijuKokuoFX").ring(_gp(o), R * 2.2, 0.45)
		for k in 3:
			_tree().create_timer(0.08 * k).timeout.connect(func(): _steam_cloud(o, s * (1.0 + k * 0.3), R * (0.4 + k * 0.3), 1.6))
	Sfx.play("boom", o, 1.3)
	for f in _hit(user, o, R, {"dmg": dmg * 0.7, "element": "futton", "knock": 38.0, "launch": 9.0, "kind": "heavy", "hitstop": 0.08}):
		_corrode(f, 3.0, dmg * 0.04, Color(1.0, 0.75, 0.6), "HAŞLANDI!")
	_shake(0.6)


# ================================================================== SAIKEN — asit ve sümük
const ACID := Color(0.75, 1.0, 0.55)
const SLIME := Color(0.62, 0.85, 1.0)


static func _fukuso(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var from: Vector3 = c["from"]
	var dmg: float = c["dmg"]
	Sfx.play("water", from, 1.4)
	# Saiken'in kendi köpükleri (Blender): görüntü efektten, vuruşu görünmez köpük mermileri yapar
	var bl := _xo("saiken", "fukuso")
	if bl and not c.has("nofx"):
		_xx("saiken", "fukuso", _gp(user.global_position), _flat(c["aim"] - user.global_position), s)
	for i in 8:
		_tree().create_timer(0.07 * i).timeout.connect(func():
			if not is_instance_valid(user):
				return
			var dir = ((c["aim"] - from).normalized() + Vector3(randf_range(-0.35, 0.35), randf_range(0.0, 0.3), randf_range(-0.35, 0.35))).normalized()
			var vis = Node3D.new()
			if bl:
				var oh0 = func(pos: Vector3, _t: Node3D) -> void:
					for f in _hit(user, pos, 2.6 * s, {"dmg": dmg * 0.2, "element": "suiton", "knock": 3.0, "kind": "light"}):
						_corrode(f, 5.0, dmg * 0.06, ACID)
				var pr0 = _shot(user, from, dir * 13.0 * sqrt(s), 0.6 * s, {"dmg": dmg * 0.3, "element": "suiton", "knock": 4.0, "kind": "light"}, vis, oh0, 0.0, 5.0)
				pr0.homing = Combat.nearest_enemy(user, 50.0 * s)
				pr0.homing_turn = 1.2
				return
			var b = _mi(_sph(0.5, 16, 8), _glass(Color(0.85, 1.0, 0.9), 0.45, 0.3))
			b.scale = Vector3.ONE * randf_range(0.9, 1.4) * s
			vis.add_child(b)
			var core = _mi(_sph(0.5, 8, 4), _glass(ACID, 0.8, 0.8))
			core.scale = Vector3.ONE * 0.3 * s
			vis.add_child(core)
			var oh = func(pos: Vector3, _t: Node3D) -> void:
				LazyFx.g("BijuSaikenFX").acid_pop(pos, s)
				Sfx.play("water", pos, 1.6, 0.6)
				for f in _hit(user, pos, 2.6 * s, {"dmg": dmg * 0.2, "element": "suiton", "knock": 3.0, "kind": "light"}):
					_corrode(f, 5.0, dmg * 0.06, ACID)
			var pr = _shot(user, from, dir * 13.0 * sqrt(s), 0.6 * s, {"dmg": dmg * 0.3, "element": "suiton", "knock": 4.0, "kind": "light"}, vis, oh, 0.0, 5.0)
			pr.homing = Combat.nearest_enemy(user, 50.0 * s)
			pr.homing_turn = 1.2
			var st = {"t": randf() * 6.0}
			pr.on_tick = func(p: Projectile, dt: float) -> void:
				st["t"] += dt
				vis.scale = Vector3(1.0 + sin(st["t"] * 7.0) * 0.08, 1.0 - sin(st["t"] * 7.0) * 0.08, 1.0)
				p.vel.y += sin(st["t"] * 3.0) * 2.0 * dt)


## Parlak sümük gölü: içindekiler saplanır (çamur), Saiken'in izi
## Araziye oturan yuvarlak göl gövdesi: halka halka köşeler arazi yüksekliğinde, ortası kalın kenarı ince (merkeze göre yerel)
static func _draped_pool(center: Vector3, R: float, thick: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 9
	var segs := 28
	var pts := []
	for ir in rings + 1:
		var row := []
		var q := float(ir) / rings
		for ia in segs:
			var a := TAU * ia / segs
			var wob := 1.0 + 0.07 * sin(a * 3.0 + center.x) + 0.05 * sin(a * 5.0 + center.z)   # kenar tam daire olmasın
			var x := center.x + cos(a) * R * q * wob
			var z := center.z + sin(a) * R * q * wob
			row.append(Vector3(x, Game.ground_height(x, z) + 0.05 + thick * (1.0 - q * q), z) - center)
		pts.append(row)
	for ir in rings:
		for ia in segs:
			var ib := (ia + 1) % segs
			for v in [pts[ir][ia], pts[ir + 1][ia], pts[ir + 1][ib], pts[ir][ia], pts[ir + 1][ib], pts[ir][ib]]:
				st.add_vertex(v)
	st.generate_normals()
	return st.commit()


static func _slime(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var center = _gp(c["aim"] if not _is_giant(user) else (user.global_position + _fwd(user) * float(user.height) * 0.6))
	var R = 9.0 * s
	var dur = 9.0
	var dmg: float = c["dmg"]
	# Saiken'in kendi sümük gölü (Blender): alan efektin gölüne oturur (model göl merkezi 44 m önde, r 24 m)
	var bl := _xo("saiken", "slime")
	if bl:
		var kk := _xk("saiken", s)
		var dd := _fwd(user)
		if not c.has("nofx"):
			center = _gp(user.global_position + dd * 44.0 * kk)
			R = 24.0 * kk
			_xx("saiken", "slime", _gp(user.global_position), dd, s)
	else:
		# göl araziye serilir: eskiden basık bir küreydi; eğimli arazide yarısı toprağa gömülüp yarısı havada kalıyordu
		var pool = _mi(_draped_pool(center, R, 0.22 * s), _glass(SLIME, 0.7, 0.15))
		_scene().add_child(pool)
		pool.global_position = center
		pool.scale = Vector3.ONE * 0.05   # eşit ölçekle büyür: eğim açısı korunur, büyürken de yere oturur
		var tw = pool.create_tween()
		tw.tween_property(pool, "scale", Vector3.ONE, 0.4).set_ease(Tween.EASE_OUT)
		_fade_free(pool, dur, true)
		LazyFx.g("BijuSaikenFX").splash(center, s)
	Sfx.play("water", center, 0.4)
	_ticker(center, dur, 0.4, func(_n: Node3D, el: float) -> void:
		if randf() < 0.5 and not bl:
			var a = randf() * TAU
			LazyFx.g("BijuSaikenFX").bubble(center + Vector3(cos(a), 0.3, sin(a)) * R * randf() * 0.8, s)
		for f in _foes(user, center + Vector3.UP * 0.5, R):
			f.apply_status("mud", 0.6)
			f.apply_status("slow", 0.6)
			if int(el / 0.4) % 4 == 0:
				_hit(user, f.global_position + Vector3.UP, 0.5, {"dmg": dmg * 0.04, "element": "suiton", "knock": 0.0, "kind": "light"}))


static func _acid_mist(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var center = _gp(c["aim"])
	if _is_giant(user):
		center = _gp(user.global_position + _fwd(user) * float(user.height) * 0.5)
	var R = 8.0 * s
	var dur = 6.0
	var dmg: float = c["dmg"]
	Sfx.play("wind", center, 0.6)
	if _xo("saiken", "acid_mist"):
		# Saiken'in kendi asit sisi (Blender): alan sis tabakasına oturur (model merkez 50 m önde, r 34 m)
		var kk := _xk("saiken", s)
		var dd := _fwd(user)
		center = _gp(user.global_position + dd * 50.0 * kk)
		R = 34.0 * kk
		_xx("saiken", "acid_mist", _gp(user.global_position), dd, s)
		_ticker(center, dur, 0.5, func(_n: Node3D, _el: float) -> void:
			for f in _hit(user, center + Vector3.UP * s, R, {"dmg": dmg * 0.06, "element": "suiton", "knock": 0.0, "kind": "light"}):
				_corrode(f, 3.0, dmg * 0.05, ACID))
		return
	_fog(center, R, Color(0.65, 0.95, 0.4), 0.38, dur)
	var acid_puff = {"amount": 16, "life": 1.8, "size": 2.4 * s, "radius": R * 0.75, "vmin": 0.2, "vmax": 1.2, "gravity": Vector3(0, 0.6, 0),
		"colors": [Color(0.8, 1, 0.6, 0.8), Color(0.7, 0.95, 0.45, 0.6), Color(0.5, 0.8, 0.3, 0.0)], "glow": 1.0, "outline_col": Color(0.2, 0.35, 0.1)}
	LazyFx.g("BijuSaikenFX").acid_mist(center, R, s, dur)
	_ticker(center, dur, 0.5, func(_n: Node3D, el: float) -> void:
		for f in _hit(user, center + Vector3.UP * s, R, {"dmg": dmg * 0.06, "element": "suiton", "knock": 0.0, "kind": "light"}):
			_corrode(f, 3.0, dmg * 0.05, ACID))


# ================================================================== CHŌMEI — böcek kanatları ve pul tozu
const SCALE := Color(0.75, 1.0, 0.45)


## Oyuncu kanatlanır: süzülür (düşüş yavaş), Boşluk ile yükselir. TODO: oyuncunun ortak uçuş modu (player.start_flight) gelince ona geçir.
class Flight extends Node:
	var p: Player
	var dur := 7.0
	var t := 0.0
	var wings: Array = []

	func _physics_process(dt: float) -> void:
		if not is_instance_valid(p) or p.is_dead():
			_end()
			return
		t += dt
		if not p.grounded:
			if Input.is_action_pressed("jump"):
				p.velocity.y = minf(p.velocity.y + 40.0 * dt, 10.0)
			else:
				p.velocity.y = maxf(p.velocity.y, -1.8)
		if t >= dur:
			_end()

	func _end() -> void:
		for w in wings:
			if is_instance_valid(w):
				w.queue_free()
		queue_free()


static func _hane_flight(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	if user is Player:
		var fl = Flight.new()
		fl.p = user
		_scene().add_child(fl)
		# kanatlar modelin göğüs kemiğinde: karakter dönünce onunla döner (çırpış gölgelendiricide)
		fl.wings = LazyFx.g("BijuChomeiFX").flight_wings(user.model, minf(s, 2.0))
		user.velocity.y = 12.0
		Buffs.add("hane", 7.0, {"speed": 1.35})
		Sfx.play("wind", user.global_position, 1.5)
		LazyFx.g("BijuChomeiFX").wing_gust(user.global_position, 1.0)
		return
	# dev Chōmei / düşman: havaya yükselir, sonra hedefe dalış
	var tgt = _pick(user, c, 60.0 * s)
	var to = _gp(tgt.global_position if tgt else c["aim"])
	var up = user.global_position + Vector3.UP * 8.0 * s
	var dmg: float = c["dmg"]
	Sfx.play("wind", user.global_position, 0.6)
	var bl := _xo("chomei", "hane_flight")
	if bl:
		# altı kanadın dev aşağı çırpışı: yerde dışa koşan rüzgâr çizgileri (Blender)
		_xx("chomei", "hane_flight", _gp(user.global_position), _flat(to - user.global_position), s)
	else:
		LazyFx.g("BijuChomeiFX").wing_gust(_gp(user.global_position) + Vector3.UP, s, Vector3.UP)
	var tw = user.create_tween()
	tw.tween_property(user, "global_position", up, 0.7).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.5)
	tw.tween_property(user, "global_position", to, 0.45).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		if bl:
			_xx("chomei", "hane_flight", to, _fwd(user), s, 0.5)
		else:
			LazyFx.g("BijuChomeiFX").landing(to, s)
		_hit(user, to + Vector3.UP * s, 6.0 * s, {"dmg": dmg, "element": "fuuton", "knock": 34.0, "launch": 10.0, "kind": "heavy"})
		Sfx.play("boom", to, 0.6)
		_shake(1.0))


static func _rinpun(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var from: Vector3 = c["from"]
	var dir = (c["aim"] - from).normalized()
	var R = 16.0 * s
	var dmg: float = c["dmg"]
	Sfx.play("wind", from, 1.3)
	var bl := _xo("chomei", "rinpun")
	if bl:
		# kanat çırpışıyla öne savrulan pul tozu, sonra kör eden parlama (Blender)
		_xx("chomei", "rinpun", _gp(user.global_position), _flat(dir), s)
	else:
		LazyFx.g("BijuChomeiFX").scale_spray(from, dir, s)
	_tree().create_timer(0.35).timeout.connect(func():
		if not is_instance_valid(user):
			return
		var ctr = from + dir * R * 0.6
		if not bl:
			LazyFx.g("BijuChomeiFX").blind_flash(ctr, s)
		Sfx.play("chidori", ctr, 1.6, 0.6)
		for f in _hit(user, ctr, R * 0.6, {"dmg": dmg * 0.4, "element": "fuuton", "knock": 4.0, "kind": "light"}):
			_blind(f, 3.0))


static func _mushi_swarm(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var from: Vector3 = c["from"]
	var dmg: float = c["dmg"]
	var tgt = _pick(user, c, 50.0 * s)
	Sfx.play("wind", from, 1.8, 0.7)
	var bl := _xo("chomei", "mushi_bug")
	var kk := _xk("chomei", s)
	if bl and not c.has("nofx"):
		_xx("chomei", "mushi_swarm_spew", from, _flat(c["aim"] - from), s)
	for i in 14:
		_tree().create_timer(0.04 * i).timeout.connect(func():
			if not is_instance_valid(user):
				return
			var dir = ((c["aim"] - from).normalized() + Vector3(randf_range(-0.6, 0.6), randf_range(-0.2, 0.5), randf_range(-0.6, 0.6))).normalized()
			var vis = Node3D.new() if bl else LazyFx.g("BijuChomeiFX").bug(0.7 * sqrt(s))
			var oh = func(pos: Vector3, t: Node3D) -> void:
				if bl:
					_xx("chomei", "mushi_bite", pos, dir, s, 1.0 / maxf(0.01, kk))   # ısırık insan boyunda
				else:
					LazyFx.g("BijuChomeiFX").bite(pos)
				if t and is_instance_valid(user) and user is Player:
					user.chakra = minf(user.max_chakra, user.chakra + 1.5)   # böcekler chakra emip getirir
			var pr = _shot(user, from, dir * 28.0, 0.35 * s, {"dmg": dmg * 0.08, "element": "fuuton", "knock": 1.0, "kind": "light"}, vis, oh, 0.0, 3.5)
			pr.homing = tgt if tgt else Combat.nearest_enemy(user, 50.0 * s)
			pr.homing_turn = 4.0
			if bl:
				var bug := _xx("chomei", "mushi_bug", pr.global_position, dir, s, 0.7 * sqrt(s) / (2.6 * kk), vis, true)
				if bug != null:
					bug.rotation = Vector3.ZERO
					bug.scale = Vector3.ONE * 0.7 * sqrt(s) / 2.6
			var st = {"t": randf() * 10.0}
			pr.on_tick = func(p: Projectile, dt: float) -> void:
				st["t"] += dt
				var side = p.vel.cross(Vector3.UP).normalized()
				p.vel += side * sin(st["t"] * 14.0) * 40.0 * dt + Vector3.UP * cos(st["t"] * 11.0) * 20.0 * dt)


# ================================================================== GYŪKI — mürekkep ve dokunaçlar
const INK := Color(0.05, 0.03, 0.08)
const TENTACLE := Color(0.55, 0.35, 0.4)


static func _ink_puddle(pos: Vector3, s: float, dur: float) -> void:
	var gp = _gp(pos)
	var pd = _mi(_draped_pool(gp, 1.9 * s, 0.05), _glass(Color(0.06, 0.04, 0.1), 0.92, 0.0))   # araziye serili (basık küre eğimde gömülüyordu)
	_scene().add_child(pd)
	pd.global_position = gp
	_fade_free(pd, dur, true)


static func _sumi(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var aim: Vector3 = c["aim"]
	var dur = 1.2
	var dmg: float = c["dmg"]
	var fixed_from: Vector3 = c["from"]
	if user is Player:
		user.input_locked = maxf(user.input_locked, dur)
	Sfx.play("water", fixed_from, 0.6)
	var blinded := {}
	var bl := _xo("gyuki", "sumi_jet")
	var jet = null
	if bl:
		# ağızdan yere eğilen kalın mürekkep hüzmesi + yere yayılan parlak birikinti (Blender; model 60 m / r 18 m)
		var k0 := _xk("gyuki", s)
		var d0 = _flat(aim - fixed_from)
		_xx("gyuki", "sumi_jet", fixed_from, d0, s, 20.0 * s / (60.0 * k0))
		if _xo("gyuki", "sumi_pool"):
			_later(0.2, user, func(): _xx("gyuki", "sumi_pool", _gp(fixed_from + d0 * 14.0 * s), d0, s, 7.0 * s / (18.0 * k0)))
	else:
		jet = _stream(LazyFx.g("BijuGyukiFX").ink_mat(), 2.4 * s)
	var tk = _ticker(fixed_from, dur, 0.08, func(_n: Node3D, el: float) -> void:
		if not is_instance_valid(user):
			return
		var from = _live_from(user, c, s)
		var dir = (aim - from).normalized()
		if not bl:
			_aim_stream(jet, from + dir * 0.5 * s, dir, 20.0 * s * minf(1.0, el / 0.2), clampf(minf(el / 0.15, (dur - el) / 0.2), 0.05, 1.0))
			LazyFx.g("BijuGyukiFX").ink_spray(from + dir * s, dir, s)
		if not bl and fmod(el, 0.4) < 0.08:
			_ink_puddle(from + dir * randf_range(8.0, 18.0) * s, s * 0.8, 6.0)
		for k in 3:
			var dd = (5.0 + k * 6.0) * s
			for f in _hit(user, from + dir * dd, (1.4 + k * 0.9) * s, {"dmg": dmg * 0.04, "element": "suiton", "knock": 1.0, "kind": "light"}):
				f.apply_status("slow", 3.0)
				if not blinded.has(f):
					blinded[f] = true
					_blind(f, 2.5, Color(0.02, 0.0, 0.05, 0.8)))
	tk.tree_exited.connect(func():
		if jet != null and is_instance_valid(jet):
			jet.queue_free())


static func _tako_ude(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var tgt = _pick(user, c, 32.0 * s)
	var dmg: float = c["dmg"]
	var base_fn = func() -> Vector3:
		if not is_instance_valid(user):
			return Vector3.ZERO
		if c.has("base_h"):
			return user.global_position + Vector3.UP * float(c["base_h"]) * 0.7
		if _is_giant(user):
			return user.global_position + Vector3.UP * float(user.height) * 0.3
		return user.global_position + Vector3.UP * 1.0 * minf(s, 3.0) - _fwd(user) * 0.3 * s
	var tip_to: Vector3 = c["aim"] if tgt == null else tgt.global_position
	Sfx.play("whoosh", user.global_position, 0.6)
	var grab = func(tip: Vector3) -> Node3D:
			var hits = _hit(user, tip, 2.2 * s, {"dmg": dmg * 0.25, "element": "raiton", "knock": 0.0, "kind": "light"})
			LazyFx.g("BijuGyukiFX").grab_hit(tip, s)
			for f in hits:
				if not _is_giant(f):
					_bind(f, 1.0)
					return f
			return null
	var slam = func(g: Node3D) -> void:
			if not is_instance_valid(user):
				return
			# dokunaç yakalananı yere çarpar (Lariat B'nin kol tekniği, burada yazısı yok — 2026-12-08 kullanıcı)
			var p = user.global_position + _fwd(user) * 2.5 * s
			if g and is_instance_valid(g):
				p = g.global_position
			if _xo("gyuki", "tako_ude_slam"):
				# dokunacın yere sürtme izi + yarık ve fırlayan toprak (Blender; model r 14 m)
				_xx("gyuki", "tako_ude_slam", _gp(p), _flat(p - user.global_position), s, 3.5 * s / (14.0 * _xk("gyuki", s)))
			else:
				LazyFx.g("BijuGyukiFX").slam(_gp(p), s * 1.1)
			_hit(user, p + Vector3.UP * s, 3.5 * s, {"dmg": dmg * 0.5, "element": "raiton", "knock": 26.0, "launch": 14.0, "kind": "heavy", "hitstop": 0.12})
			Sfx.play("hit_heavy", p, 0.7)
			_shake(0.7)
	_reach(user, base_fn, tgt, tip_to, 0.55 * s, _toon(TENTACLE), grab, slam, 0)


static func _tako_bunshin(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var o = user.global_position
	if _xo("gyuki", "tako_bunshin_cloud"):
		# gövdeden patlayıp kaynayan koyu mürekkep yumruları, sonra yere leke (Blender; model r 30 m)
		_xx("gyuki", "tako_bunshin_cloud", _gp(o), _fwd(user), s, 8.0 * s / (30.0 * _xk("gyuki", s)))
	else:
		LazyFx.g("BijuGyukiFX").ink_cloud(o + Vector3.UP * 1.5 * s, s)
		_ink_puddle(o, s, 6.0)
	Sfx.play("poof", o, 0.8)
	# yakındaki düşmanlar hedefini kaybeder
	for f in _foes(user, o, 30.0 * s):
		if f.has_method("lose_target"):
			f.lose_target(2.5)
		elif f is Player:
			_tint(Color(0.02, 0.0, 0.05, 0.7), 1.2)
	if user is Player:
		for i in 2:
			var cl = ShadowClone.new()
			cl.team = user.team
			cl.look = user.model.look.duplicate()
			cl.life = 10.0
			_scene().add_child(cl)
			cl.global_position = _gp(o + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * 2.5)
		var back = _gp(o - user.face_dir() * 12.0)
		_move(user, back, 0.35, 2.0)
		Combat.popup_text(o + Vector3.UP * 3.0, "TAKO BUNSHIN!", Color(0.85, 0.6, 1.0))
	else:
		# dev Gyūki: mürekkep bulutunda yer değiştirir
		var side = _fwd(user).cross(Vector3.UP).normalized() * (1.0 if randf() < 0.5 else -1.0)
		var to = _gp(o + side * 22.0 * s)
		var tw = user.create_tween()
		tw.tween_interval(0.4)
		tw.tween_property(user, "global_position", to, 0.5)


# ================================================================== KURAMA — chakra kolları, kükreme, Bijūdama Rasengan
const FOX := Color(1.0, 0.5, 0.12)


static func _chakra_kaina(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var tgt = _pick(user, c, 36.0 * s)
	var dmg: float = c["dmg"]
	var col: Color = c.get("col", FOX)
	var mat = Projectile.energy_mesh(col.lightened(0.5), col, 1.0, 4.0, 0.0, 1.8).material_override
	var base_fn = func() -> Vector3:
		if not is_instance_valid(user):
			return Vector3.ZERO
		if c.has("base_h"):
			return user.global_position + Vector3.UP * float(c["base_h"])
		if _is_giant(user):
			return user.global_position + Vector3.UP * float(user.height) * 0.45
		return user.global_position + Vector3.UP * 1.3 * minf(s, 3.0) + _fwd(user).cross(Vector3.UP) * 0.4 * s
	var tip_to: Vector3 = c["aim"] if tgt == null else tgt.global_position
	Sfx.play("rasengan", user.global_position, 0.5, 0.6)
	var bk := _kb(user, "chakra_kaina")
	var cmat: Material = _toon(col.lightened(0.35))
	if bk:
		# sağ elden uzanan dev yarı saydam chakra kolu, uçta açık pençe (Blender; model 60 m); tutuş eski erişimle, görünmez
		var hd := _rhand(user)
		var hp: Vector3 = hd.global_position if hd else user.global_position + Vector3.UP * float(user.height) * 0.45
		_xx("kurama", "chakra_kaina", hp, _flat(tip_to - hp), s, maxf(1.0, hp.distance_to(tip_to)) / (60.0 * _xk("kurama", s)))
		mat = _inv_mat()
		cmat = _inv_mat()
	var grab = func(tip: Vector3) -> Node3D:
			var hits = _hit(user, tip, 2.4 * s, {"dmg": dmg * 0.25, "element": "katon", "knock": 0.0, "kind": "light"})
			if not bk:
				LazyFx.g("BijuKuramaFX").grab_flash(tip, col, s)
			for f in hits:
				if not _is_giant(f):
					_bind(f, 1.0)
					return f
			return null
	var slam = func(g: Node3D) -> void:
			if not is_instance_valid(user):
				return
			if g and is_instance_valid(g):
				var p = g.global_position
				if not bk:
					LazyFx.g("BijuKuramaFX").slam(_gp(p), col, s)
				_hit(user, p + Vector3.UP * s, 3.5 * s, {"dmg": dmg * 0.65, "element": "katon", "burn": 2.0, "knock": 20.0, "launch": 12.0, "kind": "heavy", "hitstop": 0.12})
				Sfx.play("hit_heavy", p, 0.6)
				_shake(0.7)
	_reach(user, base_fn, tgt, tip_to, 0.6 * s, mat, grab, slam, 3, cmat)


static func _biju_hoko(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var from: Vector3 = c["from"]
	var dir = (c["aim"] - from).normalized()
	var dmg: float = c["dmg"]
	var col: Color = c.get("col", FOX)
	Sfx.play("roar", from, 0.7 if not _is_giant(user) else 0.5)
	_shake(0.8 + s * 0.08)
	var bk := _kb(user, "biju_hoko")
	if bk:
		# ağızdan öne koşan kesik ses dalgası yayları + hız çizgileri (Blender; model koni 90 m)
		_xx("kurama", "biju_hoko", from, _flat(dir), s, 23.0 * s / (90.0 * _xk("kurama", s)))
	elif _jb(user, "hoko_wave"):
		# On Kuyruk'un kükremesi: ağızdan genişleyerek koşan koyu mor şok halkaları (Blender)
		bk = true
		_xx("jubi", "hoko_wave", from, _flat(dir), s, 1.0)
	for k in 5:
		_tree().create_timer(0.07 * k).timeout.connect(func():
			if not is_instance_valid(user):
				return
			var p = from + dir * (3.0 + k * 5.0) * s
			if not bk:
				LazyFx.g("BijuKuramaFX").roar_wave(p, col.lightened(0.3) if k % 2 == 0 else Color(1, 1, 1), (4.0 + k * 3.0) * s, dir)
			for f in _hit(user, p, (2.0 + k * 1.6) * s, {"dmg": dmg * 0.3, "element": "fuuton", "knock": 40.0, "launch": 6.0, "kind": "heavy", "dir": dir}):
				if not _is_giant(f):
					f.apply_status("stun", 1.0 if not f is Player else 0.4))
	if user is Player:
		_shake(0.6)


static func _bijudama_rasengan(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var from: Vector3 = c["from"]
	var dir = (c["aim"] - from).normalized()
	var dmg: float = c["dmg"]
	var col: Color = c.get("col", FOX)
	if _kb(user, "bijudama_rasengan_hand"):
		_bijudama_rasengan_bl(user, c, from, dir, dmg)
		return
	# Bijūdama'nın koyu topu + çevresinde canavar chakrası renginde dönen Rasengan halkası (Naruto: Bijūdama Rasengan)
	var vis = BijudamaFX.ball(1.6 * s)
	# ring=false: yalnız canavarın Bijūdama'sı (Rasengan öğrenmemiş jinchūriki'nin dövüş tarzı — 2026-12-08 kullanıcı)
	if c.get("ring", true):
		var ring = LazyFx.g("BijuKuramaFX").rasen_ring(2.3 * s, col.lightened(0.2))
		ring.scale = Vector3(1.0, 0.35, 1.0)
		vis.add_child(ring)
		Sfx.play("rasengan", from, 0.5)
	else:
		Sfx.play("roar", from, 1.3, 0.5)
	BijudamaFX.gather(from, 1.6 * s, 0.35)
	var boom = func(pos: Vector3, _t: Node3D) -> void:
			var R = 9.0 * s
			BijudamaFX.explode(pos, R)
			for k in 3:
				_tree().create_timer(0.15 * k).timeout.connect(func():
					if is_instance_valid(user):
						_hit(user, pos, R, {"dmg": dmg * 0.35, "knock": 30.0 + k * 10.0, "launch": 10.0, "kind": "heavy"}))
	var prb = _shot(user, from + dir * 1.5 * s, dir * 55.0, 1.0 * s, {"dmg": dmg * 0.5, "knock": 20.0, "kind": "heavy"}, vis, boom, 0.0, 4.0)
	BijudamaFX.launch(from + dir * 1.5 * s, dir, 1.6 * s, prb)


## Dev Kurama'nın Bijūdama Rasengan'ı: elde dönen top (Blender), atılır, yerde nabız atan dev dönen kubbe (model r 48 m)
static func _bijudama_rasengan_bl(user: Node3D, c: Dictionary, from: Vector3, dir: Vector3, dmg: float) -> void:
	var s: float = c["s"]
	var k0 := _xk("kurama", s)
	var vis := Node3D.new()
	var hd := _rhand(user)
	var p0: Vector3 = hd.global_position if hd else from
	Sfx.play("rasengan", p0, 0.5)
	var boom = func(pos: Vector3, _t: Node3D) -> void:
			var R = 9.0 * s
			if _xo("kurama", "bijudama_rasengan_dome"):
				_xx("kurama", "bijudama_rasengan_dome", _gp(pos), _flat(dir), s, R / (48.0 * k0))
			for k in 3:
				_tree().create_timer(0.4 * k).timeout.connect(func():
					if is_instance_valid(user):
						_hit(user, pos, R, {"dmg": dmg * 0.35, "knock": 30.0 + k * 10.0, "launch": 10.0, "kind": "heavy"}))
	_shot(user, p0 + dir * 1.5 * s, dir * 55.0, 1.0 * s, {"dmg": dmg * 0.5, "knock": 20.0, "kind": "heavy"}, vis, boom, 0.0, 4.0)
	_xx("kurama", "bijudama_rasengan_hand", vis.global_position if vis.is_inside_tree() else p0, dir, s, 1.6 * s / (6.0 * k0), vis, true)


# ================================================================== BİJŪ ŌGİ: epik teknikler (tam dönüşüm + vahşi canavar)
## Kullanıcı (2026-11-11): "bijūların havalı skilleri yok, Shukaku ortalığı kuma gömmüyor; tiplerine göre epik skiller, oyuncu da kullanabilsin".
## Her canavar kendi tipinde iki büyük teknik: alanı değiştirir (kum çölü, mavi alev halkası, mercan ormanı, lav yağmuru, buhar,
## asit fırtınası, pul tozu, mürekkep seli, kuyruk darbeleri). Mevcut küçük teknikler büyük ölçekte zincirlenir + kendi alan etkileri.
static func _c2(c: Dictionary, s_mul: float, aim = null) -> Dictionary:
	var d = c.duplicate()
	d["s"] = float(c["s"]) * s_mul
	if aim != null:
		d["aim"] = aim
	return d


static func _later(t: float, user: Node3D, fn: Callable) -> void:
	_tree().create_timer(t).timeout.connect(func():
		if is_instance_valid(user):
			fn.call())


static func _center(user: Node3D, c: Dictionary, rng: float) -> Vector3:
	var tgt = _pick(user, c, rng)
	return _gp(tgt.global_position if tgt else c["aim"])



## --- Shukaku: Ryūsa Bakuryū + Sabaku Sōsō — yer kum seline döner, alandaki herkes kuma gömülür, sonra kum sıkışıp ezer
static func _ryusa_soso(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var ctr = _center(user, c, 60.0 * s)
	var R = 13.0 * s
	var dmg: float = c["dmg"]
	var mat = _toon(SAND)
	Sfx.play("earth", ctr, 0.45)
	_shake(0.8)
	var bl := _bl_on("ryusa_soso")
	if bl:   # yer kum seline döner, sütunlar kalkıp merkeze kapanır (Sōsō), sonra çöker
		_blx("ryusa_soso", _gp(ctr), _flat(ctr - user.global_position), s, R / (70.0 * _blk(s)))
	for ring in (0 if bl else 4):
		_later(0.12 * ring, user, func():
			var rr = R * (0.3 + ring * 0.25)
			var n = 10 + ring * 5
			for i in n:
				var a = TAU * i / n + ring * 0.3
				var p = _gp(ctr + Vector3(cos(a), 0, sin(a)) * rr)
				var m = _mi(_sph(0.5, 10, 6), mat)
				_scene().add_child(m)
				m.global_position = p + Vector3.DOWN * s
				m.scale = Vector3(2.4, 0.1, 2.4) * s
				var tw = m.create_tween()
				tw.tween_property(m, "scale", Vector3(2.8 * s, 4.5 * s * randf_range(0.7, 1.3), 2.8 * s), 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				tw.tween_property(m, "scale", Vector3(3.2 * s, 0.9 * s, 3.2 * s), 0.6)
				_fade_free(m, 8.0)
			LazyFx.g("BijuShukakuFX").flood_ring(ctr, rr, s))
	var caught: Array = []
	_later(0.55, user, func():
		for f in _hit(user, ctr + Vector3.UP * s, R, {"dmg": dmg * 0.5, "element": "doton", "knock": 2.0, "kind": "light"}):
			_sand_coffin(f, 4.0, caught.size() < 2)
			caught.append(f))
	_later(2.3, user, func():
		# Sabaku Sōsō: kum sıkışır — gömülenler ezilir
		if not bl:
			LazyFx.g("BijuShukakuFX").crush(ctr, R, s)
		Sfx.play("boom", ctr, 0.6)
		_shake(1.0)
		for f in caught:
			if is_instance_valid(f) and not f.is_dead():
				_hit(user, f.global_position + Vector3.UP * float(f.height) * 0.5, 1.2, {"dmg": dmg * 1.4, "element": "doton", "knock": 6.0, "launch": 4.0, "kind": "heavy", "hitstop": 0.12})
				LazyFx.g("BijuShukakuFX").sand_fall(f.global_position + Vector3.UP, s, 20)
				Combat.popup_text(f.global_position + Vector3.UP * (float(f.height) + 1.0), "SABAKU SŌSŌ!", SAND))
	# kum çölü: alan uzun süre gevşek kum — içindekiler yavaşlar
	_later(0.7, user, func():
		_ticker(ctr, 9.0, 0.5, func(_n: Node3D, _e: float) -> void:
			for f in _foes(user, ctr + Vector3.UP * 0.5, R):
				f.apply_status("slow", 0.7)
				f.apply_status("mud", 0.7)))


## --- Shukaku: Renkūdan Rensha — art arda beş dev hava mermisi yelpaze gibi
static func _renkudan_rensha(user: Node3D, c: Dictionary) -> void:
	var dir = _flat(c["aim"] - c["from"])
	var side = dir.cross(Vector3.UP)
	for k in 5:
		_later(0.28 * k, user, func():
			var a = c["aim"] + side * (k - 2) * 4.0 * float(c["s"])
			var cc = _c2(c, 1.25, a)
			cc["from"] = _live_from(user, c, float(c["s"]))
			cc["rensha"] = true   # kendi mermisi: kum matkabı (tek Renkūdan'dan ayrı)
			_renkudan(user, cc))


## --- Matatabi: Ao-bi Rinkaku — hedefin çevresine kaçış yolu bırakmayan mavi alev halkası, ortası patlar
static func _aobi_rinkaku(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var ctr = _center(user, c, 60.0 * s)
	var R = 10.0 * s
	var dmg: float = c["dmg"]
	Sfx.play("fire", ctr, 0.5)
	var bl := _mo("aobi_rinkaku")
	if bl:
		# 28 m model halka; ortadaki patlama model karesi 40 = oyunda 0.9 sn
		_mx("aobi_rinkaku", _gp(ctr), _flat(ctr - user.global_position), s, R / (28.0 * _mk(s)), null, false, (40.0 / 30.0) / 0.9)
	var n = 0 if bl else 16
	for i in n:
		_later(0.035 * i, user, func():
			var a = TAU * i / n
			var p = ctr + Vector3(cos(a), 0, sin(a)) * R
			LazyFx.g("BijuMatatabiFX").pillar(p, s)
			LazyFx.g("BijuMatatabiFX").burn_patch(_gp(p), s, 9.0))
	# halka: kenardan geçen yanar (alan sayacını tek tek doldurmasın diye tek ticker)
	_ticker(ctr, 9.0, 0.5, func(_n: Node3D, _e: float) -> void:
		for f in _foes(user, ctr + Vector3.UP * s, R + 2.0 * s):
			var d = Vector2(f.global_position.x - ctr.x, f.global_position.z - ctr.z).length()
			if absf(d - R) < 2.6 * s:
				_hit(user, f.global_position + Vector3.UP, 0.8, {"dmg": dmg * 0.12, "element": "katon", "burn": 2.5, "knock": 6.0, "kind": "light"}))
	_later(0.9, user, func():
		if not bl:
			LazyFx.g("BijuMatatabiFX").blast(ctr, s, R)
		_hit(user, ctr + Vector3.UP * s, R * 0.8, {"dmg": dmg * 1.2, "element": "katon", "burn": 5.0, "knock": 10.0, "launch": 8.0, "kind": "heavy"})
		_shake(0.8))


## --- Matatabi: Bakeneko Rengeki — hedefe üç kez art arda mavi alevli sıçrayış
static func _bakeneko_rengeki(user: Node3D, c: Dictionary) -> void:
	for k in 3:
		_later(0.75 * k, user, func():
			var cc = _c2(c, 1.15)
			var t = _pick(user, c, 60.0 * float(c["s"]))
			if t:
				cc["aim"] = t.global_position
			_neko_pounce(user, cc)
			_blue_patch(user, user.global_position, float(c["s"]), float(c["dmg"]) * 0.15, 5.0))


## --- Isobu: Sango Mori — hedefin çevresinde sarmal büyüyen mercan ormanı; yakalananları hapseder, orman siper kalır
static func _sango_mori(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var ctr = _center(user, c, 60.0 * s)
	var dmg: float = c["dmg"]
	var bl := _xo("isobu", "sango_mori")
	if bl:
		# sarmal mercan ormanı (model r 62 m): oyundaki sarmalın dış ucuna uydurulur
		_xx("isobu", "sango_mori", _gp(ctr), _flat(ctr - user.global_position), s, 11.3 * s / (62.0 * _xk("isobu", s)))
	else:
		LazyFx.g("BijuIsobuFX").sango_burst(ctr, 6.0 * s, s)
	Sfx.play("earth", ctr, 0.6)
	var n = 22
	for i in n:
		_later(0.05 * i, user, func():
			var a = i * 2.4
			var r = (0.8 + i * 0.5) * s
			var p = _gp(ctr + Vector3(cos(a), 0, sin(a)) * r)
			if bl:
				if i % 3 == 0:
					_coral_body(p, 4.0 * s, 7.0)
			else:
				_coral(p, randf_range(3.0, 6.0) * s, 10.0, CORAL if i % 2 else CORAL2)
				LazyFx.g("BijuIsobuFX").splash(p, 0.8 * s)
			for f in _hit(user, p + Vector3.UP * s, 2.0 * s, {"dmg": dmg * 0.18, "element": "suiton", "knock": 3.0, "launch": 6.0, "kind": "heavy"}):
				_bind(f, 2.5)
				Combat.popup_text(f.global_position + Vector3.UP * (float(f.height) + 1.0), "MERCANA SIKIŞTI!", CORAL))


## --- Isobu: Suirō Kyūdan — hedef dev su küresine hapsolur (nefessiz kalır), sonra küre patlar
static func _suiro_kyudan(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var ctr = _center(user, c, 60.0 * s)
	var dmg: float = c["dmg"]
	var R = 4.5 * s
	var blp := _xo("isobu", "suiro_kyudan_prison")
	var ball = _mi(_sph(0.5, 24, 12), _glass(Color(0.35, 0.65, 1.0), 0.45, 0.25))
	_scene().add_child(ball)
	ball.global_position = ctr + Vector3.UP * R * 0.6
	ball.scale = Vector3.ONE * 0.2
	if blp:
		# kendi su hapsi (r 12 m model): hapis karesinde (20) patlamaya dek tutulur, patlama 3.3 sn'de
		ball.visible = false
		_xx("isobu", "suiro_kyudan_prison", ball.global_position, _flat(ctr - user.global_position), s, R / (12.0 * _xk("isobu", s)), null, false, 1.0, 20, 3.3 - 28.0 / 30.0)
	else:
		ball.create_tween().tween_property(ball, "scale", Vector3.ONE * R * 2.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		LazyFx.g("BijuIsobuFX").splash(ctr, 3.0 * s)
	Sfx.play("water", ctr, 0.5)
	var held = _foes(user, ball.global_position, R)
	for f in held:
		_bind(f, 3.5)
		Combat.popup_text(f.global_position + Vector3.UP * (float(f.height) + 1.0), "SU HAPSİ!", Color(0.5, 0.8, 1))
	_ticker(ctr, 3.2, 0.4, func(_n: Node3D, _e: float) -> void:
		for f in held:
			if is_instance_valid(f) and not f.is_dead():
				_hit(user, f.global_position + Vector3.UP, 0.6, {"dmg": dmg * 0.07, "element": "suiton", "knock": 0.0, "kind": "light"}))
	_later(3.3, user, func():
		if is_instance_valid(ball):
			if not blp:
				LazyFx.g("BijuIsobuFX").prison_burst(ball.global_position, R, s)
			_hit(user, ball.global_position, R * 1.3, {"dmg": dmg * 0.8, "element": "suiton", "knock": 30.0, "launch": 10.0, "kind": "heavy"})
			ball.queue_free()
		_shake(0.6))


## --- Son Gokū: Yōton Kazan-u — gökten yağan lav kayaları, düştüğü yerler lav gölü
static func _kazan_u(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var ctr = _center(user, c, 70.0 * s)
	var dmg: float = c["dmg"]
	var R = 14.0 * s
	Sfx.play("fire", user.global_position, 0.4)
	var bl := _xo("son_goku", "kazan_u_rain")
	if bl:
		# ağızdan göğe lav sütunu, sonra alan üstüne kaya yağmuru (model r 60 m)
		_xx("son_goku", "kazan_u_launch", _live_from(user, c, s), _flat(ctr - user.global_position), s)
		_later(0.6, user, func():
			_xx("son_goku", "kazan_u_rain", _gp(ctr), _flat(ctr - user.global_position), s, R / (60.0 * _xk("son_goku", s))))
	else:
		LazyFx.g("BijuSonGokuFX").spew(_live_from(user, c, s), s, 24)   # ağızdan göğe lav fışkırması
	for i in 16:
		_later(0.6 + 0.11 * i, user, func():
			var tg = _gp(ctr + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * R)
			var from = tg + Vector3(randf_range(-6, 6) * s, 34.0 * s, randf_range(-6, 6) * s)
			var vis = null if bl else LazyFx.g("BijuSonGokuFX").lava_rock(1.3 * s)
			var oh = func(pos: Vector3, _t: Node3D) -> void:
				if not bl:
					LazyFx.g("BijuSonGokuFX").splash(pos, 1.1 * s)
				if i % 3 == 0:
					_lava_pool(user, pos, s * 0.9, dmg * 0.14, 8.0, not bl)
				_shake(0.25)
			_shot(user, from, (tg - from).normalized() * 45.0, 0.8 * s, {"dmg": dmg * 0.4, "element": "yoton", "burn": 3.0, "knock": 12.0, "launch": 5.0, "kind": "heavy"}, vis, oh, 0.0, 3.0))


## --- Son Gokū: Yōton Funka — yer çizgi hâlinde yarılır, ucuna kadar art arda lav sütunları fışkırır
static func _yoton_funka(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var o = _gp(user.global_position)
	var dir = _flat(c["aim"] - o)
	var dmg: float = c["dmg"]
	var bl := _xo("son_goku", "yoton_funka")
	if bl:
		# çizgi yarık + art arda lav sütunları (model 20 + 150 m)
		_xx("son_goku", "yoton_funka", o, dir, s, 41.0 * s / (170.0 * _xk("son_goku", s)))
	for i in 9:
		var p = _gp(o + dir * (5.0 + i * 4.5) * s)
		_later(0.09 * i, user, func():
			if not bl:
				LazyFx.g("BijuSonGokuFX").fissure(p, 3.5 * s, 4.0))
		_later(0.09 * i + 0.5, user, func():
			if not bl:
				LazyFx.g("BijuSonGokuFX").geyser(p, 14.0 * s, 1.7 * s)
			_hit(user, p + Vector3.UP * 2.0 * s, 3.2 * s, {"dmg": dmg * 0.45, "element": "yoton", "burn": 4.0, "knock": 6.0, "launch": 20.0, "kind": "heavy"})
			if i % 3 == 2:
				_lava_pool(user, p, s, dmg * 0.12, 7.0, not bl)
			Sfx.play("boom", p, 1.0)
			_shake(0.3))


## --- Kokuō: Futton Mōjō — bedenden dev kaynar buhar fırtınası: yakındakiler haşlanır, savrulur, alan uzun süre kaynar
static func _futton_mojo(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var o = _gp(user.global_position)
	var R = 15.0 * s
	var dmg: float = c["dmg"]
	Sfx.play("wind", o, 0.5)
	var bl := _xo("kokuo", "futton_mojo")
	if bl:
		# 70 m'lik burgu buhar sütunu + yere yayılan kaynar dalga, ardından kaynayan alan (Blender)
		var k0 := _xk("kokuo", s)
		_xx("kokuo", "futton_mojo", o, _fwd(user), s, R / (70.0 * k0))
		if _xo("kokuo", "futton_mojo_field"):
			_later(2.9, user, func(): _free_after(_xx("kokuo", "futton_mojo_field", o, _fwd(user), s, R / (60.0 * k0), null, true), 4.1))
	else:
		for k in 4:
			_later(0.15 * k, user, func():
				_steam_cloud(o + Vector3.UP * (1.0 + k) * s, s * (1.2 + k * 0.3), R * (0.4 + k * 0.2), 2.5)
				LazyFx.g("BijuKokuoFX").ring(o, R * (0.6 + k * 0.4), 0.4))
	_hit(user, o + Vector3.UP * s, R * 0.7, {"dmg": dmg * 0.9, "element": "futton", "knock": 40.0, "launch": 10.0, "kind": "heavy", "hitstop": 0.1})
	_shake(1.0)
	_ticker(o, 7.0, 0.5, func(_n: Node3D, el: float) -> void:
		if not bl and int(el / 0.5) % 2 == 0:
			_steam_cloud(o + Vector3(randf_range(-1, 1), 0.5, randf_range(-1, 1)) * R * 0.6, s * 0.8, 3.0 * s, 1.5)
		for f in _hit(user, o + Vector3.UP * s, R, {"dmg": dmg * 0.05, "element": "futton", "knock": 0.0, "kind": "light"}):
			f.apply_status("slow", 0.6))


## --- Kokuō: Gōkaku Totsugeki — buhar itişli üç boynuz hücumu art arda, her seferinde hedefe dönerek
static func _gokaku_totsugeki(user: Node3D, c: Dictionary) -> void:
	for k in 3:
		_later(0.85 * k, user, func():
			var cc = _c2(c, 1.1)
			var t = _pick(user, c, 70.0 * float(c["s"]))
			if t:
				cc["aim"] = t.global_position
			if _xo("kokuo", "gokaku_wake"):
				# boynuz uçlarından geriye burgu buhar + toynak olukları (Blender), her hücumda
				_xx("kokuo", "gokaku_wake", _gp(user.global_position), _flat(cc["aim"] - user.global_position), float(c["s"]), 1.0)
			_horn_ram(user, cc))


## --- Saiken: Fukuso Arashi — gökyüzünü dolduran asit baloncuğu fırtınası
static func _fukuso_arashi(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var ctr = _center(user, c, 60.0 * s)
	var bl := _xo("saiken", "fukuso_arashi")
	if bl:
		# gökten köpük fırtınası (model alan r 60 m → oyundaki yayılım 9s)
		_xx("saiken", "fukuso_arashi", _gp(ctr), _flat(ctr - user.global_position), s, 10.0 * s / (60.0 * _xk("saiken", s)))
	for k in 5:
		_later(0.22 * k, user, func():
			var a = randf() * TAU
			var cc = _c2(c, 1.2, ctr + Vector3(cos(a), 0, sin(a)) * randf_range(2.0, 9.0) * s)
			if bl:
				cc["nofx"] = true
			cc["from"] = _live_from(user, c, s)
			_fukuso(user, cc))


## --- Saiken: Nenkō Shinshoku — öne doğru yayılan sümük seli: yollar yapış yapış, değen zırh erir
static func _nenko_shinshoku(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var o = _gp(user.global_position)
	var dir = _flat(c["aim"] - o)
	var dmg: float = c["dmg"]
	var bl := _xo("saiken", "nenko_shinshoku")
	if bl:
		# karından öne akan sümük seli (model 16 → 110 m)
		_xx("saiken", "nenko_shinshoku", o, dir, s)
	else:
		LazyFx.g("BijuSaikenFX").splash(o + dir * 4.0 * s, 1.5 * s)
	Sfx.play("water", o, 0.4)
	for k in 3:
		_later(0.25 * k, user, func():
			var p = o + dir * (8.0 + k * 11.0) * s
			var c3 := _c2(c, 0.85, p)
			if bl:
				c3["nofx"] = true
			_slime(user, c3)
			for f in _hit(user, p + Vector3.UP * s, 7.0 * s, {"dmg": dmg * 0.4, "element": "suiton", "knock": 18.0, "launch": 3.0, "kind": "heavy", "dir": dir}):
				_corrode(f, 6.0, dmg * 0.05, ACID))


## --- Chōmei: Rinpun Kōsen — alanı pul tozu sisi kaplar, art arda kör eden ışık patlamaları
static func _rinpun_kosen(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var ctr = _center(user, c, 70.0 * s)
	var dmg: float = c["dmg"]
	var R = 18.0 * s
	var bl := _xo("chomei", "rinpun_kosen")
	if bl:
		# alana yağan parıltı sisi ve art arda kör eden parlamalar (Blender; model r 42 m)
		_xx("chomei", "rinpun_kosen", _gp(ctr), _flat(ctr - user.global_position), s, R / (42.0 * _xk("chomei", s)))
	else:
		_fog(ctr, R, SCALE, 0.35, 7.0)
	for k in 6:
		_later(0.25 * k, user, func():
			var a = TAU * k / 6.0
			var p = ctr + Vector3(cos(a), 0, sin(a)) * R * 0.45 + Vector3.UP * 3.0 * s
			if not bl:
				LazyFx.g("BijuChomeiFX").blind_flash(p, s * 0.85)
			for f in _hit(user, p, R * 0.4, {"dmg": dmg * 0.25, "element": "fuuton", "knock": 4.0, "kind": "light"}):
				_blind(f, 3.5))
	Sfx.play("chidori", ctr, 1.6, 0.6)


## --- Chōmei: Mushi Arashi — beş güdümlü böcek sürüsü birden
static func _mushi_arashi(user: Node3D, c: Dictionary) -> void:
	var bl := _xo("chomei", "mushi_arashi_spew")
	if bl:
		# ağızdan beş nabızda halka halka böcek çıkışı (Blender)
		_xx("chomei", "mushi_arashi_spew", c["from"], _flat(c["aim"] - user.global_position), float(c["s"]))
	for k in 5:
		_later(0.18 * k, user, func():
			var cc = _c2(c, 1.1)
			if bl:
				cc["nofx"] = true
			cc["from"] = _live_from(user, c, float(c["s"]))
			_mushi_swarm(user, cc))


## --- Gyūki: Sumi Nami — öne kopan mürekkep tsunamisi: kör eder, yavaşlatır, zemini mürekkebe boğar
static func _sumi_nami(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var o = _gp(user.global_position)
	var dir = _flat(c["aim"] - o)
	var side = dir.cross(Vector3.UP)
	var dmg: float = c["dmg"]
	var hitlist: Array = [user]
	Sfx.play("water", o, 0.35)
	var bl := _xo("gyuki", "sumi_nami")
	if bl:
		# önde kalkıp ileri koşan mürekkep duvarı, arkasında su basmış şerit (Blender; model 150 m yol)
		_xx("gyuki", "sumi_nami", o, dir, s, 36.0 * s / (150.0 * _xk("gyuki", s)))
	for i in 10:
		_later(0.06 * i, user, func():
			var p = o + dir * (4.0 + i * 3.5) * s
			for k in (0 if bl else 3):
				var q = p + side * (k - 1) * 5.0 * s
				_ink_puddle(q, s * 1.3, 8.0)
				LazyFx.g("BijuGyukiFX").ink_splash(_gp(q) + Vector3.UP * 2.0 * s, s, dir)
			for f in _hit(user, p + Vector3.UP * 2.0 * s, 8.0 * s, {"dmg": dmg * 0.3, "element": "suiton", "knock": 22.0, "launch": 4.0, "kind": "heavy", "dir": dir}, hitlist):
				hitlist.append(f)
				_blind(f, 3.0, Color(0, 0, 0, 0.85))
				f.apply_status("slow", 4.0))
	_shake(0.7)


## --- Gyūki: Hachibi Ude Rengeki — sekiz dokunaç hedefin çevresine art arda iner, yeri yarar
static func _hachi_ude(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var ctr = _center(user, c, 50.0 * s)
	var dmg: float = c["dmg"]
	var mat = _toon(Color(0.42, 0.22, 0.28))
	var bl := _xo("gyuki", "hachi_ude_crack")
	if bl:
		# sekiz darbenin her biri kendi yerinde yarık + toprak parçası (Blender; model halka 13 m)
		_xx("gyuki", "hachi_ude_crack", _gp(ctr), _flat(ctr - user.global_position), s, 6.0 * s / (13.0 * _xk("gyuki", s)))
	for k in 8:
		_later(0.16 * k, user, func():
			var a = k * 2.2
			var p = _gp(ctr + Vector3(cos(a), 0, sin(a)) * randf_range(0.0, 6.0) * s)
			var base = user.global_position + Vector3.UP * _body_h(user, c) * 0.35
			var arm = _mi(_cone(1.4 * s, 0.5 * s, 1.0, 8), mat)
			_scene().add_child(arm)
			var L = base.distance_to(p)
			arm.global_position = base.lerp(p, 0.5)
			var dv = (p - base).normalized()
			arm.basis = Basis(Quaternion(Vector3.UP, dv))
			arm.scale = Vector3(1, L * 0.05, 1)
			var tw = arm.create_tween()
			tw.tween_property(arm, "scale", Vector3(1, L, 1), 0.12)
			tw.tween_interval(0.25)
			tw.tween_property(arm, "scale", Vector3(0.6, L * 0.05, 0.6), 0.2)
			tw.tween_callback(arm.queue_free)
			_later(0.12, user, func():
				if not bl:
					LazyFx.g("BijuGyukiFX").slam(p, s)
				_hit(user, p + Vector3.UP * s, 3.2 * s, {"dmg": dmg * 0.35, "element": "raiton", "knock": 16.0, "launch": 9.0, "kind": "heavy", "hitstop": 0.06})
				Sfx.play("hit_heavy", p, 0.7)
				_shake(0.3)))


## --- Kurama: Kyūbi Bisō — dokuz kuyruk sırayla yeri döver, önündeki her şey savrulur
static func _kyubi_biso(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var o = _gp(user.global_position)
	var fwd = _flat(c["aim"] - o)
	var dmg: float = c["dmg"]
	var col: Color = c.get("col", FOX)
	for k in 9:
		_later(0.11 * k, user, func():
			var a = atan2(fwd.x, fwd.z) + (k - 4) * 0.42
			var p = _gp(o + Vector3(sin(a), 0, cos(a)) * 11.0 * s)
			if _kb(user, "kyubi_biso_impact"):
				# her kuyruk darbesi: kor çatlak yıldızı + chakra dilleri + savrulan toprak (Blender; model r 14 m)
				_xx("kurama", "kyubi_biso_impact", p, _flat(p - o), s, 4.0 * s / (14.0 * _xk("kurama", s)))
			else:
				LazyFx.g("BijuKuramaFX").tail_slam(p, col, s)
			_hit(user, p + Vector3.UP * s, 4.0 * s, {"dmg": dmg * 0.4, "element": "katon", "burn": 2.0, "knock": 35.0, "launch": 12.0, "kind": "heavy", "dir": (p - o).normalized()})
			Sfx.play("boom", p, 0.8)
			_shake(0.35))


## --- Kurama: Bijūdama Rendan — art arda üç dev Bijūdama
static func _bijudama_rendan(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	for k in 3:
		_later(0.9 * k, user, func():
			var from = _live_from(user, c, s)
			var t = _pick(user, c, 90.0 * s)
			var aim: Vector3 = (t.global_position + Vector3.UP * float(t.height) * 0.5) if t else c["aim"]
			var dir = (aim - from).normalized()
			var bk := _kb(user, "bijudama_rendan_shot")
			if _jb(user, "rendan_muzzle"):
				# her atışta ağız önünde açılıp çöken kara-kızıl dikenler (Blender)
				_xx("jubi", "rendan_muzzle", from, dir, s, 1.0)
			var bj := not bk and _jb(user, "bijudama_shot")   # On Kuyruk: kendi kara topu ve kara kubbesi
			var vis: Node3D = Node3D.new() if bk or bj else BijudamaFX.ball(1.8 * s)
			if not bk and not bj:
				BijudamaFX.gather(from, 1.8 * s, 0.4)
			var boom = func(pos: Vector3, _t: Node3D) -> void:
				var R = 10.0 * s
				if bk and _xo("kurama", "bijudama_rendan_blast"):
					# seri atış patlaması: dikey alev sütunu + koyu yumak + kırmızı halka (Blender; model R 22 m)
					_xx("kurama", "bijudama_rendan_blast", _gp(pos), _flat(dir), s, R / (22.0 * _xk("kurama", s)))
				elif bj and _xo("jubi", "bijudama_blast"):
					_xx("jubi", "bijudama_blast", _gp(pos), _flat(dir), s, R / (48.0 * _xk("jubi", s)))
				else:
					BijudamaFX.explode(pos, R)
				_hit(user, pos, R, {"dmg": float(c["dmg"]) * 1.1, "knock": 40.0, "launch": 12.0, "kind": "heavy"})
				_shake(1.2)
			var prb = _shot(user, from + dir * 1.5 * s, dir * 60.0, 1.2 * s, {"dmg": float(c["dmg"]) * 0.4, "knock": 20.0, "kind": "heavy"}, vis, boom, 0.0, 4.0)
			if bk:
				# mızrak uçlu seri top (Blender; model r 6 m)
				_xx("kurama", "bijudama_rendan_shot", vis.global_position if vis.is_inside_tree() else from, dir, s, 1.8 * s / (6.0 * _xk("kurama", s)), vis, true)
			elif bj:
				_xx("jubi", "bijudama_shot", vis.global_position if vis.is_inside_tree() else from, dir, s, 1.8 * s / (7.0 * _xk("jubi", s)), vis, true)
			else:
				BijudamaFX.launch(from + dir * 1.5 * s, dir, 1.8 * s, prb)
			Sfx.play("rasengan", from, 0.4))


# ================================================================== ON KUYRUK
## Jūbi Bijūdama: top ağızda uzun uzun toplanır (kaçmak için zaman), sonra hedefin o anki yerine atılır; düştüğü yeri siler.
static func _jubi_bijudama(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var size = 3.4 * s
	var charge = 1.8
	var from0 = _live_from(user, c, s)
	if _jb(user, "bijudama_shot"):
		_jubi_bijudama_bl(user, c, size, charge)
		return
	BijudamaFX.gather(from0, size, charge)
	var grow: Node3D = BijudamaFX.ball(size)
	_scene().add_child(grow)
	grow.global_position = from0
	grow.scale = Vector3.ONE * 0.08
	var tw = grow.create_tween()
	tw.tween_property(grow, "scale", Vector3.ONE, charge).set_ease(Tween.EASE_OUT)
	var st = {"n": 0}
	_ticker(from0, charge, 0.05, func(_n: Node3D, _el: float) -> void:
		if is_instance_valid(grow) and is_instance_valid(user):
			grow.global_position = _live_from(user, c, s))
	Sfx.play("rasengan", from0, 0.3)
	_later(charge, user, func():
		if is_instance_valid(grow):
			grow.queue_free()
		var from = _live_from(user, c, s)
		var t = null if c.get("fixed", false) else _pick(user, c, 160.0 * s)   # fixed: verilen noktaya (köy vuruşu)
		var aim: Vector3 = (t.global_position + Vector3.UP * float(t.height) * 0.5) if t else c["aim"]
		var dir = (aim - from).normalized()
		var vis = BijudamaFX.ball(size)
		var boom = func(pos: Vector3, _t: Node3D) -> void:
			var R = 17.0 * s
			BijudamaFX.explode(pos, R)
			_hit(user, pos, R, {"dmg": float(c["dmg"]) * 2.4, "knock": 55.0, "launch": 16.0, "kind": "heavy", "attacker": user})
			var g = _gp(pos)
			LazyFx.g("BijuJubiFX").crater(g, R)
			_shake(2.2)
		var prb = _shot(user, from + dir * 2.0 * s, dir * float(c.get("speed", 75.0)), 2.2 * s, {"dmg": float(c["dmg"]) * 0.6, "knock": 30.0, "kind": "heavy"}, vis, boom, 0.0, 5.0)
		BijudamaFX.launch(from + dir * 2.0 * s, dir, size, prb)
		Sfx.play("roar", from, 0.6)
		_shake(0.8))


## Jūbi'nin kendi Bijūdama'sı (Blender): on kuyruk ucundan ağza akan kızıl-siyah şeritler, kara top, kara kubbe patlaması
static func _jubi_bijudama_bl(user: Node3D, c: Dictionary, size: float, charge: float) -> void:
	var s: float = c["s"]
	var k0 := _xk("jubi", s)
	var rg = user.get("rig")
	var mp: Node3D = rg.mouth if rg != null and is_instance_valid(rg) and rg.get("mouth") != null else null
	var from0 = _live_from(user, c, s)
	if _xo("jubi", "bijudama_charge"):
		_xx("jubi", "bijudama_charge", mp.global_position if mp else from0, _fwd(user), s, 1.0, mp,   # kuyruk uçlarından akan şeritler gövde ölçüsünde
			 false, (66.0 / 30.0) / charge)
	Sfx.play("rasengan", from0, 0.3)
	_later(charge, user, func():
		var from = _live_from(user, c, s)
		var t = null if c.get("fixed", false) else _pick(user, c, 160.0 * s)
		var aim: Vector3 = (t.global_position + Vector3.UP * float(t.height) * 0.5) if t else c["aim"]
		var dir = (aim - from).normalized()
		var vis := Node3D.new()
		var boom = func(pos: Vector3, _t: Node3D) -> void:
			var R = 17.0 * s
			var g = _gp(pos)
			_xx("jubi", "bijudama_blast", g if absf(pos.y - g.y) < R * 0.5 else pos, _flat(dir), s, R / (48.0 * k0))
			_hit(user, pos, R, {"dmg": float(c["dmg"]) * 2.4, "knock": 55.0, "launch": 16.0, "kind": "heavy", "attacker": user})
			_shake(2.2)
		_shot(user, from + dir * 2.0 * s, dir * float(c.get("speed", 75.0)), 2.2 * s, {"dmg": float(c["dmg"]) * 0.6, "knock": 30.0, "kind": "heavy"}, vis, boom, 0.0, 5.0)
		_xx("jubi", "bijudama_shot", vis.global_position if vis.is_inside_tree() else from, dir, s, size / (7.0 * k0), vis, true)
		Sfx.play("roar", from, 0.6)
		_shake(0.8))


## Shinju no Ne (kanon: Shinju'nun kökleri savaş alanına yayılıp ninjaları sarar, chakralarını emer). Kökler kullanıcının
## dibinden fışkırır, en yakın 4 düşmana yay çizerek uzanır, sarar (bağ), her yarım saniyede chakra emer ve kullanıcıya verir.
static func _shinju_ne(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var rng := 22.0 * maxf(1.0, s)
	var base := _gp(user.global_position)
	var foes := _foes(user, user.global_position, rng)
	foes.sort_custom(func(a, b): return a.global_position.distance_to(base) < b.global_position.distance_to(base))
	var jb := _jb(user, "shinju_bloom")
	if jb:
		# avuçlar yere vurunca gövdenin çevresinden pençe gibi kavislenen kalın Shinju kökleri (Blender; model r 45-95 m)
		_xx("jubi", "shinju_bloom", base, _fwd(user), s, rng / (95.0 * _xk("jubi", s)))
	if foes.is_empty() and not jb:   # hedef yoksa önündeki yeri kökler deler
		var fw := _fwd(user)
		for k in 3:
			var to := _gp(base + fw.rotated(Vector3.UP, (k - 1) * 0.4) * 8.0 * maxf(1.0, s)) + Vector3.UP
			LazyFx.g("BijuJubiFX").root(base + fw * 0.8, to, 0.22 * maxf(1.0, s), 0.35, 0.6)
	Sfx.play("earth", base, 0.7)
	_shake(0.4)
	for f in foes.slice(0, 4):
		var tgt: Node3D = f
		var to := tgt.global_position + Vector3.UP * minf(1.0, float(tgt.height) * 0.5)
		var from := base + (tgt.global_position - base).normalized() * 0.8
		var dist := from.distance_to(to)
		var gt := clampf(dist / 30.0, 0.2, 0.6)
		if jb and _xo("jubi", "shinju_root"):
			# tek kök yerden fışkırıp kemer çizer, hedefe sarılıp sıkar (Blender; model hedef 30 m önde)
			_xx("jubi", "shinju_root", _gp(from), _flat(to - from), s, maxf(1.0, dist) / (30.0 * _xk("jubi", s)))
		else:
			LazyFx.g("BijuJubiFX").root(from, to, 0.22 * maxf(1.0, s), gt, 2.0)
		_later(gt, user, func():
			if not is_instance_valid(tgt) or tgt.is_dead():
				return
			_hit(user, to, 1.2, {"dmg": float(c["dmg"]) * 0.9, "knock": 0.0, "kind": "heavy", "attacker": user})
			_bind(tgt, 2.0)
			for k in 4:   # emme: 4 x yarım saniye
				_later(0.5 * (k + 1), user, func():
					if not is_instance_valid(tgt) or tgt.is_dead():
						return
					var take: float = minf(float(tgt.get("chakra") if tgt.get("chakra") != null else 0.0), float(tgt.get("max_chakra") if tgt.get("max_chakra") != null else 100.0) * 0.07)
					if take > 0.0:
						tgt.set("chakra", float(tgt.get("chakra")) - take)
						if user.get("chakra") != null and user.get("max_chakra") != null:
							user.set("chakra", minf(float(user.get("max_chakra")), float(user.get("chakra")) + take))
						Combat.popup_text(tgt.global_position + Vector3.UP * (float(tgt.height) + 0.6), "-%d chakra" % int(take), Color(0.75, 0.85, 1.0))))


## Jūbi Gōwan (kanon: On Kuyruk dev kollarıyla yeri ezer, müttefik ordusunu savurur): hedefin üstünde gölge belirir (kaçılabilir),
## kol gökten iner, yumruk yere çakılınca yer çöker, çevre savrulur
static func _jubi_gowan(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var at := _center(user, c, 45.0 * maxf(1.0, s))
	var R := 6.0 * maxf(1.0, s)
	var ks := maxf(0.38, s * 0.4)
	var warn := 0.55
	var jb := _jb(user, "gowan_arm")
	if jb:
		# yerde kararan gölge + gökten inen kendi teninde dev kol, yumruk 16. karede yere (Blender; model gölge r 22 m)
		var k0 := _xk("jubi", s)
		var gs := R / (22.0 * k0)
		if _xo("jubi", "gowan_mark"):
			_xx("jubi", "gowan_mark", at, _flat(at - user.global_position), s, gs, null, false, (16.0 / 30.0) / warn)
		_xx("jubi", "gowan_arm", at, _flat(at - user.global_position), s, gs, null, false, (16.0 / 30.0) / warn)
	else:
		LazyFx.g("BijuJubiFX").pre_strike(at, maxf(1.0, s))
		LazyFx.g("BijuJubiFX").arm(at, ks, warn, 0.45)
	_later(warn, user, func():
		if not jb:
			LazyFx.g("BijuJubiFX").crater(at, R)
			LazyFx.g("BijuJubiFX").quake(at, maxf(1.0, s))
		_hit(user, at + Vector3.UP, R, {"dmg": float(c["dmg"]) * 1.6, "knock": 24.0, "launch": 9.0, "kind": "heavy", "attacker": user})
		_shake(1.0)
		Sfx.play("boom", at, 0.7))



## Tenpenchii (kanon, ref refs/jubi/Ten-Tails__Tenpenchii_Anime_1): gök kararır, mavi-beyaz yıldırımlar art arda düşer, hortum
## sütunları gezer, yer sarsılıp yarılır, moloz uçuşur. Yıldırımın düşeceği yer kısa süre önce yerde parlar (kaçılabilir).
static func _tenpenchii(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var tg = _pick(user, c, 200.0 * s)
	var center = _gp(tg.global_position if tg else c["aim"])
	var R = 30.0 * s
	var dur = 9.0
	var dmg: float = c["dmg"]
	_tint(Color(0.08, 0.07, 0.16, 0.5), dur)
	Sfx.play("thunder", center, 0.8)
	_shake(1.0)
	var jb := _jb(user, "tenpenchii_sky")
	var k0 := _xk("jubi", s)
	if jb:
		# gökte ters dönen koyu mor girdap (Blender; model r 380 m), teknik süresince
		_free_after(_xx("jubi", "tenpenchii_sky", center, _fwd(user), s, R * 3.0 / (380.0 * k0), null, true), dur)
	# hortum sütunları: hedefin çevresinde dolanır, içine alanı savurur
	var twisters: Array = []
	for k in 3:
		twisters.append({"a": TAU * k / 3.0 + randf(), "r": R * randf_range(0.35, 0.7), "w": randf_range(0.35, 0.6) * (1.0 if k % 2 == 0 else -1.0)})
	_ticker(center, dur, 0.3, func(_n: Node3D, el: float) -> void:
		if not is_instance_valid(user):
			return
		var live = _pick(user, c, 200.0 * s)
		var near: Vector3 = _gp(live.global_position) if live else center
		# yıldırım: yarısı hedefin dibine, yarısı alana rastgele; önce yerde parıltı, 0.45 sn sonra düşer
		for q in 2:
			var a = randf() * TAU
			var at = _gp((near if q == 0 else center) + Vector3(cos(a), 0, sin(a)) * (randf_range(0.0, 5.0 * s) if q == 0 else randf_range(0.0, R)))
			if jb and _xo("jubi", "tenpenchii_bolt"):
				# yerde uyarı kıvılcımı, 0.45 sn sonra gökten zikzak yıldırım (Blender)
				_xx("jubi", "tenpenchii_bolt", at, Vector3.FORWARD, s, 3.2 * s / (16.0 * k0))
			else:
				LazyFx.g("BijuJubiFX").pre_strike(at + Vector3.UP * 0.3, s)
			_later(0.45, user, func():
				if not jb:
					LazyFx.g("BijuJubiFX").bolt(at + Vector3(randf_range(-6, 6), 70.0, randf_range(-6, 6)), at, 0.9 * s)
				_hit(user, at + Vector3.UP * s, 3.2 * s, {"dmg": dmg * 0.9, "element": "raiton", "knock": 14.0, "launch": 6.0, "kind": "heavy", "stun": 0.5, "attacker": user})
				Sfx.play("thunder", at, 0.5, 0.25)
				_shake(0.5))
		# hortumlar
		for tw in twisters:
			tw["a"] = float(tw["a"]) + float(tw["w"]) * 0.3
			var tp = _gp(center + Vector3(cos(float(tw["a"])), 0, sin(float(tw["a"]))) * float(tw["r"]))
			if jb and _xo("jubi", "tenpenchii_tornado"):
				# gezen hortum (Blender; model taban r 8 m), oyun yerini her adımda taşır
				if not tw.has("n") or not is_instance_valid(tw["n"]):
					tw["n"] = _xx("jubi", "tenpenchii_tornado", tp, Vector3.FORWARD, s, 3.2 * s / (8.0 * k0), null, true)
					_free_after(tw["n"], dur - el)
				else:
					(tw["n"] as Node3D).global_position = tp
			else:
				LazyFx.g("BijuJubiFX").tornado(tp, 3.2 * s, 16.0 * s, 0.55)
			for f in _foes(user, tp + Vector3.UP * 2.0 * s, 4.2 * s):
				f.take_hit({"dmg": dmg * 0.25, "element": "fuuton", "knock": 6.0, "launch": 9.0, "kind": "heavy", "attacker": user, "dir": Vector3.UP})
		# deprem: 1.5 sn'de bir yer yarılır
		if fmod(el, 1.5) < 0.3:
			var a2 = randf() * TAU
			var qp = _gp(near + Vector3(cos(a2), 0, sin(a2)) * randf_range(0.0, 8.0 * s))
			if jb and _xo("jubi", "tenpenchii_quake"):
				# zikzak yarıklar + kalkan kaya levhaları (Blender; model 60 m)
				_xx("jubi", "tenpenchii_quake", qp, Vector3.FORWARD.rotated(Vector3.UP, a2), s, 5.0 * s / (60.0 * k0) * 2.0)
			else:
				LazyFx.g("BijuJubiFX").quake(qp, s)
			for f in _foes(user, qp + Vector3.UP, 5.0 * s):
				if f.has_method("is_on_floor") and f.is_on_floor():
					f.take_hit({"dmg": dmg * 0.4, "element": "doton", "knock": 4.0, "launch": 8.0, "kind": "heavy", "attacker": user})
			_shake(0.9))


# ================================================================== canavara özgü pençe / vuruş
## Tam dönüşüm sol tık ve boss pençesi: element + canavarın izi (kum, mavi alev, mercan, lav, buhar, asit, rüzgar bıçağı, mürekkep, tilki ateşi)
static func melee(user: Node3D, id: String, pt: Vector3, r: float, dmg: float, dir: Vector3) -> Array:
	var m: Array = MELEE.get(id, MELEE["kurama"])
	var col: Color = m[1]
	var info = {"dmg": dmg, "element": m[0], "knock": 30.0, "launch": 6.0, "kind": "heavy", "dir": dir, "hitstop": 0.08}
	match String(m[2]):
		"burn":
			info["burn"] = 3.0
		"shock":
			info["stun"] = 0.5
	var hits = _hit(user, pt, r, info)
	if r >= 5.0:   # dev pençe: doğası ateş olsa da gövdenin ağırlığı yapıyı yıkar (ateş yalnız yakıyordu)
		WorldDamage.impact(pt - Vector3.UP * 2.5, r, {"dmg": r * 12.0, "kind": "heavy", "attacker": user})
	var s = r / 3.0
	match String(m[2]):
		"sand":
			LazyFx.g("BijuShukakuFX").sand_fall(pt, s, 20)
		"burn":
			_claw_marks(pt, dir, s * 0.8, "blue" if id == "matatabi" else "fire")
		"coral":
			LazyFx.g("BijuIsobuFX").splash(pt, 1.2 * s)
			for k in 3:
				_coral(_gp(pt + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * r * 0.6), r * 0.6, 3.0, CORAL if k % 2 else CORAL2)
		"steam":
			_steam_cloud(pt, s * 0.6, r * 0.6, 1.2)
		"acid":
			LazyFx.g("BijuSaikenFX").acid_pop(pt, s)
			for f in hits:
				_corrode(f, 3.0, dmg * 0.04, ACID)
		"wind":
			for k in 3:
				LazyFx.g("BijuChomeiFX").wing_gust(pt + dir * k * r * 0.4, s, dir)
		"ink":
			LazyFx.g("BijuGyukiFX").ink_splash(pt, s, dir)
			for f in hits:
				f.apply_status("slow", 2.0)
		"shock":
			LazyFx.g("BijuJubiFX").shock(pt, s)
	LazyFx.g("BeastFX").paw_hit(pt, col, maxf(0.6, s * 0.5))
	return hits


## Canavar için hazır seçim: mesafeye göre uygun teknik (boss/düşman jinchūriki yapay zekâsı)
static func pick_key(id: String, dist: float, s: float) -> String:
	var l = techs(id)
	if l.is_empty():
		return ""
	var now = Time.get_ticks_msec()
	var epics = l.filter(func(t): return t.get("epic", false))
	if not epics.is_empty() and now - int(_epic_t.get(id, -100000)) > 14000 and randf() < 0.45:
		_epic_t[id] = now
		return String(epics.pick_random()["key"])
	l = l.filter(func(t): return not t.get("epic", false))
	var near_keys = ["neko_pounce", "shell_roll", "horn_ram", "steam_burst", "yoton_yoroi", "suna_tate", "tako_bunshin", "slime", "biju_hoko", "funkatsu", "daibyo_sogeki", "hiso", "kagenade", "yoken_rengeki", "tsunoori", "fungokyaku", "joki_no_yoroi", "mushikui", "tsuno_tsuki", "hachibi_kaiten", "kyubi_soga"]
	var opts = []
	for t in l:
		var k: String = t["key"]
		if dist < 10.0 * s and k in near_keys:
			opts += [k, k]
		else:
			opts.append(k)
	return opts.pick_random()
