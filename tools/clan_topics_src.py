# -*- coding: utf-8 -*-
"""Klan konuları kaynağı (2026-11-30). Kullanıcı: "klanların gelip konuştuğu konu sayısı 50-100 olsun, sıkılmasın; Kage
hazinesine bağla". Bu dosya godot/scripts/core/clan_topics.gd'yi ve en.json çevirilerini üretir:
    python tools/clan_topics_src.py
Her konu: id, koşul (clans: belirli klanlar / boş = hepsi; vil: köyler; tag: dojutsu / big / small / war / poor / rich),
başlık, metin (%s = klan adı), seçenekler: key, etiket, cost (hazineden Ryō; eksi = hazineye girer), inc (günlük gelir
değişimi), rel (klanla), oth (öbür klanlarla), rep (köy itibarı), sonuç metni (%s = klan adı).
"""
import json, os, re

T = []
def t(id, title, text, opts, clans=(), vil=(), tag=()):
    T.append({"id": id, "clans": list(clans), "vil": list(vil), "tag": list(tag), "title": title, "text": text, "opts": opts})

def o(key, tr, en, out_tr, out_en, cost=0, inc=0, rel=0, oth=0, rep=0):
    return {"key": key, "tr": tr, "en": en, "out_tr": out_tr, "out_en": out_en, "cost": cost, "inc": inc, "rel": rel, "oth": oth, "rep": rep}

NO = lambda tr_out, en_out, rel=-4: o("ret", "Reddet", "Refuse", tr_out, en_out, rel=rel)

# ------------------------------------------------------------------ her klan için genel konular
t("okul", ("Klan okulu için bina", "A building for the clan school"),
  ("%s klanı kendi çocuklarına aile tekniklerini öğretecek bir okul binası istiyor.", "The %s clan wants a building where its children can learn the family techniques."),
  [o("yap", "Okulu yaptır (−12.000)", "Build the school (−12,000)", "%s okulu açıldı; klanın gençleri daha erken yetişecek.", "The %s school has opened; the clan's young will mature sooner.", cost=12000, rel=8, rep=2),
   o("akademi", "Akademi yeter, oraya gelsinler", "The Academy is enough; let them come there", "%s klanı çocuklarını Akademi'ye göndermeye devam edecek, ama gönülsüz.", "The %s clan will keep sending its children to the Academy, but reluctantly.", rel=-3, oth=1)])
t("vergi", ("Klan vergisi şikâyeti", "Clan tax complaint"),
  ("%s klanı köye ödediği payın ağır olduğunu, ailelerin geçinemediğini söylüyor.", "The %s clan says its share to the village is too heavy and families are struggling."),
  [o("indir", "Payı indir (günlük −1.500)", "Lower the share (−1,500 per day)", "%s klanının payı indirildi; klanda sevinç var.", "The %s clan's share was lowered; the clan is relieved.", inc=-1500, rel=10),
   o("koru", "Pay aynen kalır", "The share stays as it is", "Pay değişmedi. %s klanı homurdanıyor.", "The share did not change. The %s clan grumbles.", rel=-5),
   o("artir", "Herkes gibi daha çok ödesinler (günlük +1.000)", "They should pay more, like everyone (+1,000 per day)", "%s klanının payı artırıldı. Öfke büyük.", "The %s clan's share was raised. The anger is great.", inc=1000, rel=-12, oth=1)])
t("bagis", ("Klandan köye bağış", "A donation from the clan"),
  ("%s klanı köy hazinesine bağış yapmak istiyor; karşılığında törende adlarının anılmasını istiyorlar.", "The %s clan wants to donate to the village treasury; in return they ask for their name to be honored at a ceremony."),
  [o("kabul", "Bağışı törenle kabul et (+10.000)", "Accept the donation with a ceremony (+10,000)", "%s klanının bağışı törenle kabul edildi.", "The %s clan's donation was accepted with a ceremony.", cost=-10000, rel=6, oth=-1),
   o("sessiz", "Bağışı al ama tören yapma (+10.000)", "Take the donation, but no ceremony (+10,000)", "Bağış alındı; %s klanı anılmadığı için kırgın.", "The donation was taken; the %s clan is hurt at not being honored.", cost=-10000, rel=-4),
   o("ret", "Köy kimseye borçlanmaz", "The village owes no one", "%s klanının bağışı geri çevrildi.", "The %s clan's donation was turned down.", rel=-3, rep=1)], tag=("rich",))
t("borc", ("Klanın borcu", "The clan's debt"),
  ("%s klanı kötü bir hasat yılında tüccarlara borçlanmış; köyden yardım istiyor.", "The %s clan fell into debt with merchants after a bad harvest year and asks the village for help."),
  [o("ode", "Borcu köy ödesin (−9.000)", "The village pays the debt (−9,000)", "Köy, %s klanının borcunu ödedi.", "The village paid off the %s clan's debt.", cost=9000, rel=10, oth=-2),
   o("faiz", "Faizsiz borç ver, geri ödesinler", "Lend it interest-free; they will pay it back", "%s klanına faizsiz borç verildi; günlük taksitle geri ödeyecekler.", "The %s clan was given an interest-free loan; they will repay it in daily installments.", cost=9000, inc=500, rel=4),
   NO("%s klanının yardım isteği reddedildi.", "The %s clan's plea for help was refused.", -8)], tag=("poor",))
t("hastane", ("Yaralılar için hastane yatağı", "Hospital beds for the wounded"),
  ("%s klanının görevden dönen yaralıları hastanede yer bulamıyor.", "The %s clan's wounded, back from missions, cannot find beds at the hospital."),
  [o("yatak", "Hastaneye yeni koğuş ekle (−8.000)", "Add a new ward to the hospital (−8,000)", "Hastaneye yeni koğuş eklendi; %s klanının yaralıları yatırıldı.", "A new ward was added to the hospital; the %s clan's wounded are being treated.", cost=8000, rel=6, oth=2, rep=2),
   o("sira", "Herkes sırasını bekler", "Everyone waits their turn", "%s klanı sıranın adil olmadığını düşünüyor.", "The %s clan thinks the queue is unfair.", rel=-4)])
t("dul", ("Şehit aileleri", "Families of the fallen"),
  ("%s klanının şehit ailelerine bakacak kimse kalmadı; dul ve yetimler zor durumda.", "No one is left to care for the families of the %s clan's fallen; widows and orphans are struggling."),
  [o("maas", "Şehit ailelerine aylık bağla (günlük −1.000)", "Grant the families a stipend (−1,000 per day)", "%s şehit ailelerine aylık bağlandı.", "The families of the %s fallen were granted a stipend.", inc=-1000, rel=10, rep=2),
   o("tek", "Bir kerelik yardım (−4.000)", "One-time aid (−4,000)", "%s şehit ailelerine bir kerelik yardım yapıldı.", "One-time aid was given to the families of the %s fallen.", cost=4000, rel=5),
   NO("%s klanının şehit ailelerine yardım yapılmadı.", "No help was given to the families of the %s fallen.", -9)])
t("gorev_az", ("Klana az görev veriliyor", "Too few missions for the clan"),
  ("%s klanı, son aylarda iyi görevlerin hep başka klanlara verildiğini söylüyor.", "The %s clan says the good missions have all gone to other clans lately."),
  [o("ver", "Bu ay A-rank görevler onlara", "This month's A-rank missions go to them", "Bu ayın ağır görevleri %s klanına verildi.", "This month's hard missions went to the %s clan.", rel=8, oth=-3),
   o("adil", "Görev dağılımı yetenek ile olur", "Missions go by skill", "%s klanına görevlerin yetenekle dağıtıldığı söylendi.", "The %s clan was told that missions go by skill.", rel=-3, oth=1)])
t("gorev_cok", ("Klan fazla görevden yoruldu", "The clan is worn out by missions"),
  ("%s klanının ninjaları üst üste görevlerden bitkin düştü; dinlenme istiyorlar.", "The %s clan's ninja are exhausted from mission after mission; they ask for rest."),
  [o("izin", "Bir ay görevsiz izin ver (günlük −800)", "Grant a month's leave (−800 per day)", "%s klanı bir ay dinlenecek; köyün görev geliri düştü.", "The %s clan will rest for a month; the village's mission income dropped.", inc=-800, rel=8),
   o("devam", "Köyün onlara ihtiyacı var", "The village needs them", "%s klanı görevlere devam ediyor, ama yorgun.", "The %s clan keeps taking missions, but they are tired.", rel=-5)])
