# TAİJUTSU TARZLARI ÜRETİCİSİ (2026-12-09): her dövüş tarzı = animedeki karakterin silahsız dövüşü (denk gelen yoksa kendi tasarımım),
# jutsu yok. Hareketler ACCAD Male2 Martial Arts kayıtlarından ölçülür (tokeys.py -> BodyMech anahtarı), tarzın gövde kuralı uygulanır,
# godot/data/anim/tai_<tarz>_<n>.json + godot/data/anim/tai_styles.json (oyun: combat/tai_styles.gd) yazılır.
# python mkstyles.py [tarz1,tarz2,...]   (boş: hepsi)   — sonra oyunda: tbm.gd MEAS + hitfix.py (gerçek iskeletle vuruş anı)
import json, math, os, subprocess, sys
VP = "D:/Naruto 3D Game/_tmp/vp"
AN = "D:/Naruto 3D Game/godot/data/anim"

# kayıt kütüphanesi: ad -> (kaynak, vuran uzuv, vuruş sn, toplam sn, yön, ek argümanlar, TR adı, EN adı, tür)
CL = {
	"jab": ("jab", "wriL", 0.10, 0.28, "feet", "--f0 70 --f1 136", "öndeki elle direkt", "a lead straight", "p"),
	"cross": ("cross", "wriR", 0.12, 0.34, "feet", "", "arka elle direkt", "a rear straight", "p"),
	"hook": ("hook", "wriL", 0.14, 0.38, "feet", "--f0 88 --f1 190", "kroşe", "a hook", "p"),
	"upper": ("upper", "wriR", 0.15, 0.40, "feet", "--f0 59 --f1 215", "aparkat", "an uppercut", "p"),
	"bhook": ("bhook", "wriR", 0.13, 0.36, "feet", "--f0 110 --f1 290", "gövdeye kroşe", "a body hook", "p"),
	"backfist": ("bfr", "wriL", 0.10, 0.28, "feet", "", "ters yumruk", "a backfist", "p"),
	"bodyjab": ("bjl", "wriR", 0.11, 0.32, "hit", "", "karına saplama", "a thrust to the gut", "p"),
	"bodyhook": ("bhr", "wriL", 0.13, 0.36, "feet", "", "alçak kroşe", "a low hook", "p"),
	"front": ("front", "ankL", 0.18, 0.42, "feet", "--f0 40 --f1 150 --hitf 90", "ön tekme", "a front kick", "k"),
	"push": ("push", "ankL", 0.25, 0.55, "feet", "--f0 0 --f1 193", "itme tekmesi", "a push kick", "k"),
	"rh": ("rh8", "ankR", 0.24, 0.55, "feet", "--f0 0 --f1 200", "döner tekme", "a roundhouse kick", "k"),
	"rhhigh": ("rll", "ankR", 0.24, 0.55, "hit", "--hitf 97", "yüksek döner tekme", "a high roundhouse", "k"),
	"rhbody": ("rbr", "ankL", 0.22, 0.50, "hit", "", "böğre tekme", "a kick to the ribs", "k"),
	"rhbodyR": ("rbl", "ankR", 0.22, 0.52, "hit", "--hitf 82", "arka bacakla böğre tekme", "a rear-leg body kick", "k"),
	"side": ("side2", "ankR", 0.24, 0.52, "hit", "", "yan tekme", "a side kick", "k"),
	"sideL": ("skr", "ankL", 0.22, 0.50, "hit", "", "öndeki bacakla yan tekme", "a lead side kick", "k"),
	"back": ("bk5", "ankL", 0.26, 0.58, "feet", "", "geri tekme", "a back kick", "k"),
	"spinback": ("sbk", "ankR", 0.30, 0.62, "feet", "--f0 22 --f1 240", "dönerek geri tekme", "a spinning back kick", "k"),
	"axe": ("axe", "ankL", 0.30, 0.62, "feet", "--f0 137 --f1 327 --hitf 229", "topuk inişi", "a heel drop", "k"),
	"crescent": ("cres13", "ankL", 0.22, 0.50, "hit", "--hitf 113", "yay çizen tekme", "a crescent kick", "k"),
	"spincres": ("rsc19", "ankR", 0.28, 0.62, "hit", "--hitf 122", "dönerek kamçı tekme", "a spinning whip kick", "k"),
	"spincresL": ("rsc20", "ankL", 0.26, 0.55, "hit", "--f0 41 --f1 170 --hitf 113", "geri dönerek yarım ay tekme", "a spinning half-moon kick", "k"),
	"capo": ("capo", "ankR", 0.26, 0.62, "hit", "--hitf 91", "akrobatik tekme", "an acrobatic kick", "k"),
	"double": ("dbl", "ankL", 0.30, 0.62, "feet", "--f0 50 --f1 290 --hitf 156", "aynı bacakla çift tekme", "a double kick", "k"),
	"rhl": ("rhl10", "ankR", 0.26, 0.60, "hit", "--f0 30 --f1 175 --hitf 104", "güçlü yüksek tekme", "a powerful high kick", "k"),
	"sweep": ("capo", "ankR", 0.22, 0.50, "feet", "--f0 26 --f1 188 --hitf 91", "alçak süpürme", "a low sweep", "s"),
}

