# -*- coding: utf-8 -*-
"""Köylülerin oyuncuya rütbesine göre sözleri (2026-11-30; kullanıcı: "Kage'yim, köylü bana Kage gibi davranmıyor; tüm rütbeler
için ayrı replik; koşunca 'burada koşamazsın' diyor, sen kimsin"). Üretir: godot/scripts/core/rank_lines.gd + en.json.
    python tools/rank_lines_src.py
Anahtar: rütbe (0 öğrenci, 1 genin, 2 chūnin, 3 jōnin, 4 ANBU — tanınmaz, 5 Kage adayı, 6 Kage) × konuşan (a yetişkin, e yaşlı, k çocuk);
"bump" = koşarken çarpınca. %s = Kage unvanı (Hokage...)."""
import json, os

L = {
 "0a": [("Akademi'de ilk yıl mı? Sabırlı ol, hepimiz oradan geçtik.", "First year at the Academy? Be patient; we all went through it."),
        ("Shuriken'i bileğinle değil, omzunla at; babam hep öyle derdi.", "Throw the shuriken from the shoulder, not the wrist; my father always said so."),
        ("Mezuniyet sınavı ne zaman? Bunshin'i çalışıyor musun?", "When is the graduation exam? Have you been practicing Bunshin?"),
        ("Çantan açık kalmış, kalemlerin dökülecek.", "Your bag is open; your pencils will fall out.")],
 "0e": [("Akademi öğrencisi ha... Benim torunum da senin yaşında.", "An Academy student, eh... My grandchild is your age."),
        ("Derslerine çalış evladım; ninja olmak sabır ister.", "Study hard, child; being a ninja takes patience.")],
 "0k": [("Sen de akademidesin, değil mi? Hangi sınıftasın?", "You're at the Academy too, right? Which class are you in?"),
        ("Teneffüste benimle saklambaç oynar mısın?", "Will you play hide-and-seek with me at recess?")],
 "1a": [("Genin-san! İlk görevin nasıl geçti?", "Genin-san! How did your first mission go?"),
        ("Bizim kedi yine kaçtı... D-rank yazdıracağım, belki sana denk gelir.", "Our cat ran off again... I'll file a D-rank; maybe it'll be yours."),
        ("Alın bandın yeni gibi parlıyor; daha yeni mezun oldun herhalde.", "Your headband still shines like new; you must have just graduated."),
        ("Sensei'n kim? Takımınız iyi anlaşıyor mu?", "Who is your sensei? Does your team get along?")],
 "1e": [("Genin olmuşsun ha! Benim zamanımda genin'ler savaşa giderdi.", "A genin now, eh! In my day, genin went to war."),
        ("Dikkatli ol evlat; ilk görevler sandığın kadar kolay değil.", "Be careful, child; first missions are not as easy as you think.")],
 "1k": [("Vay, gerçek bir ninja! Bana bir jutsu göster!", "Wow, a real ninja! Show me a jutsu!"),
        ("Alın koruyucun çok havalı! Ben de bir gün takacağım.", "Your headband is so cool! I'll wear one someday.")],
 "2a": [("Chūnin-san, sınavı geçtiğini duydum. Tebrikler!", "Chūnin-san, I heard you passed the exam. Congratulations!"),
        ("Yeleğin yakışmış. Takım liderliği zor mu?", "The vest suits you. Is leading a team hard?"),
        ("Sınırdaki devriyeler sizin sayenizde huzurlu.", "The border patrols keep us safe thanks to people like you."),
        ("Chūnin'ler olmasa bu köy bir gün bile dönmezdi.", "Without the chūnin, this village wouldn't run for a single day.")],
 "2e": [("Bir zamanlar ben de chūnin'dim... dizlerim izin verirdi o zaman.", "I was a chūnin once... back when my knees allowed it."),
        ("Takımını koru evlat; lider, takımından son ayrılan olur.", "Protect your team, child; the leader is the last to leave.")],
 "2k": [("Chūnin yeleği! Cebinde ne var, kunai mı?", "A chūnin vest! What's in the pockets, kunai?"),
        ("Annem chūnin'lerin çok güçlü olduğunu söylüyor!", "My mom says chūnin are really strong!")],
 "3a": [("Jōnin-sama, yine uzun bir göreve mi?", "Jōnin-sama, off on another long mission?"),
        ("Öğrencileriniz sizi çok övüyor, Jōnin-sama.", "Your students speak very highly of you, Jōnin-sama."),
        ("Geçen haftaki baskında sizi gördüm. Sağ olun.", "I saw you during last week's raid. Thank you."),
        ("Köyün yükünü siz taşıyorsunuz; biraz dinlenin.", "You carry the village's burden; get some rest.")],
 "3e": [("Senin gibi jōnin'ler varken bu köy yıkılmaz.", "With jōnin like you, this village will never fall."),
        ("Savaşı gördüm evlat; barışın kıymetini bil.", "I have seen war, child; cherish the peace.")],
 "3k": [("Jōnin! Kocaman bir ninja! Takımın var mı?", "A jōnin! A big ninja! Do you have a team?"),
        ("Gerçekten Kage ile konuşuyor musun?", "Do you really talk to the Kage?")],
 "4a": [("Merhaba.", "Hello."), ("Kolay gelsin.", "Take care."), ("Bugün hava güzel, değil mi?", "Lovely weather today, isn't it?"),
        ("(başıyla selam verir)", "(nods in greeting)")],
 "4e": [("Hm. (başını hafifçe eğer)", "Hm. (nods slightly)"), ("Gençler hep acele içinde...", "The young are always in a hurry...")],
 "4k": [("Sen de mi ninjasın? Maskesiz ninja mısın?", "Are you a ninja too? A ninja without a mask?"),
        ("Benimle top oynar mısın?", "Will you play ball with me?")],
 "5a": [("Kage adayı olduğunuz konuşuluyor, Jōnin-sama.", "They say you are a candidate for Kage, Jōnin-sama."),
        ("Herkes bir sonraki %s'in siz olacağını söylüyor.", "Everyone says you will be the next %s."),
        ("Konsey sizi seçerse köy güvende olur.", "If the council chooses you, the village will be safe.")],
 "5e": [("Gözlerinde ateş var. Şapka sana yakışacak.", "There is fire in your eyes. The hat will suit you."),
        ("Bir %s'i yetiştirmek bütün köyü ister.", "It takes the whole village to raise a %s.")],
 "5k": [("Sen %s mi olacaksın?! Bana imza verir misin?", "Are you going to be %s?! Can I have your autograph?")],
 "6a": [("%s-sama! Hoş geldiniz.", "%s-sama! Welcome."),
        ("(saygıyla eğilir) %s-sama.", "(bows respectfully) %s-sama."),
        ("%s-sama, köyümüz sizinle güvende.", "%s-sama, our village is safe with you."),
        ("%s-sama, mahallemizin yolu hâlâ çamur... Bir bakabilir misiniz?", "%s-sama, the road in our neighborhood is still mud... Could you look into it?"),
        ("Oğlum yeni genin oldu, %s-sama. Bir gün sizin takımınızda olmak istiyor.", "My son just became a genin, %s-sama. He wants to serve under you one day."),
        ("Pazardaki fiyatlar arttı, %s-sama; tüccarlar konseyden çekiniyor.", "Market prices have gone up, %s-sama; the merchants are wary of the council."),
        ("Geçen ayki festivali unutmadık, %s-sama. Sağ olun.", "We haven't forgotten last month's festival, %s-sama. Thank you."),
        ("%s-sama! Sizi böyle sokakta görmek ne güzel.", "%s-sama! How nice to see you out in the streets."),
        ("Korumalarınız sizden hiç ayrılmıyor, %s-sama. İyi ki varlar.", "Your guards never leave your side, %s-sama. Good thing, too."),
        ("%s-sama, kayadaki yüzünüz çok güzel oymuşlar!", "%s-sama, they carved your face on the rock beautifully!")],
 "6e": [("%s-sama... bu yaşta bir %s görmek nasip oldu.", "%s-sama... to live long enough to see a %s like you."),
        ("(ayağa kalkmaya çalışır) %s-sama!", "(tries to stand up) %s-sama!"),
        ("Köyün iradesi sizde yaşıyor, %s-sama.", "The will of the village lives in you, %s-sama."),
        ("Ben önceki %s'leri de gördüm. Siz de onlar gibi olun, %s-sama.", "I saw the %ss before you. Be like them, %s-sama.")],
 "6k": [("%s-sama!! (koşarak gelir)", "%s-sama!! (comes running)"), ("Büyüyünce ben de %s olacağım!", "When I grow up I'll be %s too!"),
        ("Annee! %s-sama burada!", "Mooom! %s-sama is here!"), ("%s-sama, şapkanızı bir kez takabilir miyim?", "%s-sama, can I try on your hat just once?")],
 # çarpınca (koşarken)
 "bump_low": [("Hey! Dikkat et!", "Hey! Watch it!"), ("Ay! Önüne baksana!", "Ow! Look where you're going!"), ("Koşma şurada!", "Don't run around here!"), ("Ninjalar hep acelede...", "Ninja are always in a hurry...")],
 "bump_mid": [("Ah! Pardon, Jōnin-sama.", "Oh! Sorry, Jōnin-sama."), ("Acil bir görev mi? Yol açayım!", "An urgent mission? Let me get out of the way!"), ("Ay! ...Sorun değil, sorun değil.", "Ow! ...It's fine, it's fine.")],
 "bump_kage": [("A-affedersiniz, %s-sama! Önünüzü kestim!", "F-forgive me, %s-sama! I got in your way!"), ("%s-sama! Bir sorun mu var? (kenara çekilir)", "%s-sama! Is something wrong? (steps aside)"),
               ("Yol açın! %s-sama geçiyor!", "Make way! %s-sama is coming through!"), ("(eğilerek kenara çekilir) Özür dilerim, %s-sama.", "(bows and steps aside) My apologies, %s-sama.")],
}