t("dugun", ("Büyük klan düğünü", "A great clan wedding"),
  ("%s klanında büyük bir düğün var; klan başı Kage'nin de gelmesini istiyor.", "There is a great wedding in the %s clan; the clan head asks the Kage to attend."),
  [o("git", "Düğüne hediyeyle katıl (−3.000)", "Attend with a gift (−3,000)", "Kage, %s düğününe hediyesiyle katıldı. Klan onurlandı.", "The Kage attended the %s wedding with a gift. The clan is honored.", cost=3000, rel=9),
   o("mektup", "Tebrik mektubu gönder", "Send a letter of congratulations", "%s klanına tebrik mektubu gönderildi.", "A letter of congratulations was sent to the %s clan.", rel=2),
   o("yok", "Kage'nin işi çok", "The Kage is too busy", "%s klanı Kage'nin gelmemesini unutmayacak.", "The %s clan will not forget that the Kage did not come.", rel=-6)])
t("cenaze", ("Klan büyüğünün cenazesi", "Funeral of a clan elder"),
  ("%s klanının en yaşlı büyüğü öldü. Klan cenazede köyün temsil edilmesini istiyor.", "The oldest elder of the %s clan has died. The clan asks that the village be represented at the funeral."),
  [o("git", "Cenazeye bizzat katıl", "Attend the funeral in person", "Kage, %s büyüğünün cenazesinde ön safta durdu.", "The Kage stood in the front row at the %s elder's funeral.", rel=8, rep=1),
   o("cicek", "Çiçek ve taziye gönder (−1.000)", "Send flowers and condolences (−1,000)", "%s ailesine taziye gönderildi.", "Condolences were sent to the %s family.", cost=1000, rel=3),
   o("yok", "Gidemem", "I cannot go", "%s klanı yalnız yas tuttu.", "The %s clan mourned alone.", rel=-5)])
t("arazi", ("Tarla sınırı kavgası", "A field boundary dispute"),
  ("%s klanı komşu bir ailenin tarla sınırını kaydırdığını iddia ediyor.", "The %s clan claims a neighboring family has moved its field boundary."),
  [o("lehine", "Klanın lehine karar ver", "Rule in the clan's favor", "Sınır %s klanının lehine çizildi.", "The boundary was drawn in the %s clan's favor.", rel=7, oth=-3),
   o("olc", "Kadastrocu gönder, ölçsünler (−1.500)", "Send surveyors to measure it (−1,500)", "Ölçüm yapıldı; sınır eski yerinde kaldı ve %s klanı ikna oldu.", "The land was measured; the boundary stayed and the %s clan was convinced.", cost=1500, rel=3, oth=1),
   o("aleyh", "Komşu haklı", "The neighbor is right", "%s klanının iddiası reddedildi.", "The %s clan's claim was rejected.", rel=-6, oth=2)])
t("su", ("Su kuyusu kurudu", "The well has run dry"),
  ("%s mahallesindeki kuyu kurudu; klan yeni kuyu ya da su kanalı istiyor.", "The well in the %s district has dried up; the clan wants a new well or a water channel."),
  [o("kanal", "Nehirden kanal açtır (−7.000)", "Dig a channel from the river (−7,000)", "%s mahallesine su kanalı açıldı.", "A water channel was dug to the %s district.", cost=7000, rel=8, oth=1),
   o("kuyu", "Yeni kuyu kazdır (−2.500)", "Dig a new well (−2,500)", "%s mahallesine yeni kuyu kazıldı.", "A new well was dug in the %s district.", cost=2500, rel=4),
   NO("%s klanı suyu uzaktan taşıyacak.", "The %s clan will haul water from afar.", -6)])
t("yangin", ("Mahallede yangın", "Fire in the district"),
  ("%s mahallesinde çıkan yangında üç ev yandı. Klan yeniden yapım için yardım istiyor.", "A fire in the %s district burned down three houses. The clan asks for help rebuilding."),
  [o("yap", "Evleri köy yaptırsın (−10.000)", "The village rebuilds the houses (−10,000)", "%s mahallesindeki yanan evler yeniden yapıldı.", "The burned houses in the %s district were rebuilt.", cost=10000, rel=9, rep=2),
   o("isci", "İşçi ver, malzemeyi klan alsın (−3.000)", "Provide workers; the clan buys materials (−3,000)", "Köy işçileri %s mahallesinde çalışıyor.", "Village workers are at work in the %s district.", cost=3000, rel=4),
   NO("%s klanı evlerini kendisi yapacak.", "The %s clan will rebuild on its own.", -7)])
t("hirsiz", ("Klan deposunda hırsızlık", "Theft from the clan storehouse"),
  ("%s klanının deposundan silah ve parşömenler çalınmış. Klan, köy polisinin ilgisiz kaldığını söylüyor.", "Weapons and scrolls were stolen from the %s clan's storehouse. The clan says the village guard did nothing."),
  [o("anbu", "ANBU'yu soruşturmaya ver", "Put ANBU on the case", "ANBU soruşturması başladı; %s klanı rahatladı.", "An ANBU investigation has begun; the %s clan is relieved.", rel=6),
   o("tazmin", "Kaybı köy karşılasın (−5.000)", "The village covers the loss (−5,000)", "%s klanının kaybı tazmin edildi.", "The %s clan's loss was compensated.", cost=5000, rel=5),
   o("kendi", "Kendi depolarını kendileri korusun", "Let them guard their own storehouse", "%s klanı köyün korumasına güvenmiyor artık.", "The %s clan no longer trusts the village's protection.", rel=-6)])
t("kacak_uye", ("Klandan kaçan genç", "A youth who fled the clan"),
  ("%s klanından bir genç köyden kaçtı. Klan, onu kaçak ilan etmeden önce geri getirmek için izin istiyor.", "A youth of the %s clan has fled the village. The clan asks permission to bring them back before they are declared a rogue."),
  [o("izin", "Kendi takımlarıyla getirsinler", "Let their own team bring them back", "%s klanı kaçan gencini geri getirdi.", "The %s clan brought its runaway back.", rel=7, rep=-1),
   o("bingo", "Kurallar herkese aynı: Bingo Kitabı'na yaz", "Rules are the same for all: list them in the Bingo Book", "Kaçan genç Bingo Kitabı'na yazıldı. %s klanı yasta.", "The runaway was listed in the Bingo Book. The %s clan is in mourning.", rel=-10, oth=2, rep=2)])
t("evlilik_dis", ("Köy dışından evlilik", "A marriage outside the village"),
  ("%s klanından biri başka bir köyden biriyle evlenmek istiyor; klan kan sırları yüzünden karşı.", "Someone in the %s clan wants to marry a person from another village; the clan objects because of its blood secrets."),
  [o("izin", "Aşka izin ver", "Allow the marriage", "Evlilik oldu; %s klanının yaşlıları öfkeli.", "The marriage took place; the %s clan's elders are furious.", rel=-6, rep=2),
   o("yasak", "Klanın kararına saygı duy", "Respect the clan's decision", "Evlilik yasaklandı; %s klanı minnettar.", "The marriage was forbidden; the %s clan is grateful.", rel=6, rep=-1)])
t("teknik_ogret", ("Klan tekniğini köye öğretme isteği", "A request to teach the clan technique to the village"),
  ("Köy, %s klanının bir tekniğini Akademi'de öğretmek istiyor; klan buna karşı.", "The village wants to teach one of the %s clan's techniques at the Academy; the clan opposes it."),
  [o("zorla", "Köyün çıkarı önce gelir", "The village's interest comes first", "%s tekniği artık Akademi'de öğretiliyor. Klan küskün.", "The %s technique is now taught at the Academy. The clan is resentful.", rel=-12, oth=2, rep=3),
   o("satin", "Tekniği satın al (−15.000)", "Buy the technique (−15,000)", "%s klanı tekniğini köye sattı; iki taraf da memnun.", "The %s clan sold its technique to the village; both sides are pleased.", cost=15000, rel=4, rep=3),
   o("birak", "Klan sırrı klanda kalsın", "The clan's secret stays with the clan", "%s klanının sırrına dokunulmadı.", "The %s clan's secret was left alone.", rel=6)])