# gövde kuralları (anahtar sonrası): her biri anahtar listesini değiştirir; zarf uçlarda 0 (zincir temiz)
def _env(t, L):
	return math.sin(math.pi * min(1.0, max(0.0, t / L)))
def r_snake(d, k, t, L):
	e = _env(t, L); ph = 2 * math.pi * 1.25 * t / L
	k["hip"][1] -= 0.07; k["cy"] = k.get("cy", 0) + 12 * e * math.sin(ph); k["rl"] = k.get("rl", 0) + 9 * e * math.sin(ph - 0.9)
	k["ln"] = k.get("ln", 0) + 6 * e * math.sin(ph - 1.8) + 5 * e; k["hdy"] = k.get("hdy", 0) - 8 * e * math.sin(ph)
def r_low(d, k, t, L):
	e = _env(t, L); k["hip"][1] -= 0.06 + 0.04 * e; k["ln"] = k.get("ln", 0) + 8 * e; k["hdp"] = k.get("hdp", 0) - 6 * e
def r_heavy(d, k, t, L):
	e = _env(t, L); k["hip"][1] -= 0.04 * e; k["ln"] = k.get("ln", 0) + 5 * e
	for f in ("lf", "rf"):
		if f in k: k[f][0] *= 1.12
def r_wide(d, k, t, L):
	k["lf"][0] += 0.05; k["rf"][0] -= 0.05; k["hip"][1] -= 0.04
def r_upright(d, k, t, L):
	e = _env(t, L); k["ln"] = k.get("ln", 0) - 4 * e; k["hdp"] = k.get("hdp", 0) + 3 * e
def r_bounce(d, k, t, L):
	k["hip"][1] += 0.015 * math.sin(2 * math.pi * 3 * t / L) * _env(t, L)
def r_feral(d, k, t, L):
	r_low(d, k, t, L); e = _env(t, L); k["cy"] = k.get("cy", 0) + 6 * e * math.sin(2 * math.pi * t / L)
def r_sweep(d, k, t, L):
	# alçak süpürme (Konoha Reppū kuralı, lowkick.py): kalça çöker, tekme bileği yere iner, gövde dik
	th = d["hit"]
	ss = lambda a, b, x: (lambda u: u * u * (3 - 2 * u))(min(1, max(0, (x - a) / max(1e-6, b - a))))
	w = ss(0, th * 0.8, t) * (1 - ss(th + 0.08, L - 0.06, t))
	k["hip"][1] -= 0.36 * w; k["rf"][1] = k["rf"][1] * (1 - 0.88 * w)
	k["ln"] = k.get("ln", 0) * (1 - 0.8 * w) + 12 * w; k["pr"] = k.get("pr", 0) * (1 - 0.75 * w); k["rl"] = k.get("rl", 0) * (1 - 0.5 * w)
