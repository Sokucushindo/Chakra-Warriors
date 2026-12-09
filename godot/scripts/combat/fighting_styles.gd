class_name FightingStyles
extends RefCounted
## Dövüş tarzları: silahsızken düz vuruş kombosu klan/yol/bijūya göre değişir (KeyedCombos anahtar kombosu "style_<id>").
## Oyuncu Ustalık sekmesinde ◀ ▶ ile seçer (profile "fight_style"); düşman/NPC klanının tarzıyla dövüşür (aynı kombo, aynı etkiler).
## Kaynak: "clan:<id>" (o klandan olmak), "path:<id>" (yolda ilerlemek), "jin:<bijū>" (jinchūriki), "eye:<göz>",
## "kg:<doğa>" (klansız kekkei genkai: kan soyu, Jinton usta-çırak, Mokuton hücre nakli — doğa bedende uyanmışsa).

## range: "yakın" / "orta" / "uzak" (animeye göre); stop: düşmanın rakibe yanaştığı mesafe (uzakçı yanaşmaz, oradan atar)
const STYLES := {
	"juken": {"name": "Jūken — Yumuşak Yumruk", "key": "style_juken", "src": "clan:hyuga", "range": "yakın", "stop": 1.6,
		"desc": "Saf taijutsu, jutsu yok — Neji / Hinata gibi dövüşür: öndeki elle direkt, arka elle direkt, karına saplama, alçak kroşe, ön tekme; bitiriş aparkat rakibi savurur."},
	"akimichi": {"name": "Baika Kenpō — Akimichi", "key": "style_akimichi", "src": "clan:akimichi", "range": "yakın", "stop": 1.6,
		"desc": "Saf taijutsu, jutsu yok — Chōji gibi dövüşür: arka elle direkt, kroşe, alçak kroşe, itme tekmesi, döner tekme; bitiriş aparkat rakibi savurur."},
	"inuzuka": {"name": "Shikyaku — Dört Ayak", "key": "style_inuzuka", "src": "clan:inuzuka", "range": "yakın", "stop": 1.6,
		"desc": "Saf taijutsu, jutsu yok — Kiba gibi dövüşür: kroşe, alçak kroşe, ters yumruk, yay çizen tekme, geri dönerek yarım ay tekme; bitiriş akrobatik tekme rakibi uçurur."},
	"kaguya": {"name": "Shikotsumyaku Dansları — Kaguya", "key": "style_kaguya", "src": "clan:kaguya", "range": "yakın", "stop": 1.6,
		"desc": "Saf taijutsu, jutsu yok — Kimimaro gibi dövüşür: yay çizen tekme, dönerek kamçı tekme, öndeki bacakla yan tekme, yüksek döner tekme, geri tekme; bitiriş dönerek geri tekme rakibi uçurur."},
	"uchiha": {"name": "Uchiha-ryū — Taijutsu", "key": "style_uchiha", "src": "clan:uchiha", "range": "yakın", "stop": 1.6,
		"desc": "Saf taijutsu, jutsu yok: Sharingan'ın okuduğu açığa karşılık — öndeki elle ters yumruk (Mikiri Uraken), karşılık direkti, arka bacakla yan tekme, böğre döner tekme, sert geri tekme; bitiriş Shishi Rendan'ın topuk inişi (Shishi Otoshi) rakibi yere serer."},
	"hozuki": {"name": "Suika — Hōzuki", "key": "style_hozuki", "src": "clan:hozuki", "range": "yakın", "stop": 1.6,
		"desc": "Saf taijutsu, jutsu yok — Suigetsu gibi dövüşür: öndeki elle direkt, kroşe, ön tekme, döner tekme, aparkat; bitiriş aynı bacakla çift tekme rakibi uçurur."},
	"aburame": {"name": "Kikaichū — Aburame", "key": "style_aburame", "src": "clan:aburame", "range": "yakın", "stop": 1.6,
		"desc": "Saf taijutsu, jutsu yok — Shino gibi dövüşür: öndeki elle direkt, arka elle direkt, ön tekme, itme tekmesi, karına saplama; bitiriş yan tekme rakibi savurur."},
	"jugo": {"name": "Senninka — Jūgo", "key": "style_jugo", "src": "clan:jugo", "range": "yakın", "stop": 1.6,
		"desc": "Saf taijutsu, jutsu yok — Jūgo gibi dövüşür: kroşe, aparkat, gövdeye kroşe, döner tekme, topuk inişi; bitiriş itme tekmesi rakibi savurur."},
	"yuki": {"name": "Hyōton — Yuki", "key": "style_yuki", "src": "clan:yuki", "range": "yakın", "stop": 1.6,
		"desc": "Saf taijutsu, jutsu yok — Haku gibi dövüşür: ön tekme, yay çizen tekme, böğre tekme, öndeki bacakla yan tekme, geri dönerek yarım ay tekme; bitiriş güçlü yüksek tekme rakibi uçurur."},
	"sabaku": {"name": "Suna — Sabaku", "key": "style_sabaku", "src": "sand:suna", "range": "yakın", "stop": 1.6,
		"desc": "Saf taijutsu, jutsu yok — Gaara gibi dövüşür: arka elle direkt, aparkat, itme tekmesi, yan tekme, geri tekme; bitiriş ön tekme rakibi savurur."},
	"sakin": {"name": "Sakin — Altın Kum (Rasa)", "key": "style_sakin", "src": "sand:sakin", "range": "yakın", "stop": 1.6,
		"desc": "Saf taijutsu, jutsu yok — Rasa gibi dövüşür: arka elle direkt, gövdeye kroşe, itme tekmesi, yan tekme, döner tekme; bitiriş geri tekme rakibi savurur."},
	"satetsu": {"name": "Satetsu — Demir Kum (Üçüncü Kazekage)", "key": "style_satetsu", "src": "sand:satetsu", "range": "yakın", "stop": 1.6,
		"desc": "Saf taijutsu, jutsu yok — Üçüncü Kazekage gibi dövüşür: arka elle direkt, kroşe, ön tekme, arka bacakla böğre tekme, yan tekme; bitiriş dönerek geri tekme rakibi uçurur."},
	"uzumaki": {"name": "Kongō Fūsa — Uzumaki", "key": "style_uzumaki", "src": "clan:uzumaki", "range": "yakın", "stop": 1.6,
		"desc": "Saf taijutsu, jutsu yok — Naruto gibi dövüşür: öndeki elle direkt, arka elle direkt, kroşe, ön tekme, döner tekme; bitiriş aparkat rakibi uçurur."},
	"yotsuki": {"name": "Raiton Nintai — Yotsuki", "key": "style_yotsuki", "src": "clan:yotsuki", "range": "yakın", "stop": 1.6,
		"desc": "Saf taijutsu, jutsu yok — Raikage A gibi dövüşür: arka elle direkt, kroşe, itme tekmesi, döner tekme, aparkat; bitiriş topuk inişi rakibi yere serer."},
	"yilan": {"name": "Sen'eijashu — Yılan Taijutsu", "key": "style_yilan", "src": "path:yilan", "range": "yakın", "stop": 1.6,
		"desc": "Orochimaru'nun esnek bedeni (Jūnan Kaizō), yılan yok: alçak, kıvrılan gövdeyle açık elle karına saplama (Hebi Kiba), kamçı kroşe, yay çizen dış tekme, böğre döner tekme, geri dönerek kamçı tekme; bitiriş akrobatik Ōja-geri rakibi uçurur."},
	"gama": {"name": "Gama Sennin — Kurbağa", "key": "style_gama", "src": "path:gama", "range": "yakın", "stop": 1.6,
		"desc": "Saf taijutsu, jutsu yok — Jiraiya gibi dövüşür: arka elle direkt, alçak kroşe, yan tekme, döner tekme, itme tekmesi; bitiriş topuk inişi rakibi yere serer."},
	"chidori": {"name": "Chidori — Şimşek Kılıcı", "key": "style_chidori", "src": "path:chidori", "range": "yakın", "stop": 1.6,
		"desc": "Saf taijutsu, jutsu yok — Sasuke (Shippūden) gibi dövüşür: ters yumruk, arka elle direkt, yüksek döner tekme, geri dönerek yarım ay tekme, öndeki bacakla yan tekme; bitiriş aynı bacakla çift tekme rakibi uçurur."},
	"hiraishin": {"name": "Hiraishin — Uçan Yıldırım", "key": "style_hiraishin", "src": "path:hiraishin", "range": "yakın", "stop": 1.6,
		"desc": "Saf taijutsu, jutsu yok — Minato gibi dövüşür: öndeki elle direkt, aparkat, böğre tekme, geri tekme, ön tekme; bitiriş dönerek geri tekme rakibi uçurur; hızlı adımlarla rakibin arkasına / yanına geçer (Hiraishin hızı, bıçak yok)."},
	"tip": {"name": "Iryō Ninjutsu — Şifacı", "key": "style_tip", "src": "path:tip", "range": "yakın", "stop": 1.6,
		"desc": "Saf taijutsu, jutsu yok — Tsunade gibi dövüşür: arka elle direkt, kroşe, aparkat, itme tekmesi, döner tekme; bitiriş topuk inişi rakibi yere serer."},
	"kakuzu": {"name": "Jiongu — Toprak Kini", "key": "style_kakuzu", "src": "path:kakuzu", "range": "yakın", "stop": 1.6,
		"desc": "Saf taijutsu, jutsu yok — Kakuzu gibi dövüşür: arka elle direkt, aparkat, gövdeye kroşe, itme tekmesi, yan tekme; bitiriş geri tekme rakibi savurur."},
	"jashin": {"name": "Jashin Ayini", "key": "style_jashin", "src": "path:jashin", "need_item": "uc_tirpan", "range": "yakın-orta", "stop": 3.0,
		"desc": "Hidan'ın yolu: kabloyla fırlayıp geri dönen üç bıçaklı tırpan ve kara mızrak rakibin kanını alır, tırpan savuruşu çevreyi biçer; kan aldıysan ayağınla Jashin çemberini çizersin — çemberdeyken kendi bacağına ve kalbine sapladığın mızrağın yarasını lanetli rakip alır (kendi canından bedel)."},
	"hachibi": {"name": "Hachibi — Ritim ve Mürekkep", "key": "style_hachibi", "src": "path:hachibi", "range": "yakın", "stop": 1.6,
		"desc": "Saf taijutsu, jutsu yok — Killer B gibi dövüşür: kroşe, döner tekme, akrobatik tekme, dönerek kamçı tekme, aynı bacakla çift tekme; bitiriş güçlü yüksek tekme rakibi uçurur."},
	"silah": {"name": "Buki Kuchiyose — Silah Ustası", "key": "style_silah", "src": "path:silah", "range": "yakın", "stop": 1.6,
		"desc": "Saf taijutsu, jutsu yok — Tenten gibi dövüşür: öndeki elle direkt, ön tekme, böğre tekme, yay çizen tekme, öndeki bacakla yan tekme; bitiriş geri dönerek yarım ay tekme rakibi uçurur."},
	"jin_shukaku": {"name": "Shukaku — Kum Canavarı", "key": "style_jin_shukaku", "src": "jin:shukaku", "range": "yakın", "stop": 1.6,
		"desc": "Saf taijutsu, jutsu yok — Gaara (Shukaku) gibi dövüşür: kroşe, aparkat, gövdeye kroşe, döner tekme, itme tekmesi; bitiriş topuk inişi rakibi yere serer."},
	"jin_matatabi": {"name": "Matatabi — Mavi Alev Kedisi", "key": "style_jin_matatabi", "src": "jin:matatabi", "range": "yakın", "stop": 1.6,
		"desc": "Saf taijutsu, jutsu yok — Yugito gibi dövüşür: ters yumruk, alçak kroşe, yay çizen tekme, dönerek kamçı tekme, akrobatik tekme; bitiriş güçlü yüksek tekme rakibi uçurur."},
	"jin_isobu": {"name": "Isobu — Mercan ve Sis", "key": "style_jin_isobu", "src": "jin:isobu", "range": "yakın", "stop": 1.6,
		"desc": "Saf taijutsu, jutsu yok — Yagura gibi dövüşür: öndeki elle direkt, arka elle direkt, itme tekmesi, yan tekme, ön tekme; bitiriş geri tekme rakibi savurur."},
	"jin_son_goku": {"name": "Son Gokū — Yōton", "key": "style_jin_son_goku", "src": "jin:son_goku", "range": "yakın", "stop": 1.6,
		"desc": "Saf taijutsu, jutsu yok — Rōshi gibi dövüşür: arka elle direkt, kroşe, aparkat, gövdeye kroşe, itme tekmesi; bitiriş topuk inişi rakibi yere serer."},
	"jin_kokuo": {"name": "Kokuō — Futton Tekmeleri", "key": "style_jin_kokuo", "src": "jin:kokuo", "range": "yakın", "stop": 1.6,
		"desc": "Saf taijutsu, jutsu yok — Han gibi dövüşür: ön tekme, döner tekme, yan tekme, yüksek döner tekme, geri tekme; bitiriş dönerek geri tekme rakibi uçurur."},
	"jin_saiken": {"name": "Saiken — Köpük ve Asit", "key": "style_jin_saiken", "src": "jin:saiken", "range": "yakın", "stop": 1.6,
		"desc": "Saf taijutsu, jutsu yok — Utakata gibi dövüşür: yay çizen tekme, ön tekme, öndeki bacakla yan tekme, böğre tekme, geri dönerek yarım ay tekme; bitiriş itme tekmesi rakibi savurur."},
	"jin_chomei": {"name": "Chōmei — Kanat ve Pul Tozu", "key": "style_jin_chomei", "src": "jin:chomei", "range": "yakın", "stop": 1.6,
		"desc": "Saf taijutsu, jutsu yok — Fū gibi dövüşür: ön tekme, yay çizen tekme, akrobatik tekme, dönerek kamçı tekme, aynı bacakla çift tekme; bitiriş güçlü yüksek tekme rakibi uçurur."},
	"jin_gyuki": {"name": "Gyūki — Canavar Örtüsü", "key": "style_jin_gyuki", "src": "jin:gyuki", "range": "yakın", "stop": 1.6,
		"desc": "Saf taijutsu, jutsu yok — Killer B (Gyūki) gibi dövüşür: arka elle direkt, kroşe, döner tekme, akrobatik tekme, aynı bacakla çift tekme; bitiriş aparkat rakibi uçurur."},
	"jubi": {"name": "Jūbi no Jinchūriki — On Kuyruk", "key": "style_jubi", "src": "jubi:host", "range": "yakın", "stop": 1.6,
		"desc": "Saf taijutsu, jutsu yok — Madara / Obito gibi dövüşür: ters yumruk, arka elle direkt, yan tekme, yüksek döner tekme, geri tekme; bitiriş dönerek geri tekme rakibi savurur."},
	"jin_kurama": {"name": "Kurama — Tilki Örtüsü", "key": "style_jin_kurama", "src": "jin:kurama", "range": "yakın", "stop": 1.6,
		"desc": "Saf taijutsu, jutsu yok — Naruto (Kurama) gibi dövüşür: öndeki elle direkt, kroşe, aparkat, döner tekme, ön tekme; bitiriş aynı bacakla çift tekme rakibi uçurur."},
	"rinnegan": {"name": "Rikudō — Rinnegan", "key": "style_rinnegan", "src": "eye:rinnegan", "range": "yakın", "stop": 1.6,
		"desc": "Saf taijutsu, jutsu yok — Pain (Tendō) gibi dövüşür: arka elle direkt, karına saplama, yan tekme, geri tekme, böğre tekme; bitiriş itme tekmesi rakibi savurur."},
	"kagit": {"name": "Shikigami no Mai — Kâğıt", "key": "style_kagit", "src": "path:kagit", "range": "yakın", "stop": 1.6,
		"desc": "Saf taijutsu, jutsu yok — Konan gibi dövüşür: ön tekme, yay çizen tekme, öndeki bacakla yan tekme, geri dönerek yarım ay tekme, böğre tekme; bitiriş güçlü yüksek tekme rakibi uçurur."},
	"sumi": {"name": "Chōjū Giga — Sumi", "key": "style_sumi", "src": "path:sumi", "range": "yakın", "stop": 1.6,
		"desc": "Saf taijutsu, jutsu yok — Sai gibi dövüşür: öndeki elle direkt, ters yumruk, ön tekme, öndeki bacakla yan tekme, arka bacakla böğre tekme; bitiriş dönerek geri tekme rakibi uçurur."},
	"akasuna": {"name": "Kugutsu no Jutsu — Akasuna", "key": "style_akasuna", "src": "path:akasuna", "range": "yakın", "stop": 1.6,
		"desc": "Saf taijutsu, jutsu yok — Sasori gibi dövüşür: öndeki elle direkt, karına saplama, ön tekme, itme tekmesi, yan tekme; bitiriş geri tekme rakibi savurur."},
	"kil": {"name": "Bakuton Geijutsu — Patlayıcı Kil", "key": "style_kil", "src": "path:kil", "range": "yakın", "stop": 1.6,
		"desc": "Saf taijutsu, jutsu yok — Deidara gibi dövüşür: öndeki elle direkt, arka elle direkt, ön tekme, döner tekme, yan tekme; bitiriş dönerek kamçı tekme rakibi uçurur."},
	"kapi": {"name": "Gōken — Sekiz Kapı", "key": "style_kapi", "src": "path:kapi", "range": "yakın", "stop": 1.6,
		"desc": "Gai ve Lee'nin sert yumruğu: döner Konoha Senpū, alçak Reppū, rakibi havaya kaldıran Shōfū, peşinden sıçrayıp topuk inişi (Kage Buyō); kapılar açılınca alevli yumruk yağmuru (Asakujaku) ve bitiriş kaplan başı hava basıncı (Hirudora)."},
	"nara": {"name": "Kagemane-ryū — Nara", "key": "style_nara", "src": "clan:nara", "range": "yakın", "stop": 1.6,
		"desc": "Saf taijutsu, jutsu yok — Shikamaru gibi dövüşür: öndeki elle direkt, arka elle direkt, itme tekmesi, ön tekme, alçak kroşe; bitiriş yan tekme rakibi savurur."},
	"hatake": {"name": "Hatake-ryū — Hatake", "key": "style_hatake", "src": "clan:hatake", "range": "yakın", "stop": 1.6,
		"desc": "Saf taijutsu, jutsu yok — Kakashi gibi dövüşür: öndeki elle direkt, alçak süpürme, yüksek döner tekme, geri tekme, yan tekme; bitiriş dönerek geri tekme rakibi uçurur."},
	"sarutobi": {"name": "Sarutobi-ryū — Sarutobi", "key": "style_sarutobi", "src": "clan:sarutobi", "range": "yakın", "stop": 1.6,
		"desc": "Saf taijutsu, jutsu yok — Asuma / Hiruzen gibi dövüşür: öndeki elle direkt, arka elle direkt, kroşe, aparkat, gövdeye kroşe; bitiriş döner tekme rakibi uçurur."},
	"senju": {"name": "Senju-ryū — Senju", "key": "style_senju", "src": "clan:senju", "range": "yakın", "stop": 1.6,
		"desc": "Saf taijutsu, jutsu yok — Hashirama gibi dövüşür: arka elle direkt, kroşe, ön tekme, döner tekme, aparkat; bitiriş topuk inişi rakibi yere serer."},
	"kurosuki": {"name": "Raikō — Kurosuki", "key": "style_kurosuki", "src": "clan:kurosuki", "range": "yakın", "stop": 1.6,
		"desc": "Saf taijutsu, jutsu yok — Raiga gibi dövüşür: kroşe, aparkat, döner tekme, topuk inişi, yan tekme; bitiriş itme tekmesi rakibi savurur."},
	"iburi": {"name": "Kemuri Kenpō — Iburi", "key": "style_iburi", "src": "clan:iburi", "range": "yakın", "stop": 1.6,
		"desc": "Saf taijutsu, jutsu yok — Iburi ninjası gibi dövüşür: arka elle direkt, karına saplama, ön tekme, yay çizen tekme, yan tekme; bitiriş geri tekme rakibi uçurur."},
	"kamizuru": {"name": "Hachi Tsukai — Kamizuru", "key": "style_kamizuru", "src": "clan:kamizuru", "range": "yakın", "stop": 1.6,
		"desc": "Saf taijutsu, jutsu yok — Kamizuru ninjası gibi dövüşür: öndeki elle direkt, kroşe, ön tekme, yay çizen tekme, öndeki bacakla yan tekme; bitiriş geri dönerek yarım ay tekme rakibi uçurur."},
	# klansız kekkei genkai (kan soyu / usta-çırak / hücre nakli): "kg:<doğa>" — o doğa bedeninde uyanmışsa
	"ranton": {"name": "Ranton — Fırtına Işını", "key": "style_ranton", "src": "kg:ranton", "range": "yakın", "stop": 1.6,
		"desc": "Saf taijutsu, jutsu yok — Darui gibi dövüşür: arka elle direkt, alçak kroşe, yan tekme, geri tekme, döner tekme; bitiriş itme tekmesi rakibi savurur."},
	"yoton": {"name": "Yōton — Lav ve Kireç", "key": "style_yoton", "src": "kg:yoton", "range": "yakın", "stop": 1.6,
		"desc": "Saf taijutsu, jutsu yok — Kurotsuchi gibi dövüşür: arka elle direkt, kroşe, itme tekmesi, döner tekme, aparkat; bitiriş topuk inişi rakibi yere serer."},
	"bakuton": {"name": "Bakuton — Jiraiken", "key": "style_bakuton", "src": "kg:bakuton", "range": "yakın", "stop": 1.6,
		"desc": "Saf taijutsu, jutsu yok — Gari gibi dövüşür: öndeki elle direkt, arka elle direkt, kroşe, aparkat, gövdeye kroşe; bitiriş itme tekmesi rakibi savurur."},
	"shakuton": {"name": "Shakuton — Kavurucu Küreler", "key": "style_shakuton", "src": "kg:shakuton", "range": "yakın", "stop": 1.6,
		"desc": "Saf taijutsu, jutsu yok — Pakura gibi dövüşür: ön tekme, yay çizen tekme, öndeki bacakla yan tekme, böğre tekme, geri dönerek yarım ay tekme; bitiriş geri tekme rakibi uçurur."},
	"shoton": {"name": "Shōton — Kristal Kılıç", "key": "style_shoton", "src": "kg:shoton", "range": "yakın", "stop": 1.6,
		"desc": "Saf taijutsu, jutsu yok — Guren gibi dövüşür: ön tekme, böğre tekme, öndeki bacakla yan tekme, yay çizen tekme, dönerek kamçı tekme; bitiriş itme tekmesi rakibi savurur."},
	"jinton": {"name": "Jinton — Toz Küpü", "key": "style_jinton", "src": "kg:jinton", "range": "yakın", "stop": 1.6,
		"desc": "Saf taijutsu, jutsu yok — Ōnoki gibi dövüşür: karına saplama, ters yumruk, ön tekme, yay çizen tekme, öndeki bacakla yan tekme; bitiriş itme tekmesi rakibi savurur."},
	"mokuton": {"name": "Mokuton — Yamato Tarzı", "key": "style_mokuton", "src": "kg:mokuton", "range": "yakın", "stop": 1.6,
		"desc": "Saf taijutsu, jutsu yok — Yamato gibi dövüşür: öndeki elle direkt, arka elle direkt, ön tekme, yan tekme, arka bacakla böğre tekme; bitiriş geri tekme rakibi uçurur."},
	"koton": {"name": "Kōton — Çelik Yumruk", "key": "style_koton", "src": "kg:koton", "range": "yakın", "stop": 1.6,
		"desc": "Saf taijutsu, jutsu yok — Kōton savaşçısı gibi dövüşür: arka elle direkt, kroşe, aparkat, gövdeye kroşe, itme tekmesi; bitiriş topuk inişi rakibi yere serer."},
	"taiton": {"name": "Taiton — Tayfun Eli", "key": "style_taiton", "src": "kg:taiton", "range": "yakın", "stop": 1.6,
		"desc": "Saf taijutsu, jutsu yok — Taiton savaşçısı gibi dövüşür: öndeki elle direkt, ters yumruk, böğre tekme, yay çizen tekme, geri dönerek yarım ay tekme; bitiriş akrobatik tekme rakibi uçurur."},
	"meiton": {"name": "Meiton — Emen Avuç", "key": "style_meiton", "src": "kg:meiton", "range": "yakın", "stop": 1.6,
		"desc": "Saf taijutsu, jutsu yok — Meiton savaşçısı gibi dövüşür: arka elle direkt, karına saplama, yan tekme, döner tekme, geri tekme; bitiriş dönerek geri tekme rakibi savurur."},
	"jinton_swift": {"name": "Jinton — Bulanık Hız", "key": "style_jinsoku", "src": "kg:jinton_swift", "range": "yakın", "stop": 1.6,
		"desc": "Saf taijutsu, jutsu yok — Jinton (Hız) savaşçısı gibi dövüşür: öndeki elle direkt, arka elle direkt, ön tekme, böğre tekme, öndeki bacakla yan tekme; bitiriş aynı bacakla çift tekme rakibi uçurur."},
	"deiton": {"name": "Deiton — Çamur ve Kil", "key": "style_deiton", "src": "kg:deiton", "range": "yakın", "stop": 1.6,
		"desc": "Saf taijutsu, jutsu yok — Deiton savaşçısı gibi dövüşür: kroşe, alçak kroşe, itme tekmesi, döner tekme, topuk inişi; bitiriş yan tekme rakibi yere serer."},
}