t("koy_disi_ev", ("Köy dışına taşınma", "Moving outside the village"),
  ("%s klanının bazı aileleri köyün dışında, ormanda yaşamak istiyor.", "Some families of the %s clan want to live outside the village, in the forest."),
  [o("izin", "İzin ver", "Allow it", "%s aileleri köyün dışına taşındı.", "%s families moved outside the village.", rel=5, rep=-1),
   o("yasak", "Köy surları içinde kalsınlar", "They stay within the village walls", "%s ailelerinin taşınması yasaklandı.", "The %s families were forbidden to move.", rel=-4)])
t("festival", ("Klan festivali", "Clan festival"),
  ("%s klanı atalarını andığı festivali bu yıl köy meydanında yapmak istiyor.", "The %s clan wants to hold the festival honoring its ancestors in the village square this year."),
  [o("destek", "Festivali köy karşılasın (−4.000)", "The village pays for the festival (−4,000)", "%s festivali meydanda kutlandı; tüm köy katıldı.", "The %s festival was celebrated in the square; the whole village took part.", cost=4000, rel=7, oth=2, rep=2),
   o("izin", "Masrafı klana ait olmak şartıyla izin ver", "Allow it, at the clan's expense", "%s festivali yapıldı.", "The %s festival was held.", rel=3),
   NO("Meydanda festival yapılmadı; %s klanı kırgın.", "No festival was held in the square; the %s clan is hurt.", -5)])
t("ticaret_izni", ("Klan dükkânı izni", "Permission for a clan shop"),
  ("%s klanı köy pazarında kendi dükkânını açmak istiyor.", "The %s clan wants to open its own shop in the village market."),
  [o("izin", "Dükkân izni ver (günlük +800)", "Grant the shop license (+800 per day)", "%s dükkânı açıldı; köy hazinesi pay alacak.", "The %s shop has opened; the treasury will take a share.", inc=800, rel=6, oth=-1),
   o("vergisiz", "Vergisiz izin ver", "Allow it tax-free", "%s dükkânı vergisiz açıldı.", "The %s shop opened tax-free.", rel=10, oth=-3),
   NO("%s klanının dükkân isteği reddedildi.", "The %s clan's request for a shop was refused.", -5)])
t("silah_isi", ("Klan demircisi", "The clan smith"),
  ("%s klanının demircisi köy için silah dövmeyi teklif ediyor; karşılığında sipariş istiyor.", "The %s clan's smith offers to forge weapons for the village in exchange for orders."),
  [o("siparis", "Büyük sipariş ver (−6.000)", "Place a large order (−6,000)", "%s demircisi köy için silah dövüyor; ninjaların teçhizatı yenilendi.", "The %s smith is forging for the village; the ninja's gear has been renewed.", cost=6000, rel=6, rep=2),
   o("yok", "Köyün demircileri yeter", "The village smiths are enough", "%s demircisinin teklifi geri çevrildi.", "The %s smith's offer was declined.", rel=-3)])
t("kavga", ("Gençler arasında kavga", "A brawl among the young"),
  ("%s klanının gençleri başka bir klanın gençleriyle meydanda kavga etti; iki taraf da yaralı.", "Young members of the %s clan fought in the square with youths of another clan; both sides are hurt."),
  [o("ceza", "İki tarafa da eşit ceza", "Equal punishment for both", "İki klanın gençleri de cezalandırıldı; %s klanı kabul etti.", "The youths of both clans were punished; the %s clan accepted it.", rel=-1, oth=1),
   o("kor", "Klanı koru, öbürlerini cezalandır", "Protect the clan, punish the others", "%s klanının gençleri kayırıldı.", "The %s clan's youths were favored.", rel=7, oth=-4),
   o("barisma", "İki tarafı barıştır (−1.000)", "Reconcile both sides (−1,000)", "Gençler ortak bir eğitimde barıştırıldı; %s klanı memnun.", "The youths were reconciled through joint training; the %s clan is pleased.", cost=1000, rel=3, oth=2)])
t("rehin", ("Kaçırılan klan üyesi", "A kidnapped clan member"),
  ("%s klanından biri sınırda kaçırıldı; kaçıranlar fidye istiyor.", "A member of the %s clan was kidnapped at the border; the kidnappers demand ransom."),
  [o("fidye", "Fidyeyi öde (−12.000)", "Pay the ransom (−12,000)", "Fidye ödendi; %s üyesi sağ salim döndü.", "The ransom was paid; the %s member came home safe.", cost=12000, rel=8, rep=-2),
   o("kurtar", "Kurtarma takımı gönder", "Send a rescue team", "Kurtarma takımı %s üyesini geri getirdi.", "The rescue team brought the %s member back.", rel=6, rep=3),
   NO("Köy fidye ödemedi; %s klanı üyesini kaybetti.", "The village did not pay; the %s clan lost its member.", -12)])
t("yasli_bakim", ("Yaşlıların bakımı", "Care for the elderly"),
  ("%s klanının yaşlıları ninja emeklilik maaşının yetmediğini söylüyor.", "The %s clan's elders say the ninja pension is not enough."),
  [o("artir", "Emekli maaşını artır (günlük −1.200)", "Raise the pension (−1,200 per day)", "Emekli maaşı artırıldı; %s büyükleri memnun.", "The pension was raised; the %s elders are pleased.", inc=-1200, rel=7, oth=3),
   o("ev", "Bir yaşlılar evi aç (−8.000)", "Open a home for the elderly (−8,000)", "Köyde yaşlılar evi açıldı; %s büyükleri ilk sakinler arasında.", "An elders' home opened in the village; %s elders are among its first residents.", cost=8000, rel=5, oth=2, rep=2),
   NO("%s büyükleri eli boş döndü.", "The %s elders went home empty-handed.", -5)])
t("cocuk_yetenek", ("Erken mezuniyet", "Early graduation"),
  ("%s klanının dahi bir çocuğu var; klan onun Akademi'den erken mezun olmasını istiyor.", "The %s clan has a prodigy; the clan wants the child to graduate from the Academy early."),
  [o("izin", "Erken mezun olsun", "Let them graduate early", "%s dahisi erken mezun oldu (kanon: savaş yıllarında oldu).", "The %s prodigy graduated early (as happened in the war years).", rel=6, oth=-2),
   o("yasak", "Çocukluğunu yaşasın", "Let the child have a childhood", "%s dahisi akranlarıyla mezun olacak.", "The %s prodigy will graduate with their peers.", rel=-3, rep=1)])
t("anbu_alim", ("ANBU'nun klan gençlerini alması", "ANBU recruiting the clan's youth"),
  ("ANBU, %s klanının en iyi gençlerini kadrosuna aldı. Klan, en iyi ninjalarını kaybettiğini söylüyor.", "ANBU has recruited the best youths of the %s clan. The clan says it is losing its finest ninja."),
  [o("geri", "Bir kısmını klana geri ver", "Return some of them to the clan", "%s gençlerinin bir kısmı klana döndü.", "Some of the %s youths returned to the clan.", rel=6),
   o("kalsin", "Köyün gölgesi de köydür", "The village's shadow is the village too", "%s gençleri ANBU'da kalıyor.", "The %s youths remain in ANBU.", rel=-5, rep=1)])
t("sinav_hile", ("Chūnin Sınavı'nda haksızlık", "Unfairness in the Chūnin Exam"),
  ("%s klanı, sınavda kendi gençlerine haksızlık yapıldığını ve gözetmenlerin taraf tuttuğunu söylüyor.", "The %s clan says its youths were treated unfairly in the exam and that the proctors took sides."),
  [o("tekrar", "Sınavı onlar için tekrarlat", "Have the exam repeated for them", "%s gençleri sınava yeniden girecek.", "The %s youths will retake the exam.", rel=6, oth=-3),
   o("sorus", "Gözetmenleri soruştur", "Investigate the proctors", "Gözetmenler soruşturuldu; bir hata bulunmadı. %s klanı kısmen ikna oldu.", "The proctors were investigated; no fault was found. The %s clan is partly convinced.", rel=1, oth=1),
   o("ret", "Sınav sonucu kesindir", "Exam results are final", "%s klanının itirazı reddedildi.", "The %s clan's objection was rejected.", rel=-5)])