RULES = {"snake": r_snake, "low": r_low, "heavy": r_heavy, "wide": r_wide, "upright": r_upright, "bounce": r_bounce, "feral": r_feral}

# savaş duruşları (TaiStyles.stance): ölçülmüş sekmenin üstüne gövde / el yerleşimi; hands = duruştaki el şekli
P = {
	"boxer": {},
	"heavy": {"hip": -0.07, "ln": 6, "wide": 0.06, "lh": {"c": [0.09, 0.24, 0.28]}, "rh": {"c": [-0.11, 0.22, 0.2]}},
	"kabuki": {"hip": -0.1, "ln": 4, "wide": 0.08, "hy": 8, "cy": 20, "hdy": -22, "lh": {"r": [0.05, 0.05, 1.0], "e": 0.86, "em": [0.6, -0.75, 0.1]}, "rh": {"c": [-0.26, 0.42, -0.06]},
		"hands": {"open": {"Left": [0, 0.85, 0.5]}, "fist": {"Right": 0.6}}},
	"palm": {"hip": -0.06, "ln": 4, "hy": 6, "cy": 10, "hdy": -10, "lh": {"r": [0.06, 0.12, 1.0], "e": 0.9, "em": [0.6, -0.75, 0.1]}, "rh": {"c": [-0.06, 0.16, 0.22]},
		"hands": {"open": {"Left": [0, 0.9, 0.44], "Right": [0, 0.6, 0.8]}}},
	"feral": {"hip": -0.13, "ln": 18, "hdp": -14, "lh": {"r": [0.22, -0.3, 1.0], "e": 0.8}, "rh": {"r": [-0.22, -0.36, 1.0], "e": 0.72},
		"sway": [5, 3, 0.01], "hands": {"open": {"Left": [0, -0.2, 1], "Right": [0, -0.2, 1]}, "fist": {"Left": 0.3, "Right": 0.3}}},
	"upright": {"hip": 0.02, "ln": -3, "lh": {"c": [0.1, 0.06, 0.24]}, "rh": {"c": [-0.12, 0.0, 0.15]}, "hands": {"fist": {"Left": 0.6, "Right": 0.6}}},
	"minimal": {"hip": 0.02, "ln": -2, "hy": 10, "cy": 18, "hdy": -18, "lh": {"c": [0.17, -0.22, 0.02]}, "rh": {"c": [-0.17, -0.22, 0.02]}, "hands": {"fist": {"Left": 0.4, "Right": 0.4}}},
	"onehand": {"hip": -0.04, "lh": {"r": [0.1, 0.02, 1.0], "e": 0.8, "em": [0.6, -0.75, 0.1]}, "rh": {"c": [-0.08, 0.21, 0.17]},
		"hands": {"open": {"Left": [0, 0.5, 0.86]}, "fist": {"Right": 1}}},
	"bounce": {"hip": -0.03, "sway": [3, 2, 0.02], "lh": {"c": [0.07, 0.24, 0.3]}, "rh": {"c": [-0.09, 0.2, 0.2]}},
	"lean": {"hip": -0.06, "ln": 12, "wide": 0.04, "lh": {"c": [0.12, 0.12, 0.3]}, "rh": {"c": [-0.14, 0.1, 0.22]}},
	"graceful": {"hip": -0.02, "ln": -2, "hy": 6, "cy": 14, "hdy": -14, "lh": {"r": [0.22, -0.42, 1.0], "e": 0.9}, "rh": {"r": [-0.3, 0.5, 0.45], "e": 0.75},
		"sway": [4, 2, 0.0], "hands": {"open": {"Left": [0, 0.3, 0.95], "Right": [0, 0.6, 0.8]}}},
	"claw": {"hip": -0.07, "ln": 10, "lh": {"r": [0.16, 0.05, 1.0], "e": 0.82}, "rh": {"c": [-0.1, 0.18, 0.24]},
		"sway": [4, 3, 0.01], "hands": {"open": {"Left": [0, 0.2, 1], "Right": [0, 0.2, 1]}, "fist": {"Left": 0.35, "Right": 0.35}}},
}
FIN = {  # bitiriş türleri (6. adım)
	"launch": {"knock": 14.0, "launch": 3.0, "heavy": True},
	"slam": {"knock": 3.0, "heavy": True},
	"blast": {"knock": 18.0, "heavy": True},
}
MID = [{}, {"knock": 1.5, "stun": 0.3}, {"knock": 3.0}, {"knock": 2.0, "stun": 0.5}, {"knock": 6.0}]