## Düşmanın bu tarzla yanaştığı mesafe (uzakçı yaklaşmaz)
static func stop_dist(key: String) -> float:
	for id in STYLES:
		if String(STYLES[id]["key"]) == key:
			return float(STYLES[id].get("stop", 1.6))
	return 1.6


static func is_ranged(key: String) -> bool:
	return stop_dist(key) >= 4.0


static func _has_src(p: Dictionary, src: String) -> bool:
	if src.begins_with("clan:"):
		# göz tarzı: nakledilmiş Byakugan Jūken'i, Sharingan Uchiha tarzını açar (klandan olmasan da — Kakashi gibi)
		if src == "clan:hyuga" and Progress.has_eye("byakugan"):
			return true
		if src == "clan:uchiha" and Progress.has_eye("sharingan"):
			return true
		if src == "clan:senju" and Eyes.has_senju_dna(p):   # nakledilmiş Senju hücresi (Yamato/Danzō/Madara) Senju tarzını açar
			return true
		return String(p.get("clan", "none")) == src.substr(5)
	if src.begins_with("sand:"):   # Kazekage ailesi: üç kum soyunun her biri kendi tarzı (oyuncu yaratıcıda soy seçer)
		var ln := String(p.get("sand_line", "suna"))
		if ln == "":
			ln = "suna"
		return String(p.get("clan", "none")) == "sabaku" and ln == src.substr(5)
	if src.begins_with("path:"):   # yolda olmak (LegendPaths durum 4 = JOINED)
		var pd = (p.get("paths", {}) as Dictionary).get(src.substr(5), {}) if p.get("paths") is Dictionary else {}
		return pd is Dictionary and int(pd.get("s", 0)) >= 4
	if src == "jubi:host":   # On Kuyruk'u bedenine çekmiş olmak
		return bool(p.get("jubi_jinchuriki", false))
	if src.begins_with("jin:"):
		return TailedBeasts.player_jinchuriki() == src.substr(4)
	if src.begins_with("eye:"):   # göz tarzı: o göze sahip olmak (Rinnegan — tek göz de yeter)
		return Progress.has_eye(src.substr(4))
	if src.begins_with("kg:"):   # kan soyu / usta-çırak (Jinton) / hücre nakli (Mokuton): doğa bedeninde uyanmış olmalı
		var n = src.substr(3)
		if n in p.get("natures", []) or n in p.get("elements", []):
			return true
		return n == "mokuton" and bool((p.get("flags", {}) as Dictionary).get("senju_cells", false))   # Kök laboratuvarı nakli (Yamato)
	return false