t("sefaat", ("Mahkûm klan üyesi için af", "Pardon for an imprisoned clan member"),
  ("%s klanından biri köy kurallarını çiğnediği için hapiste; klan af istiyor.", "A member of the %s clan is in prison for breaking village law; the clan asks for a pardon."),
  [o("af", "Affet", "Pardon them", "%s üyesi affedildi; diğer klanlar adaletin eğildiğini düşünüyor.", "The %s member was pardoned; other clans think justice was bent.", rel=8, oth=-3, rep=-1),
   o("kisalt", "Cezasını kısalt", "Shorten the sentence", "%s üyesinin cezası kısaltıldı.", "The %s member's sentence was shortened.", rel=3),
   o("ret", "Kanun herkese eşit", "The law is equal for all", "%s üyesi cezasını çekecek.", "The %s member will serve the sentence.", rel=-6, oth=2, rep=1)])
t("tapinak", ("Ata tapınağının onarımı", "Repairing the ancestral shrine"),
  ("%s klanının ata tapınağı fırtınada yıkıldı.", "The %s clan's ancestral shrine collapsed in a storm."),
  [o("onar", "Köy onarsın (−6.000)", "The village repairs it (−6,000)", "%s ata tapınağı onarıldı.", "The %s ancestral shrine was repaired.", cost=6000, rel=8),
   o("yarisi", "Masrafın yarısını karşıla (−3.000)", "Cover half the cost (−3,000)", "%s tapınağı ortak masrafla onarıldı.", "The %s shrine was repaired at shared cost.", cost=3000, rel=4),
   NO("%s klanı tapınağını kendi onaracak.", "The %s clan will repair its shrine alone.", -4)])
t("koy_savunma", ("Mahalle savunması", "District defense"),
  ("%s klanı, son baskınlardan sonra mahallelerine nöbetçi kulesi istiyor.", "After the recent raids, the %s clan wants a watchtower in its district."),
  [o("kule", "Nöbet kulesi yaptır (−5.000)", "Build a watchtower (−5,000)", "%s mahallesine nöbet kulesi yapıldı.", "A watchtower was built in the %s district.", cost=5000, rel=6, rep=1),
   o("devriye", "Köy devriyesini sıklaştır", "Increase village patrols", "Devriyeler %s mahallesinden daha sık geçiyor.", "Patrols now pass through the %s district more often.", rel=3, oth=-1),
   NO("%s klanı kendi nöbetini tutacak.", "The %s clan will keep its own watch.", -4)])
t("yol", ("Mahalleye yol", "A road to the district"),
  ("%s mahallesine çıkan yol çamur deryası; arabalar geçemiyor.", "The road to the %s district is a sea of mud; carts cannot pass."),
  [o("tas", "Taş döşet (−4.500)", "Pave it with stone (−4,500)", "%s yolu taşla döşendi.", "The %s road was paved with stone.", cost=4500, rel=5, oth=1, rep=1),
   NO("%s yolu çamurlu kaldı.", "The %s road stays muddy.", -3)])
t("hayvan", ("Klan hayvanları", "The clan's animals"),
  ("%s klanının çiftlik hayvanlarına bir hastalık yayıldı.", "A disease is spreading among the %s clan's livestock."),
  [o("veteriner", "Şifacı ve ilaç gönder (−3.000)", "Send healers and medicine (−3,000)", "%s hayvanları iyileşiyor.", "The %s animals are recovering.", cost=3000, rel=5),
   o("karantina", "Karantina uygula", "Impose a quarantine", "%s mahallesi karantinada; hastalık yayılmadı ama klan zarar gördü.", "The %s district is quarantined; the disease did not spread, but the clan suffered.", rel=-3, oth=2, rep=1)])
t("gizli_teknik", ("Yasak teknik şüphesi", "Suspicion of a forbidden technique"),
  ("Başka klanlar, %s klanının gizlice yasak bir teknik çalıştığını söylüyor. Klan başı bunu inkâr ediyor.", "Other clans say the %s clan is secretly practicing a forbidden technique. The clan head denies it."),
  [o("ara", "Klan arşivini aratt", "Search the clan archive", "Arama yapıldı; bir şey bulunamadı. %s klanı aşağılandığını düşünüyor.", "A search was made; nothing was found. The %s clan feels humiliated.", rel=-8, oth=3),
   o("guven", "Klan başının sözüne güven", "Trust the clan head's word", "%s klanı Kage'nin güvenine minnettar.", "The %s clan is grateful for the Kage's trust.", rel=6, oth=-3)])
t("akademi_hoca", ("Akademi'ye hoca", "A teacher for the Academy"),
  ("%s klanı, Akademi'de kendi ustalarından birinin hocalık yapmasını istiyor.", "The %s clan wants one of its masters to teach at the Academy."),
  [o("al", "Ustayı hoca yap (günlük −400)", "Make the master a teacher (−400 per day)", "%s ustası artık Akademi'de ders veriyor.", "The %s master now teaches at the Academy.", inc=-400, rel=6, rep=1),
   NO("Akademi kadrosu dolu; %s ustası geri döndü.", "The Academy staff is full; the %s master went back.", -3)])
t("kayip_cocuk", ("Kayıp çocuk", "A missing child"),
  ("%s klanının bir çocuğu ormanda kayboldu; klan arama ekibi istiyor.", "A child of the %s clan is lost in the forest; the clan asks for a search party."),
  [o("ara", "Arama ekibi gönder", "Send a search party", "%s çocuğu iki gün sonra bulundu.", "The %s child was found two days later.", rel=8, rep=2),
   o("inuzuka", "İz süren köpekler gönder (−1.500)", "Send tracking hounds (−1,500)", "Köpekler %s çocuğunu birkaç saatte buldu.", "The hounds found the %s child within hours.", cost=1500, rel=9, rep=2)])
t("maske", ("Haydut vergisi", "Bandit tolls"),
  ("%s klanının kervanlarından yolda haydutlar haraç alıyor.", "Bandits are extorting tolls from the %s clan's caravans on the road."),
  [o("temizle", "Yolu temizlet", "Clear the road", "Yol haydutlardan temizlendi; %s kervanları rahat.", "The road was cleared of bandits; the %s caravans travel safely.", rel=6, rep=2),
   o("eskort", "Kervanlara eskort ver (günlük −600)", "Escort the caravans (−600 per day)", "%s kervanları artık eskortla gidiyor.", "The %s caravans now travel with an escort.", inc=-600, rel=5)])
t("kadin_ninja", ("Kunoichi'lerin görev hakkı", "Kunoichi's right to missions"),
  ("%s klanının kunoichi'leri, klan büyüklerinin kendilerini ağır görevlerden alıkoyduğunu söylüyor.", "The %s clan's kunoichi say the clan elders keep them out of hard missions."),
  [o("hak", "Kunoichi'ler de ağır görev alsın", "Kunoichi take hard missions too", "%s kunoichi'leri artık A-rank görevlerde. Büyükler homurdanıyor.", "The %s kunoichi now take A-rank missions. The elders grumble.", rel=-2, rep=3),
   o("klan", "Bu klanın iç işi", "This is the clan's own affair", "%s büyükleri memnun; kunoichi'ler değil.", "The %s elders are pleased; the kunoichi are not.", rel=2)])
t("kitlik", ("Kıtlık kışı", "A winter of hunger"),
  ("Kış sert geçti; %s klanının ambarları boşaldı.", "The winter was harsh; the %s clan's granaries are empty."),
  [o("ambar", "Köy ambarını aç (−5.000)", "Open the village granary (−5,000)", "Köy ambarı açıldı; %s aileleri kışı atlattı.", "The village granary was opened; the %s families made it through the winter.", cost=5000, rel=8, oth=1, rep=2),
   o("satin", "Komşu köyden tahıl al (−8.000)", "Buy grain from a neighboring land (−8,000)", "Tahıl geldi; herkes doydu.", "The grain arrived; everyone ate.", cost=8000, rel=6, oth=3, rep=3),
   NO("%s klanı kışı aç geçirdi.", "The %s clan went hungry through the winter.", -10)], tag=("poor",))
t("bayram_ziyaret", ("Kage'nin ziyareti", "A visit from the Kage"),
  ("%s klanı yıllardır hiçbir Kage'nin mahallelerine uğramadığını söylüyor.", "The %s clan says no Kage has visited its district in years."),
  [o("ziyaret", "Mahalleyi ziyaret et", "Visit the district", "Kage, %s mahallesini gezdi; çocuklar peşinden koştu.", "The Kage toured the %s district; children ran after them.", rel=7),
   o("davet", "Klan başını makama davet et", "Invite the clan head to the office", "%s başı makamda ağırlandı.", "The %s head was received at the office.", rel=3)])