lines = ["extends RefCounted", "## OTOMATİK ÜRETİLDİ: tools/rank_lines_src.py. Köylülerin oyuncuya rütbesine göre sözleri (%s = Kage unvanı).", "const LINES := {"]
en = {}
for k, arr in L.items():
    lines.append("\t%s: [%s]," % (json.dumps(k), ", ".join(json.dumps(a, ensure_ascii=False) for a, _ in arr)))
    for a, b in arr:
        en[a] = b
lines.append("}")
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
open(os.path.join(root, "godot/scripts/core/rank_lines.gd"), "w", encoding="utf-8", newline="\n").write("\n".join(lines) + "\n")
fn = os.path.join(root, "godot/data/i18n/en.json")
raw = open(fn, "rb").read().decode("utf-8"); nl = "\r\n" if "\r\n" in raw else "\n"
cur = json.loads(raw)
add = [k for k in en if k not in cur]
if add:
    body = raw[:raw.rstrip().rfind("}")].rstrip()
    if not body.endswith(","): body += ","
    raw = body + nl + ("," + nl).join(json.dumps(k, ensure_ascii=False) + ": " + json.dumps(en[k], ensure_ascii=False) for k in add) + nl + "}" + nl
    json.loads(raw); open(fn, "wb").write(raw.encode("utf-8"))
print("satır", sum(len(v) for v in L.values()), "yeni çeviri", len(add))