## Klan ve kan soyu tarzı doğuştan gelmez: beden o tekniği taşıyacak güce erince uyanır (Güç 10). Yol / bijū / göz tarzları
## kendi şartıyla açılır (yola girmek, canavarı taşımak, göze sahip olmak). Düşmanlar için de aynı (enemy.gd).
const WAKE_POWER := 10


static func wakes(src: String, level: int) -> bool:
	return level >= WAKE_POWER or not (src.begins_with("clan:") or src.begins_with("kg:") or src.begins_with("sand:"))


## Oyuncunun seçebileceği tarzlar ("" = temel taijutsu her zaman ilk)
static func available(p: Dictionary) -> Array:
	var out = [""]
	for id in STYLES:
		var src0 := String(STYLES[id]["src"])
		if src0.begins_with("jin:") or src0 == "jubi:host":
			continue   # canavar tarzı seçilmez: yalnız dönüşüm (pelerin / chakra modu) açıkken kendiliğinden gelir (Modes.player_style) — 2026-12-08 kullanıcı
		if _has_src(p, String(STYLES[id]["src"])) and wakes(String(STYLES[id]["src"]), int(p.get("level", 1))):
			if STYLES[id].has("need_item") and not String(STYLES[id]["need_item"]) in Gear.owned_ids(p):
				continue   # kanon silahı olmadan bu tarz olmaz (Jashin = üç bıçaklı tırpan)
			out.append(id)
	return out