t("savas_yorgun", ("Savaştan yorgunluk", "Weary of war"),
  ("Süren savaş %s klanının en iyi ninjalarını aldı. Klan, köyün barış istemesini talep ediyor.", "The ongoing war has taken the %s clan's best ninja. The clan demands that the village seek peace."),
  [o("soz", "Barış için elçi göndereceğine söz ver", "Promise to send an envoy for peace", "%s klanına barış sözü verildi.", "The %s clan was promised that peace would be sought.", rel=6),
   o("savas", "Savaş bitmeden barış yok", "No peace until the war is won", "%s klanı savaşa devam edecek, ama isteksiz.", "The %s clan will keep fighting, but unwillingly.", rel=-7, oth=-1)], tag=("war",))
t("savas_gonullu", ("Cepheye gönüllüler", "Volunteers for the front"),
  ("%s klanı süren savaşta cepheye kendi gönüllülerini göndermek istiyor; karşılığında savaş sonrası söz hakkı istiyor.", "The %s clan wants to send its own volunteers to the front; in return it wants a say after the war."),
  [o("kabul", "Gönüllüleri kabul et", "Accept the volunteers", "%s gönüllüleri cepheye yürüdü.", "The %s volunteers marched to the front.", rel=8, rep=2),
   o("ret", "Ordu tek elden yönetilir", "The army has one command", "%s klanının teklifi reddedildi.", "The %s clan's offer was refused.", rel=-5)], tag=("war",))
t("buyuk_klan", ("Konseyde daha çok söz", "A bigger voice in the council"),
  ("%s klanı nüfusunun büyüklüğüne göre konseyde daha çok söz hakkı istiyor.", "The %s clan wants a bigger voice in the council, in proportion to its numbers."),
  [o("ver", "İki oy hakkı ver", "Give them two votes", "%s klanı konseyde artık daha ağır basıyor; küçük klanlar rahatsız.", "The %s clan now weighs more in the council; the small clans are uneasy.", rel=10, oth=-5),
   o("esit", "Her klanın bir oyu var", "Every clan has one vote", "%s klanının isteği reddedildi.", "The %s clan's request was refused.", rel=-6, oth=3)], tag=("big",))
t("kucuk_klan", ("Küçük klanın sesi", "A small clan's voice"),
  ("%s klanı küçük olduğu için hiçbir kararda dinlenmediğini söylüyor.", "The %s clan says that because it is small, it is never heard in any decision."),
  [o("dinle", "Konsey toplantılarına gözlemci olarak katılsın", "Let them attend council meetings as observers", "%s klanı artık konseyi dinleyebiliyor.", "The %s clan may now listen in on the council.", rel=8, oth=-1),
   o("yok", "Konsey dolu", "The council is full", "%s klanı kendini dışlanmış hissediyor.", "The %s clan feels shut out.", rel=-5)], tag=("small",))
t("gorev_ucret", ("Görev ücretlerinden pay", "A share of mission fees"),
  ("%s klanı, üyelerinin yaptığı görevlerin ücretinden köyün fazla pay aldığını söylüyor.", "The %s clan says the village takes too large a cut of the fees from its members' missions."),
  [o("indir", "Köyün payını indir (günlük −1.000)", "Lower the village's cut (−1,000 per day)", "Görev ücretlerinde köyün payı indirildi.", "The village's cut of mission fees was lowered.", inc=-1000, rel=7, oth=3),
   o("koru", "Pay köyün savunmasına gidiyor", "The cut pays for the village's defense", "%s klanına payın nereye gittiği anlatıldı.", "The %s clan was shown where the cut goes.", rel=-3)])
t("yabanci", ("Yabancı göçmenler", "Foreign settlers"),
  ("Savaştan kaçan aileler köye sığındı; %s klanı onların mahallelerine yerleştirilmesine karşı.", "Families fleeing war have sought refuge in the village; the %s clan opposes settling them in its district."),
  [o("kabul", "Sığınmacılar kalsın", "The refugees stay", "Sığınmacılar %s mahallesinin kenarına yerleşti. Klan huzursuz.", "The refugees settled at the edge of the %s district. The clan is uneasy.", rel=-6, rep=3),
   o("baska", "Başka bir yere yerleştir (−4.000)", "Settle them elsewhere (−4,000)", "Sığınmacılar köyün dışına yeni evlere yerleşti.", "The refugees settled in new homes outside the village.", cost=4000, rel=3, rep=2)])
t("doktor", ("Klan şifacısı", "The clan healer"),
  ("%s klanının şifacısı hastanede çalışmak istiyor; hastane onu klan bağı yüzünden almıyor.", "The %s clan's healer wants to work at the hospital; the hospital refuses because of clan ties."),
  [o("al", "Hastaneye alınsın", "Let them join the hospital", "%s şifacısı hastanede göreve başladı.", "The %s healer has started at the hospital.", rel=5, rep=1),
   NO("Hastanenin kararı geçerli.", "The hospital's decision stands.", -3)])
t("tarihi_belge", ("Klanın eski hakları", "The clan's ancient rights"),
  ("%s klanı, köyün kuruluşunda kendilerine verilen ama unutulan bir hakkın belgesini getirdi.", "The %s clan brought a document of a right granted at the village's founding but long forgotten."),
  [o("tani", "Eski hakkı tanı (günlük −700)", "Recognize the old right (−700 per day)", "%s klanının kuruluştaki hakkı yeniden tanındı.", "The %s clan's founding right was recognized again.", inc=-700, rel=10, oth=-2),
   o("ret", "Eski belgeler bugünü bağlamaz", "Old papers do not bind the present", "%s klanının belgesi arşive kaldırıldı.", "The %s clan's document was filed away in the archive.", rel=-7)])
t("casus_sup", ("Klanda casus şüphesi", "A suspected spy in the clan"),
  ("%s klanı, aralarından birinin başka bir köye bilgi sattığından şüpheleniyor ve ANBU'nun karışmamasını istiyor.", "The %s clan suspects one of its own of selling information to another village and asks that ANBU stay out of it."),
  [o("klan", "Klan kendi içinde çözsün", "Let the clan handle it internally", "%s klanı casusu kendi yöntemleriyle buldu.", "The %s clan found the spy by its own methods.", rel=6, rep=-1),
   o("anbu", "Bu köyün güvenliği; ANBU soruşturur", "This is village security; ANBU investigates", "ANBU %s klanında soruşturma yaptı.", "ANBU investigated within the %s clan.", rel=-5, rep=2)])
t("emekli", ("Yaşlı ninjaların savaşa çağrılması", "Calling retired ninja back"),
  ("Köy, %s klanının emekli ninjalarını yeniden savunmaya çağırmak istiyor; klan buna karşı.", "The village wants to recall the %s clan's retired ninja for defense; the clan objects."),
  [o("cagir", "Köyün buna ihtiyacı var", "The village needs it", "%s emeklileri yeniden nöbette.", "The %s retirees are back on watch.", rel=-6, rep=2),
   o("birak", "Emekliler dinlensin", "Let the retired rest", "%s emeklilerine dokunulmadı.", "The %s retirees were left alone.", rel=5)])

# ------------------------------------------------------------------ klana özgü konular (kanon)
t("uchiha_sharingan", ("Sharingan'ın kayıt altına alınması", "Registering the Sharingan"),
  ("Konsey, Uchiha'nın Sharingan uyandıran üyelerinin listesini istiyor. Klan bunu hakaret sayıyor.", "The council wants a list of every Uchiha who has awakened the Sharingan. The clan calls it an insult."),
  [o("iste", "Liste verilsin", "The list must be given", "Uchiha listeyi verdi; öfke büyük.", "The Uchiha handed over the list; the anger is great.", rel=-12, oth=4),
   o("vazgec", "Konseyi durdur", "Stop the council", "Uchiha listesi istenmedi; diğer klanlar tedirgin.", "No list was demanded of the Uchiha; the other clans are uneasy.", rel=7, oth=-4)], clans=("uchiha",))