# tarz: karakter (TR, EN), duruş, kurallar, tempo, el (1 yumruk / -1 açık / -0.6 pençe), ses, bitiriş, [6 hareket], blink adımları
S = {
	"gama": ("Jiraiya", "Jiraiya", "kabuki", ["heavy", "wide"], 1.08, 1.0, "hit_heavy", "slam", ["cross", "bodyhook", "side", "rh", "push", "axe"], []),
	"chidori": ("Sasuke (Shippūden)", "Sasuke (Shippūden)", "onehand", ["upright"], 0.92, 1.0, "punch", "launch", ["backfist", "cross", "rhhigh", "spincresL", "sideL", "double"], []),
	"hiraishin": ("Minato", "Minato", "onehand", ["upright"], 0.88, 1.0, "punch", "launch", ["jab", "upper", "rhbody", "back", "front", "spinback"], [1, 3, 5]),
	"tip": ("Tsunade", "Tsunade", "heavy", ["heavy"], 1.1, 1.0, "hit_heavy", "slam", ["cross", "hook", "upper", "push", "rh", "axe"], []),
	"jinton": ("Ōnoki", "Ōnoki", "upright", ["upright"], 0.95, -1.0, "punch", "blast", ["bodyjab", "backfist", "front", "crescent", "sideL", "push"], []),
	"juken": ("Neji / Hinata", "Neji / Hinata", "palm", ["upright"], 0.92, -1.0, "punch", "blast", ["jab", "cross", "bodyjab", "bodyhook", "front", "upper"], []),
	"akimichi": ("Chōji", "Chōji", "heavy", ["heavy", "wide"], 1.12, 1.0, "hit_heavy", "blast", ["cross", "hook", "bodyhook", "push", "rh", "upper"], []),
	"inuzuka": ("Kiba", "Kiba", "feral", ["feral"], 0.92, -0.6, "punch", "launch", ["hook", "bodyhook", "backfist", "crescent", "spincresL", "capo"], []),
	"kaguya": ("Kimimaro", "Kimimaro", "graceful", ["upright"], 0.95, -1.0, "punch", "launch", ["crescent", "spincres", "sideL", "rhhigh", "back", "spinback"], []),
	"hozuki": ("Suigetsu", "Suigetsu", "bounce", ["bounce"], 1.0, 1.0, "punch", "launch", ["jab", "hook", "front", "rh", "upper", "double"], []),
	"aburame": ("Shino", "Shino", "minimal", ["upright"], 1.0, 0.6, "punch", "blast", ["jab", "cross", "front", "push", "bodyjab", "side"], []),
	"jugo": ("Jūgo", "Jūgo", "lean", ["heavy", "low"], 1.12, 1.0, "hit_heavy", "blast", ["hook", "upper", "bhook", "rh", "axe", "push"], []),
	"yuki": ("Haku", "Haku", "graceful", ["upright"], 0.88, -1.0, "punch", "launch", ["front", "crescent", "rhbody", "sideL", "spincresL", "rhl"], []),
	"sabaku": ("Gaara", "Gaara", "minimal", ["upright"], 1.05, 1.0, "hit_heavy", "blast", ["cross", "upper", "push", "side", "back", "front"], []),
	"sakin": ("Rasa", "Rasa", "upright", ["upright", "heavy"], 1.08, 1.0, "hit_heavy", "blast", ["cross", "bhook", "push", "side", "rh", "back"], []),
	"satetsu": ("Üçüncü Kazekage", "the Third Kazekage", "upright", ["upright"], 1.0, 1.0, "punch", "launch", ["cross", "hook", "front", "rhbodyR", "side", "spinback"], []),
	"uzumaki": ("Naruto", "Naruto", "bounce", ["bounce"], 0.98, 1.0, "punch", "launch", ["jab", "cross", "hook", "front", "rh", "upper"], []),
	"yotsuki": ("Raikage A", "Raikage A", "lean", ["heavy"], 1.05, 1.0, "hit_heavy", "slam", ["cross", "hook", "push", "rh", "upper", "axe"], []),
	"kakuzu": ("Kakuzu", "Kakuzu", "upright", ["heavy"], 1.1, 1.0, "hit_heavy", "blast", ["cross", "upper", "bhook", "push", "side", "back"], []),
	"hachibi": ("Killer B", "Killer B", "bounce", ["bounce"], 0.98, 1.0, "hit_heavy", "launch", ["hook", "rh", "capo", "spincres", "double", "rhl"], []),
	"silah": ("Tenten", "Tenten", "upright", ["upright"], 0.92, 1.0, "punch", "launch", ["jab", "front", "rhbody", "crescent", "sideL", "spincresL"], []),
	"jin_shukaku": ("Gaara (Shukaku)", "Gaara (Shukaku)", "lean", ["heavy", "low"], 1.1, -0.6, "hit_heavy", "slam", ["hook", "upper", "bhook", "rh", "push", "axe"], []),
	"jin_matatabi": ("Yugito", "Yugito", "claw", ["feral"], 0.9, -0.6, "punch", "launch", ["backfist", "bodyhook", "crescent", "spincres", "capo", "rhl"], []),
	"jin_isobu": ("Yagura", "Yagura", "upright", ["upright"], 1.0, 1.0, "punch", "blast", ["jab", "cross", "push", "side", "front", "back"], []),
	"jin_son_goku": ("Rōshi", "Rōshi", "heavy", ["heavy"], 1.08, 1.0, "hit_heavy", "slam", ["cross", "hook", "upper", "bhook", "push", "axe"], []),
	"jin_kokuo": ("Han", "Han", "lean", ["heavy"], 1.05, 1.0, "hit_heavy", "launch", ["front", "rh", "side", "rhhigh", "back", "spinback"], []),
	"jin_saiken": ("Utakata", "Utakata", "graceful", ["upright"], 0.98, -1.0, "punch", "blast", ["crescent", "front", "sideL", "rhbody", "spincresL", "push"], []),
	"jin_chomei": ("Fū", "Fū", "bounce", ["bounce"], 0.9, 1.0, "punch", "launch", ["front", "crescent", "capo", "spincres", "double", "rhl"], []),
	"jin_gyuki": ("Killer B (Gyūki)", "Killer B (Gyūki)", "bounce", ["bounce", "heavy"], 1.0, 1.0, "hit_heavy", "launch", ["cross", "hook", "rh", "capo", "double", "upper"], []),
	"jubi": ("Madara / Obito", "Madara / Obito", "upright", ["upright"], 0.95, 1.0, "hit_heavy", "blast", ["backfist", "cross", "side", "rhhigh", "back", "spinback"], []),
	"jin_kurama": ("Naruto (Kurama)", "Naruto (Kurama)", "bounce", ["bounce"], 0.95, 1.0, "hit_heavy", "launch", ["jab", "hook", "upper", "rh", "front", "double"], []),
	"rinnegan": ("Pain (Tendō)", "Pain (Deva Path)", "minimal", ["upright"], 1.0, 1.0, "punch", "blast", ["cross", "bodyjab", "side", "back", "rhbody", "push"], []),
	"kagit": ("Konan", "Konan", "graceful", ["upright"], 0.95, -1.0, "punch", "launch", ["front", "crescent", "sideL", "spincresL", "rhbody", "rhl"], []),
	"sumi": ("Sai", "Sai", "upright", ["upright"], 0.92, 1.0, "punch", "launch", ["jab", "backfist", "front", "sideL", "rhbodyR", "spinback"], []),
	"akasuna": ("Sasori", "Sasori", "minimal", ["upright"], 1.0, 0.6, "punch", "blast", ["jab", "bodyjab", "front", "push", "side", "back"], []),
	"kil": ("Deidara", "Deidara", "upright", [], 0.98, 1.0, "punch", "launch", ["jab", "cross", "front", "rh", "side", "spincres"], []),
	"nara": ("Shikamaru", "Shikamaru", "minimal", [], 1.02, 1.0, "punch", "blast", ["jab", "cross", "push", "front", "bodyhook", "side"], []),
	"hatake": ("Kakashi", "Kakashi", "onehand", [], 0.92, 1.0, "punch", "launch", ["jab", "sweep", "rhhigh", "back", "side", "spinback"], []),
	"sarutobi": ("Asuma / Hiruzen", "Asuma / Hiruzen", "boxer", [], 0.98, 1.0, "punch", "launch", ["jab", "cross", "hook", "upper", "bhook", "rh"], []),
	"senju": ("Hashirama", "Hashirama", "heavy", ["heavy"], 1.05, 1.0, "hit_heavy", "slam", ["cross", "hook", "front", "rh", "upper", "axe"], []),
	"kurosuki": ("Raiga", "Raiga", "lean", ["low"], 1.0, 1.0, "hit_heavy", "blast", ["hook", "upper", "rh", "axe", "side", "push"], []),
	"iburi": ("Iburi ninjası", "an Iburi ninja", "upright", ["upright"], 0.95, 1.0, "punch", "launch", ["cross", "bodyjab", "front", "crescent", "side", "back"], []),
	"kamizuru": ("Kamizuru ninjası", "a Kamizuru ninja", "claw", ["low"], 0.95, -0.6, "punch", "launch", ["jab", "hook", "front", "crescent", "sideL", "spincresL"], []),
	"ranton": ("Darui", "Darui", "minimal", [], 1.02, 1.0, "hit_heavy", "blast", ["cross", "bodyhook", "side", "back", "rh", "push"], []),
	"yoton": ("Kurotsuchi", "Kurotsuchi", "heavy", ["heavy"], 1.05, 1.0, "hit_heavy", "slam", ["cross", "hook", "push", "rh", "upper", "axe"], []),
	"bakuton": ("Gari", "Gari", "lean", ["heavy"], 1.02, 1.0, "hit_heavy", "blast", ["jab", "cross", "hook", "upper", "bhook", "push"], []),
	"shakuton": ("Pakura", "Pakura", "graceful", ["upright"], 0.95, -1.0, "punch", "launch", ["front", "crescent", "sideL", "rhbody", "spincresL", "back"], []),
	"shoton": ("Guren", "Guren", "graceful", ["upright"], 0.98, -1.0, "punch", "blast", ["front", "rhbody", "sideL", "crescent", "spincres", "push"], []),
	"mokuton": ("Yamato", "Yamato", "upright", ["upright"], 1.0, 1.0, "punch", "launch", ["jab", "cross", "front", "side", "rhbodyR", "back"], []),
	"koton": ("Kōton savaşçısı", "a Steel Release fighter", "heavy", ["heavy", "wide"], 1.12, 1.0, "hit_heavy", "slam", ["cross", "hook", "upper", "bhook", "push", "axe"], []),
	"taiton": ("Taiton savaşçısı", "a Typhoon Release fighter", "bounce", ["bounce"], 0.9, -1.0, "punch", "launch", ["jab", "backfist", "rhbody", "crescent", "spincresL", "capo"], []),
	"meiton": ("Meiton savaşçısı", "a Dark Release fighter", "upright", ["upright"], 1.0, -1.0, "punch", "blast", ["cross", "bodyjab", "side", "rh", "back", "spinback"], []),
	"jinsoku": ("Jinton (Hız) savaşçısı", "a Swift Release fighter", "bounce", ["bounce"], 0.85, 1.0, "punch", "launch", ["jab", "cross", "front", "rhbody", "sideL", "double"], []),
	"deiton": ("Deiton savaşçısı", "a Mud Release fighter", "lean", ["heavy", "low"], 1.08, 1.0, "hit_heavy", "slam", ["hook", "bodyhook", "push", "rh", "axe", "side"], []),
}