static func name_of(id: String) -> String:
	return "Temel Taijutsu" if id == "" else String(STYLES.get(id, {}).get("name", id))


## Güç eşiği aşıldığı an: tarz uyanır ve haber verilir (Progress seviye artışında çağırır)
static func on_power(p: Dictionary, old_lv: int, new_lv: int) -> void:
	if old_lv >= WAKE_POWER or new_lv < WAKE_POWER:
		return
	for id in STYLES:
		var src = String(STYLES[id]["src"])
		if (src.begins_with("clan:") or src.begins_with("kg:") or src.begins_with("sand:")) and _has_src(p, src):
			Hud.banner("DÖVÜŞ TARZI UYANDI", "%s — Ninja menüsünden seçebilirsin." % String(STYLES[id]["name"]), Color(1.0, 0.82, 0.45))
			if String(p.get("fight_style", "")) == "":
				p["fight_style"] = id   # ilk uyanan tarz kendiliğinden kuşanılır


## Oyuncunun düz vuruş kombo anahtarı (silahsızken); seçili tarz artık uygun değilse temel
static func player_key(p: Dictionary) -> String:
	var sel = String(p.get("fight_style", ""))
	if sel == "" or not STYLES.has(sel) or not sel in available(p):
		return ""
	return String(STYLES[sel]["key"])