t("uchiha_mahalle_disi", ("Mahalle dışına çıkma yasağı", "The district confinement"),
  ("Uchiha, Dokuz Kuyruk saldırısından beri köyün kenarına itildiklerini ve gözetlendiklerini söylüyor.", "The Uchiha say they have been pushed to the edge of the village and watched ever since the Nine-Tails attack."),
  [o("kaldir", "Gözetimi kaldır, mahalleye yol aç", "Lift the surveillance, open the district", "Uchiha üzerindeki gözetim kaldırıldı.", "The surveillance on the Uchiha was lifted.", rel=12, oth=-3),
   o("surdur", "Güvenlik önce gelir", "Security comes first", "Gözetim sürüyor; Uchiha'nın sabrı tükeniyor.", "The surveillance continues; the Uchiha's patience is running out.", rel=-10, oth=2)], clans=("uchiha",), vil=("konoha",))
t("uchiha_naka", ("Naka Tapınağı'nın gizli odası", "The Naka Shrine's hidden room"),
  ("Uchiha, Naka Tapınağı'nın altındaki taş levhanın yalnız klana ait olduğunu ve kimsenin girmemesini istiyor.", "The Uchiha want the stone tablet beneath the Naka Shrine to remain theirs alone, with no outsider allowed in."),
  [o("kabul", "Tapınak klanındır", "The shrine belongs to the clan", "Naka Tapınağı Uchiha'ya bırakıldı.", "The Naka Shrine was left to the Uchiha.", rel=6),
   o("ara", "ANBU bir kez baksın", "Let ANBU take one look", "ANBU tapınağa girdi; Uchiha bunu unutmayacak.", "ANBU entered the shrine; the Uchiha will not forget it.", rel=-9, rep=1)], clans=("uchiha",))
t("hyuga_byakugan_kacirma", ("Byakugan'ı korumak", "Guarding the Byakugan"),
  ("Hyūga, başka köylerin Byakugan için çocuklarını kaçırmaya çalıştığını söylüyor (kanon: Kumo olayı) ve muhafız istiyor.", "The Hyūga say other villages keep trying to kidnap their children for the Byakugan (as in the Kumo incident) and ask for guards."),
  [o("muhafiz", "Hyūga mahallesine ANBU muhafız (günlük −700)", "ANBU guards for the Hyūga district (−700 per day)", "Hyūga mahallesi artık ANBU korumasında.", "The Hyūga district is now under ANBU guard.", inc=-700, rel=8),
   o("kendi", "Hyūga kendini korur", "The Hyūga can protect themselves", "Hyūga kendi muhafızlarını koydu.", "The Hyūga posted their own guards.", rel=-3)], clans=("hyuga",))
t("hyuga_ana_yan", ("Ana kol – yan kol evliliği", "A main-branch marriage"),
  ("Hyūga ana kolundan biri yan koldan biriyle evlenmek istiyor; klan büyükleri karşı.", "A member of the Hyūga main house wants to marry someone of the branch house; the elders object."),
  [o("izin", "Kage onaylasın", "The Kage approves", "Evlilik oldu; yan kolda umut doğdu.", "The marriage took place; hope stirs in the branch house.", rel=-3, rep=2),
   o("klan", "Klanın iç işi", "The clan's own affair", "Büyükler evliliği engelledi.", "The elders blocked the marriage.", rel=4)], clans=("hyuga",))
t("nara_geyik", ("Nara ormanının geyikleri", "The deer of the Nara forest"),
  ("Nara, kaçak avcıların klan ormanındaki geyikleri vurduğunu söylüyor; geyik boynuzları köyün ilaçları için gerekli.", "The Nara say poachers are shooting the deer in the clan forest; the antlers are needed for the village's medicine."),
  [o("koru", "Ormanı yasak bölge ilan et", "Declare the forest restricted", "Nara ormanı yasak bölge; geyikler korunuyor.", "The Nara forest is restricted; the deer are protected.", rel=7, rep=1),
   o("ilac", "Boynuz ilacını köy satın alsın (günlük +600)", "The village buys the antler medicine (+600 per day)", "Nara geyik ilacı köy hastanesine satılıyor.", "Nara deer medicine is being sold to the village hospital.", inc=600, rel=5)], clans=("nara",))
t("nara_strateji", ("Nara'nın strateji önerisi", "A Nara strategy proposal"),
  ("Nara klan başı köyün sınır savunması için yeni bir plan getirdi; uygulaması pahalı.", "The Nara head brought a new plan for the village's border defense; it is costly to carry out."),
  [o("uygula", "Planı uygula (−9.000)", "Carry out the plan (−9,000)", "Nara planıyla sınır karakolları yeniden düzenlendi.", "The border posts were reorganized according to the Nara plan.", cost=9000, rel=7, rep=3),
   o("sonra", "Sonra bakarız", "We'll look at it later", "Nara başı esneyip gitti: 'Zahmetli.'", "The Nara head yawned and left: 'What a drag.'", rel=-2)], clans=("nara",))
t("akimichi_yemek", ("Akimichi'nin yemek kotası", "The Akimichi food quota"),
  ("Akimichi, klan tekniklerinin çok kalori yaktığını ve köyün erzak payının yetmediğini söylüyor.", "The Akimichi say their clan techniques burn huge amounts of calories and the village ration is not enough."),
  [o("artir", "Erzak payını artır (günlük −900)", "Increase the ration (−900 per day)", "Akimichi'nin erzak payı artırıldı.", "The Akimichi ration was increased.", inc=-900, rel=9),
   o("restoran", "Kendi restoranlarını açsınlar (günlük +500)", "Let them open their own restaurant (+500 per day)", "Akimichi barbekü restoranı açıldı; köy de pay alıyor.", "An Akimichi barbecue restaurant opened; the village takes a share.", inc=500, rel=6),
   NO("Akimichi aç kalmaktan şikâyetçi.", "The Akimichi complain of going hungry.", -6)], clans=("akimichi",))
t("yamanaka_cicek", ("Yamanaka çiçekçisi", "The Yamanaka flower shop"),
  ("Yamanaka, köyün cenaze ve tören çiçeklerini tek başına sağlamak için izin istiyor.", "The Yamanaka ask for the sole right to supply flowers for the village's funerals and ceremonies."),
  [o("izin", "Tek sağlayıcı olsunlar (günlük +400)", "Make them the sole supplier (+400 per day)", "Yamanaka çiçekçisi köyün resmî çiçekçisi oldu.", "The Yamanaka shop became the village's official florist.", inc=400, rel=7, oth=-1),
   NO("Pazarda herkes satabilir.", "Anyone may sell in the market.", -3)], clans=("yamanaka",))
t("yamanaka_sorgu", ("Sorgu birimi ile anlaşmazlık", "A dispute with the interrogation unit"),
  ("Yamanaka, zihin tekniklerinin sorgu biriminde kendilerine sorulmadan kullanıldığını söylüyor.", "The Yamanaka say their mind techniques are used by the interrogation unit without their consent."),
  [o("izin", "Her sorguda klana danışılsın", "Consult the clan on every interrogation", "Yamanaka artık sorguları onaylıyor.", "The Yamanaka now approve each interrogation.", rel=6, rep=-1),
   o("koy", "Köyün güvenliği", "Village security", "Sorgu birimi eskisi gibi çalışıyor.", "The interrogation unit carries on as before.", rel=-5, rep=1)], clans=("yamanaka",))
t("aburame_bocek", ("Böcek kovanları", "The insect hives"),
  ("Komşular Aburame'nin böceklerinden şikâyetçi; Aburame ise kovanlarına daha geniş arazi istiyor.", "The neighbors complain about the Aburame's insects, while the Aburame want more land for their hives."),
  [o("arazi", "Köy dışında arazi ver (−3.000)", "Give them land outside the village (−3,000)", "Aburame kovanları köy dışındaki araziye taşındı.", "The Aburame hives moved to land outside the village.", cost=3000, rel=8, oth=2),
   o("sinir", "Kovanlar mahallede kalsın, sınırlı", "Hives stay in the district, limited", "Aburame kovan sayısını azalttı.", "The Aburame reduced their hives.", rel=-4, oth=2)], clans=("aburame",))
t("inuzuka_kopek", ("Ninja köpeklerinin bakımı", "Care for the ninja hounds"),
  ("Inuzuka, görevde yaralanan ninja köpekleri için veteriner ve tazminat istiyor.", "The Inuzuka ask for a veterinarian and compensation for ninja hounds injured on missions."),
  [o("vet", "Köy veterineri ata (günlük −500)", "Appoint a village veterinarian (−500 per day)", "Ninja köpeklerine köy veterineri atandı.", "A village veterinarian was assigned to the ninja hounds.", inc=-500, rel=9),
   NO("Köpekler klanın sorumluluğunda.", "The hounds are the clan's responsibility.", -6)], clans=("inuzuka",))