def gen(st):
	who, who_en, pst, rules, tempo, hand, snd, fin, moves, blink = S[st]
	names = []
	for n, mv in enumerate(moves):
		src, eff, th, tl, fw, extra, _, _, kind = CL[mv]
		nm = "tai_%s_%d" % (st, n)
		args = ["python", "tokeys.py", src, "--out", nm, "--eff", eff, "--thit", "%.3f" % (th * tempo), "--tlen", "%.3f" % (tl * tempo), "--fw", fw, "--bin", "0.04", "--bout", "0.12"] + extra.split()
		r = subprocess.run(args, cwd=VP, capture_output=True, text=True, encoding="utf-8", errors="ignore")
		if r.returncode != 0:
			print("HATA", st, mv, r.stderr[-400:]); sys.exit(1)
		p = "%s/%s.json" % (AN, nm)
		d = json.load(open(p))
		L = d["len"]
		for k in d["keys"]:
			for rn in rules:
				RULES[rn](d, k, k["t"], L)
			if kind == "s":
				r_sweep(d, k, k["t"], L)
		if kind == "s":
			d["eff_y"] = round(d.get("eff_y", 0.3) * 0.25, 3); d["low"] = True
		d["tai"] = "%s/%s" % (st, mv)
		json.dump(d, open(p, "w"))
		names.append(nm)
	mods = [dict(m) for m in MID] + [dict(FIN[fin])]
	if hand < 0:   # açık el tarzında tekmeler yine de serbest el
		pass
	fist = []
	for mv in moves:
		k = CL[mv][8]
		fist.append([hand, hand] if k == "p" else [max(hand, 0.4), max(hand, 0.4)])
	pz = dict(P[pst])
	hands = pz.pop("hands", {}) or {"fist": {"Left": 1.0, "Right": 1.0}}
	return {"names": names, "mods": mods, "fist": fist, "stance": pz, "hands": hands, "sound": [snd, 1.0], "blink": blink, "moves": moves,
		"who": who, "who_en": who_en}