## NPC/düşman: klanının tarzı (oyuncuyla aynı kombo)
static func npc_key(clan: String, jutsu: Array = []) -> String:
	if clan == "sabaku":   # Kazekage ailesi NPC'si: bildiği tekniklerin soyu (kum / altın / demir) kendi tarzını verir
		var line: String = load("res://scripts/combat/style_kazekage.gd").line_of_jutsu(jutsu)
		return {"suna": "style_sabaku", "sakin": "style_sakin", "satetsu": "style_satetsu"}.get(line, "style_sabaku")
	for id in STYLES:
		if String(STYLES[id]["src"]) == "clan:" + clan:
			return String(STYLES[id]["key"])
	return ""


## NPC/düşman: klanı tarz vermiyorsa kekkei genkai doğasının tarzı (Ranton/Yōton/Bakuton/Shakuton/Shōton/Jinton/Mokuton) —
## oyuncu soyla aynı kombo. Doğa: düşmanın elementi ya da bildiği jutsulardan biri o doğadansa.
static func npc_kg_key(element: String, jutsu: Array = []) -> String:
	var nats = [element]
	for jid in jutsu:
		var jv = Data.jutsu.get(String(jid), {})
		if jv is Dictionary:
			nats.append(String(jv.get("element", "")))
	for n in nats:
		if n != "" and STYLES.has(n) and String(STYLES[n]["src"]) == "kg:" + n:
			return String(STYLES[n]["key"])
	return ""