t("sarutobi_onur", ("Sarutobi'nin onur yeri", "A place of honor for the Sarutobi"),
  ("Sarutobi, önceki Kage'lerin ailesi olarak törenlerde ön sırada yer istiyor.", "The Sarutobi, as the family of former Kage, ask for the front row at ceremonies."),
  [o("ver", "Ön sıra onlarındır", "The front row is theirs", "Sarutobi törenlerde ön sırada.", "The Sarutobi sit in the front row at ceremonies.", rel=6, oth=-2),
   o("esit", "Her klan eşit", "Every clan is equal", "Sarutobi bunu kibarca kabul etti.", "The Sarutobi accepted it politely.", rel=-2, oth=1)], clans=("sarutobi",))
t("senju_mokuton", ("Mokuton mirası", "The Mokuton legacy"),
  ("Senju, Birinci Hokage'nin Mokuton hücrelerinin köy laboratuvarında incelenmesine karşı çıkıyor.", "The Senju object to the First Hokage's Mokuton cells being studied in the village laboratory."),
  [o("durdur", "Araştırmayı durdur", "Stop the research", "Mokuton araştırması durduruldu.", "The Mokuton research was stopped.", rel=9, rep=-1),
   o("surdur", "Köyün geleceği için gerekli", "It is needed for the village's future", "Araştırma sürüyor; Senju kırgın.", "The research continues; the Senju are hurt.", rel=-8, rep=2)], clans=("senju",))
t("uzumaki_muhur", ("Uzumaki mühür ustalığı", "Uzumaki sealing mastery"),
  ("Uzumaki, köyün mühür işlerinde kendilerine danışılmadığını; oysa en iyi mühürcülerin kendileri olduğunu söylüyor.", "The Uzumaki say they are not consulted on the village's sealing work, though they are the finest sealers."),
  [o("birim", "Mühür birimini Uzumaki yönetsin (günlük −600)", "Let the Uzumaki lead the sealing unit (−600 per day)", "Köyün mühür birimi Uzumaki'ye verildi.", "The village sealing unit was given to the Uzumaki.", inc=-600, rel=9, rep=2),
   NO("Uzumaki'nin teklifi geri çevrildi.", "The Uzumaki offer was declined.", -5)], clans=("uzumaki",))
t("hatake_kilic", ("Beyaz Işık Kılıcı", "The White Light Chakra Sabre"),
  ("Hatake, Beyaz Diş'in kırık kılıcının köy arşivinden klana geri verilmesini istiyor.", "The Hatake ask that the White Fang's broken sabre be returned from the village archive to the clan."),
  [o("ver", "Kılıç klana dönsün", "Return the sabre to the clan", "Beyaz Işık Kılıcı Hatake'ye döndü.", "The White Light Chakra Sabre returned to the Hatake.", rel=8),
   o("arsiv", "Köy mirasıdır", "It is the village's heritage", "Kılıç arşivde kaldı.", "The sabre stayed in the archive.", rel=-4)], clans=("hatake",))
t("kaguya_savas", ("Kaguya'nın savaş arzusu", "The Kaguya thirst for battle"),
  ("Kaguya, köyün barışçı politikasından bıktığını, savaş için yaratıldıklarını söylüyor (kanon: Kiri'ye saldırdılar).", "The Kaguya say they are sick of the village's peaceful policy and were born for war (as when they attacked Kiri)."),
  [o("sinir", "Sınır görevlerine gönder", "Send them on border missions", "Kaguya savaşçıları sınırda.", "The Kaguya warriors are on the border.", rel=8, rep=-1),
   o("disiplin", "Disiplin altına al", "Bring them under discipline", "Kaguya disipline alındı; homurtular büyük.", "The Kaguya were brought under discipline; the muttering is loud.", rel=-8, oth=2)], clans=("kaguya",))
t("yuki_saklanma", ("Saklanan Yuki aileleri", "Hidden Yuki families"),
  ("Yuki, kan soyu savaşlarından sonra saklanan ailelerinin köye dönmesine izin istiyor.", "The Yuki ask that families who went into hiding after the bloodline purges be allowed back into the village."),
  [o("izin", "Dönsünler, korunacaklar", "Let them return under protection", "Saklanan Yuki aileleri köye döndü.", "The hidden Yuki families returned to the village.", rel=10, oth=-2, rep=2),
   NO("Yuki aileleri saklanmaya devam ediyor.", "The Yuki families remain in hiding.", -6)], clans=("yuki",))
t("hozuki_su", ("Hōzuki'nin su hakkı", "The Hōzuki water right"),
  ("Hōzuki, Hydrification tekniği için temiz suya ihtiyaçları olduğunu ve köy kaynağından pay istediklerini söylüyor.", "The Hōzuki say they need clean water for their Hydrification technique and ask for a share of the village spring."),
  [o("ver", "Kaynaktan pay ver", "Grant a share of the spring", "Hōzuki'ye kaynak suyu ayrıldı.", "Spring water was set aside for the Hōzuki.", rel=7, oth=-2),
   NO("Kaynak herkesin.", "The spring belongs to everyone.", -4)], clans=("hozuki",))
t("kiri_kilic", ("Yedi Kılıç'ın varisleri", "Heirs of the Seven Swords"),
  ("%s klanı, Sis'in Yedi Kılıç Ustası'nın kılıçlarından birinin kendi ailesine geçmesini istiyor.", "The %s clan wants one of the Seven Ninja Swordsmen's blades to pass to its family."),
  [o("ver", "Kılıç sınavla verilsin", "The blade will be won through a trial", "Kılıç sınavı açıldı; %s adayı hazırlanıyor.", "A blade trial was announced; the %s candidate is preparing.", rel=7, rep=2),
   NO("Yedi Kılıç köyündür.", "The Seven Swords belong to the village.", -5)], vil=("kiri",))
t("kiri_kan_sis", ("Kanlı Sis geleneği", "The Bloody Mist tradition"),
  ("%s klanı, Akademi'nin eski 'mezuniyet dövüşü' geleneğinin geri gelmesini istiyor (kanon: Kanlı Sis).", "The %s clan wants the Academy's old 'graduation fight' tradition back (the Bloody Mist era)."),
  [o("hayir", "O devir kapandı", "That era is over", "Kanlı Sis geleneği geri gelmeyecek.", "The Bloody Mist tradition will not return.", rel=-4, oth=3, rep=3),
   o("evet", "Güçlüler ayakta kalsın", "Let the strong survive", "Eski gelenek geri döndü; köy korkuyla izliyor.", "The old tradition has returned; the village watches in fear.", rel=8, oth=-6, rep=-5)], vil=("kiri",))
t("suna_kum", ("Kum fırtınası duvarı", "The sandstorm wall"),
  ("%s mahallesi kum fırtınalarıyla doluyor; klan rüzgârkıran duvar istiyor.", "The %s district keeps filling with sandstorms; the clan wants a windbreak wall."),
  [o("duvar", "Duvar ördür (−6.000)", "Build the wall (−6,000)", "%s mahallesine rüzgârkıran duvar örüldü.", "A windbreak wall was built for the %s district.", cost=6000, rel=7),
   NO("%s mahallesi kumu süpürmeye devam edecek.", "The %s district will keep sweeping sand.", -4)], vil=("suna",))
t("suna_kukla", ("Kukla atölyesi", "The puppet workshop"),
  ("%s klanı, kukla ustalarının atölyesinin genişletilmesini istiyor.", "The %s clan asks for its puppet masters' workshop to be expanded."),
  [o("genislet", "Atölyeyi genişlet (−7.000)", "Expand the workshop (−7,000)", "Kukla atölyesi genişledi; yeni kuklalar yapılıyor.", "The puppet workshop was expanded; new puppets are being built.", cost=7000, rel=7, rep=2),
   NO("Atölye bu haliyle yeter.", "The workshop is enough as it is.", -3)], vil=("suna",))
t("suna_su", ("Çölde su payı", "Water share in the desert"),
  ("Çöl yazında %s klanı su payının azaldığını söylüyor.", "In the desert summer, the %s clan says its water share has been cut."),
  [o("artir", "Pay artırılsın (−3.000)", "Raise the share (−3,000)", "%s klanının su payı artırıldı.", "The %s clan's water share was raised.", cost=3000, rel=6, oth=-2),
   NO("Su herkese eşit.", "Water is shared equally.", -4)], vil=("suna",))