def desc(st, e):
	tr = [CL[m][6] for m in e["moves"]]; en = [CL[m][7] for m in e["moves"]]
	b = "; hızlı adımlarla rakibin arkasına / yanına geçer (Hiraishin hızı, bıçak yok)" if e["blink"] else ""
	be = "; flickers behind or beside the opponent between blows (Hiraishin speed, no kunai)" if e["blink"] else ""
	fin_tr = {"launch": "rakibi uçurur", "slam": "rakibi yere serer", "blast": "rakibi savurur"}[S[st][7]]
	fin_en = {"launch": "sends the opponent flying", "slam": "puts the opponent on the ground", "blast": "blasts the opponent away"}[S[st][7]]
	t = "Saf taijutsu, jutsu yok — %s gibi dövüşür: %s; bitiriş %s %s%s." % (e["who"], ", ".join(tr[:5]), tr[5], fin_tr, b)
	n = "Pure taijutsu, no jutsu — fights like %s: %s; the finisher, %s, %s%s." % (e["who_en"], ", ".join(en[:5]), en[5], fin_en, be)
	return t, n


if __name__ == "__main__":
	only = sys.argv[1].split(",") if len(sys.argv) > 1 and sys.argv[1] else list(S.keys())
	pf = AN + "/tai_styles.json"
	data = json.load(open(pf, encoding="utf-8")) if os.path.exists(pf) else {}
	descs = {}
	for st in only:
		e = gen(st)
		dt, de = desc(st, e)
		e["desc"] = dt; e["desc_en"] = de
		data["style_" + st] = e
		print(st, "tamam:", ", ".join(e["moves"]))
	json.dump(data, open(pf, "w", encoding="utf-8"), ensure_ascii=False, indent=0)