t("kumo_kaminari", ("Yıldırım dağının ruhu", "The spirit of the thunder mountain"),
  ("%s klanı, dağın tepesindeki kutsal yıldırım tapınağına yol yapılmasını istiyor.", "The %s clan wants a road built to the sacred thunder shrine on the mountaintop."),
  [o("yol", "Yol yaptır (−5.000)", "Build the road (−5,000)", "Tapınak yolu açıldı.", "The shrine road was opened.", cost=5000, rel=7, rep=1),
   NO("Dağ yolu tehlikeli.", "The mountain road is dangerous.", -3)], vil=("kumo",))
t("kumo_kan", ("Jinchūriki'ye saygı", "Respect for the jinchūriki"),
  ("%s klanı, köyün jinchūriki'sine halkın kötü davrandığını, bunun köye zarar vereceğini söylüyor (kanon: Kumo jinchūriki'sini korur).", "The %s clan says the people mistreat the village jinchūriki and that it will harm the village (Kumo protects its jinchūriki)."),
  [o("ilan", "Jinchūriki'ye saygı ilanı", "Proclaim respect for the jinchūriki", "Kage, jinchūriki'nin köyün kahramanı olduğunu ilan etti.", "The Kage proclaimed the jinchūriki a hero of the village.", rel=6, rep=2),
   o("sessiz", "Halk zamanla alışır", "The people will get used to it", "Halkın tavrı değişmedi.", "The people's attitude did not change.", rel=-3)], vil=("kumo",))
t("iwa_maden", ("Dağ madeni", "The mountain mine"),
  ("%s klanı, köyün maden ocaklarında çalışan üyelerinin tehlikeli koşullardan şikâyet ettiğini söylüyor.", "The %s clan says its members working in the village mines complain of dangerous conditions."),
  [o("guvenli", "Madenleri güçlendir (−6.000)", "Shore up the mines (−6,000)", "Madenler güçlendirildi; kazalar azaldı.", "The mines were shored up; accidents decreased.", cost=6000, rel=7, oth=2),
   o("artir", "Üretimi artır (günlük +1.200)", "Increase output (+1,200 per day)", "Maden üretimi arttı; işçiler yorgun.", "Mine output rose; the workers are exhausted.", inc=1200, rel=-7)], vil=("iwa",))
t("iwa_tas", ("Taş Köyü'nün inadı", "The stubbornness of the Stone"),
  ("%s klanı, Konoha ile yapılan her uzlaşının ihanet olduğunu söylüyor (kanon: eski düşmanlık).", "The %s clan says every compromise with Konoha is a betrayal (the old enmity)."),
  [o("dinle", "Konoha'ya karşı sert dur", "Take a hard line on Konoha", "Iwa'nın Konoha'ya tavrı sertleşti.", "Iwa's stance on Konoha hardened.", rel=7, rep=-1),
   o("ikna", "Barış güçtür", "Peace is strength", "%s klanı ikna olmadı ama dinledi.", "The %s clan was not convinced, but listened.", rel=-3, rep=1)], vil=("iwa",))
t("dojutsu_nakil", ("Göz nakli yasağı", "A ban on eye transplants"),
  ("%s klanı, ölen üyelerinin gözlerinin hastanede saklanmasını değil, yakılmasını istiyor.", "The %s clan wants the eyes of its dead to be burned, not stored at the hospital."),
  [o("yak", "Klanın geleneğine uy", "Follow the clan's custom", "%s ölülerinin gözleri artık geleneğe göre yakılıyor.", "The eyes of the %s dead are now burned according to custom.", rel=8, rep=-1),
   o("sakla", "Gözler köyün güvenliği için saklansın", "The eyes are kept for village security", "Gözler hastane mühründe saklanıyor; %s klanı öfkeli.", "The eyes are kept under hospital seal; the %s clan is angry.", rel=-8, rep=2)], tag=("dojutsu",))
t("kekkei_cocuk", ("Kan soyu çocuklarının eğitimi", "Training bloodline children"),
  ("%s klanı, kan soyu uyanan çocuklarının ayrı eğitilmesi için usta istiyor.", "The %s clan wants masters to train separately the children whose bloodline has awakened."),
  [o("usta", "Usta ata (günlük −500)", "Appoint a master (−500 per day)", "%s çocuklarına usta atandı.", "A master was appointed for the %s children.", inc=-500, rel=7, rep=1),
   NO("Akademi herkesi birlikte eğitir.", "The Academy trains everyone together.", -3)], tag=("dojutsu",))
t("buyuk_kalabalik", ("Klan meclisi salonu", "A clan assembly hall"),
  ("%s klanı o kadar kalabalık ki klan meclisi toplanacak yer bulamıyor.", "The %s clan is so large it has no place for its assembly to meet."),
  [o("salon", "Meclis salonu yaptır (−9.000)", "Build an assembly hall (−9,000)", "%s meclis salonu açıldı.", "The %s assembly hall has opened.", cost=9000, rel=8, oth=-1),
   NO("%s klanı açık havada toplanacak.", "The %s clan will meet in the open air.", -3)], tag=("big",))
t("kucuk_evlilik", ("Soyun tükenmesi", "A dying line"),
  ("%s klanı o kadar küçüldü ki soyun tükenmesinden korkuyor; köyden yeni aileleri klana katmak için izin istiyor.", "The %s clan has dwindled so much it fears its line will die out; it asks permission to adopt new families into the clan."),
  [o("izin", "Evlat edinme ve evliliğe izin", "Allow adoption and marriage into the clan", "%s klanı yeni ailelerle büyüyecek.", "The %s clan will grow with new families.", rel=9, rep=1),
   o("yardim", "Evlenen çiftlere ev ver (−5.000)", "Give homes to couples who marry in (−5,000)", "%s klanına katılan çiftlere ev verildi.", "Couples joining the %s clan were given homes.", cost=5000, rel=10, rep=2)], tag=("small",))

# ------------------------------------------------------------------ üret
def gd_str(s): return json.dumps(s, ensure_ascii=False)
lines = ["extends RefCounted", "## OTOMATİK ÜRETİLDİ: tools/clan_topics_src.py (elle düzenleme; kaynağı değiştirip yeniden üret).",
         "## Klanların makama getirdiği gündelik konular (%d konu). ClanIssues bunları \"konu\" türüyle açar; seçenekler Kage hazinesine bağlı." % len(T),
         "const TOPICS := ["]
en = {}
for x in T:
    opts = []
    for op in x["opts"]:
        opts.append("{\"key\": %s, \"label\": %s, \"out\": %s, \"cost\": %d, \"inc\": %d, \"rel\": %d, \"oth\": %d, \"rep\": %d}" % (
            gd_str(op["key"]), gd_str(op["tr"]), gd_str(op["out_tr"]), op["cost"], op["inc"], op["rel"], op["oth"], op["rep"]))
        en[op["tr"]] = op["en"]; en[op["out_tr"]] = op["out_en"]
    en[x["title"][0]] = x["title"][1]; en[x["text"][0]] = x["text"][1]
    lines.append("\t{\"id\": %s, \"clans\": %s, \"vil\": %s, \"tag\": %s, \"title\": %s, \"text\": %s, \"opts\": [%s]}," % (
        gd_str(x["id"]), gd_str(x["clans"]), gd_str(x["vil"]), gd_str(x["tag"]), gd_str(x["title"][0]), gd_str(x["text"][0]), ", ".join(opts)))
lines.append("]")
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
with open(os.path.join(root, "godot/scripts/core/clan_topics_data.gd"), "w", encoding="utf-8", newline="\n") as f:
    f.write("\n".join(lines) + "\n")
fn = os.path.join(root, "godot/data/i18n/en.json")
raw = open(fn, "rb").read().decode("utf-8"); nl = "\r\n" if "\r\n" in raw else "\n"
cur = json.loads(raw)
add = [k for k in en if k not in cur]
if add:
    body = raw[:raw.rstrip().rfind("}")].rstrip()
    if not body.endswith(","): body += ","
    raw = body + nl + (","+nl).join(json.dumps(k, ensure_ascii=False) + ": " + json.dumps(en[k], ensure_ascii=False) for k in add) + nl + "}" + nl
    json.loads(raw)
    open(fn, "wb").write(raw.encode("utf-8"))
print("konu", len(T), "seçenek", sum(len(x["opts"]) for x in T), "yeni çeviri", len(add))
