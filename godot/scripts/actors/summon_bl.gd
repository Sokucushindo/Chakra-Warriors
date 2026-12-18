extends Node
## Blender'da üretilen çağrı hayvanı (iskelet + hareketler glb içinde): modeli kurar, hareketleri sürer, kendi tekniklerini uygular.
## Iwahibiki (Kusagakure, Taş Kurbağa Sözleşmesi): üç tekniği sırayla ve uzaklığa göre kullanır. Etki anları glb'deki karelerdir (30 kare/sn).

const DIR := "res://assets/chars/kuchiyose/"
const GLB := {"iwahibiki": {"path": DIR + "iwahibiki/iwahibiki.glb", "h": 14.0, "shadow": Color(0.34, 0.3, 0.36),
	"stand": ["head", Vector3(0.0, 9.98, -10.0)],   # binici: gözlerin arası, kafanın düz tepesi (kanon: çağıran çağrısının başında durur)
	"fx": ["davul", "tas_yagmuru", "gomul"], "run": 15.33, "walk": 3.98, "hit_a": 19, "hit_b": 25, "land": 13.0,
	"arts": ["davul", "tas", "gomul"]},
	"toad_boss": {"path": DIR + "gamabunta/gamabunta.glb", "h": 17.0, "shadow": Color(0.36, 0.24, 0.3), "stand": ["head_top", Vector3(0.0, 16.6, -2.6)],
	"fx": ["teppodama", "gamayudan", "dosu", "sicrama"], "run": 16.07, "walk": 4.26, "hit_a": 20, "hit_b": 26, "land": 13.0,
	"arts": ["teppo", "yag", "dosu", "sicra"]},
	"toad_small": {"path": DIR + "gamakichi/gamakichi.glb", "h": 0.55, "stand": ["head_top", Vector3.INF], "fx": ["mizuame", "yag", "dil", "gozcu"],
	"run": 1.58, "walk": 0.24, "hit_a": 14, "hit_b": 18, "land": 12.0, "rate": 3.4, "reach": 0.9, "za": [1.3, 45.0, 1.0, 1.0], "zb": [1.3, 60.0, 1.2, 3.0],
	"arts": ["kichi_agda", "kichi_dil", "kichi_yag", "kichi_goz"]},
	"toad_mid": {"path": DIR + "gamaken/gamaken.glb", "h": 3.6, "shadow": Color(0.36, 0.24, 0.3), "stand": ["head_top", Vector3.INF], "fx": ["patlama", "kalkan", "kistir", "savur"],
	"run": 9.41, "walk": 1.54, "hit_a": 16, "hit_b": 18, "land": 12.0, "reach": 3.2, "za": [5.4, 14.0, 1.1, 7.0], "zb": [4.6, 80.0, 1.0, 12.0], "segs": KEN_SEGS,
	"arts": ["ken_patla", "ken_kistir", "ken_savur", "ken_kalkan"]},
	"dog_small": {"path": DIR + "pakkun/pakkun.glb", "h": 0.5, "stand": ["head_top", Vector3.INF], "fx": ["koku", "isir", "toprak", "toprak_dalis", "kopya"],
	"run": 1.96, "walk": 0.21, "hit_a": 11, "hit_b": 17, "land": 7.0, "rate": 4.0, "reach": 0.7, "za": [1.2, 50.0, 1.0, 1.0], "zb": [1.2, 60.0, 1.1, 2.0],
	"arts": ["pak_toprak", "pak_kopya", "pak_isir", "pak_koku"]},
	"dog_pack": {"path": DIR + "ninken_shiba/ninken_shiba.glb", "paths": ["shiba", "bisuke", "akino", "urushi", "uhei", "guruko"], "fxd": "ninken_shiba", "h": 0.9,
	"stand": ["head_top", Vector3.INF], "fx": ["isir", "tsuiga", "tsuiga_dalis"],
	"run": 3.8, "walk": 0.36, "hit_a": 11, "hit_b": 17, "land": 7.0, "rate": 3.4, "reach": 1.0, "za": [1.7, 50.0, 1.0, 1.0], "zb": [1.6, 60.0, 1.1, 3.0],
	"arts": ["nin_tsuiga", "nin_isir", "nin_uluma"]},
	"dog_giant": {"path": DIR + "bull/bull.glb", "h": 7.5, "shadow": Color(0.26, 0.22, 0.28), "stand": ["head_top", Vector3.INF], "fx": ["isir", "tsuiga", "tsuiga_dalis", "kukreme", "ezme"],
	"run": 9.91, "walk": 1.59, "hit_a": 11, "hit_b": 17, "land": 7.0, "rate": 1.9, "reach": 6.5, "za": [10.0, 40.0, 1.1, 9.0], "zb": [9.0, 65.0, 1.0, 14.0], "segs": BULL_SEGS,
	"arts": ["bull_tsuiga", "bull_isir", "bull_kukre", "bull_ezme"]},
	"weasel_trio": {"path": DIR + "kamatari/kamatari.glb", "h": 0.8, "stand": ["head_top", Vector3.INF], "fx": ["kesik", "kamaitachi", "kirikiri"],
	"run": 2.73, "walk": 0.27, "hit_a": 11, "hit_b": 17, "land": 7.0, "rate": 4.0, "reach": 1.2, "za": [2.0, 45.0, 1.0, 1.0], "zb": [1.9, 60.0, 1.1, 3.0],
	"arts": ["kama_kiri", "kama_itachi", "kama_kesik"]},
	"cat_small": {"path": DIR + "denka/denka.glb", "h": 0.6, "stand": ["head_top", Vector3.INF], "fx": ["pati", "hikkaki", "tobi"],
	"run": 1.85, "walk": 0.18, "hit_a": 11, "hit_b": 17, "land": 7.0, "rate": 4.2, "reach": 0.7, "za": [1.3, 50.0, 1.0, 1.0], "zb": [1.3, 60.0, 1.1, 2.0],
	"arts": ["neko_tobi", "neko_hikkaki", "neko_pati"]},
	"cat_giant": {"path": DIR + "nekomata/nekomata.glb", "h": 9.0, "shadow": Color(0.2, 0.24, 0.34), "stand": ["head_top", Vector3.INF], "fx": ["pence", "alev", "kuyruk", "goz", "atil"],
	"run": 29.87, "walk": 2.88, "hit_a": 11, "hit_b": 17, "land": 7.0, "rate": 1.6, "reach": 8.0, "za": [12.5, 40.0, 1.1, 9.0], "zb": [11.5, 60.0, 1.0, 14.0], "segs": NEKO_SEGS,
	"arts": ["neko_alev", "neko_atil", "neko_goz", "neko_pence"]},
	"snake_boss": {"path": DIR + "manda/manda.glb", "h": 11.0, "shadow": Color(0.3, 0.22, 0.36), "stand": ["saddle", Vector3.INF],
	"fx": ["sarma", "yeralti_dalis", "yeralti_cikis", "kuyruk", "dappi"], "run": 20.25, "walk": 9.23, "hit_a": 22, "hit_b": 25, "land": 8.0,
	"reach": 19.0, "bite": [13.0, 26.0], "tail_r": 15.0, "segs": MANDA_SEGS, "arts": ["sarma", "kuyruk", "yeralti"]},
	"snake_aoda": {"path": DIR + "aoda/aoda.glb", "h": 11.0, "stand": ["saddle", Vector3.INF], "fx": ["sarma", "hucum", "sicrama_kalkis", "sicrama_inis", "koruma"],
	"run": 20.25, "walk": 9.23, "hit_a": 22, "hit_b": 25, "land": 8.0, "reach": 19.0, "bite": [13.0, 26.0], "tail_r": 14.0, "segs": AODA_SEGS,
	"arts": ["aoda_sarma", "aoda_hucum", "aoda_sicra"], "care": ["aoda_koru"]},
	# u: tekniklerin ölçü birimi (aynı tekniğin küçük boylusu); fxd: ortak efekt klasörü (u ile küçülür); za / zb: [uzaklık, yarım açı, hasar, savurma]
	"slug_queen": {"path": DIR + "katsuyu/katsuyu.glb", "h": 14.0, "stand": ["head_top", Vector3.INF], "fx": ["zesshi", "bolunme", "sifa", "koruma"],
	"run": 8.0, "walk": 3.4, "hit_a": 28, "hit_b": 25, "land": 18.0, "reach": 12.0, "za": [15.0, 24.0, 1.2, 14.0], "zb": [14.0, 85.0, 0.9, 18.0], "segs": KATSU_SEGS,
	"arts": ["zesshi"], "care": ["koruma", "bolunme", "sifa"]},
	"slug_acid": {"path": DIR + "katsuyu_bolunmus/katsuyu_bolunmus.glb", "h": 3.5, "stand": ["head_top", Vector3.INF], "u": 0.25, "fxd": "katsuyu",
	"fx": ["zesshi", "sifa", "koruma"], "run": 4.0, "walk": 1.7, "hit_a": 28, "hit_b": 25, "land": 18.0, "reach": 3.4, "za": [4.4, 26.0, 1.2, 8.0], "zb": [4.0, 85.0, 0.9, 10.0],
	"segs": KATSU2_SEGS, "arts": ["zesshi"], "care": ["koruma", "sifa"]},
	"slug_frag": {"path": DIR + "katsuyu_parca/katsuyu_parca.glb", "h": 0.35, "stand": ["head_top", Vector3.INF], "u": 0.025, "fx": ["yapisma"],
	"run": 1.26, "walk": 0.54, "hit_a": 28, "hit_b": 25, "land": 18.0, "arts": ["yapisma"]},
	"snake_giant": {"path": DIR + "devyilan/devyilan.glb", "h": 3.0, "stand": ["saddle", Vector3.INF], "u": 0.2,
	"fx": ["sarma", "yeralti_dalis", "yeralti_cikis", "kuyruk", "yutma"], "run": 4.05, "walk": 1.85, "hit_a": 22, "hit_b": 25, "land": 8.0,
	"reach": 3.8, "bite": [2.6, 5.2], "tail_r": 3.2, "segs": YILAN_SEGS, "arts": ["yut", "sarma", "kuyruk", "yeralti"]},
	"snake_swarm": {"path": DIR + "suru/suru.glb", "h": 0.6, "stand": ["saddle", Vector3.INF], "fx": ["baglama", "zehir", "manda_ra", "yeralti"],
	"run": 3.75, "walk": 1.71, "hit_a": 16, "hit_b": 18, "land": 8.0, "reach": 1.7, "za": [2.2, 35.0, 1.0, 2.0], "zb": [2.2, 70.0, 1.0, 3.0],
	"arts": ["suru_bag", "zehir", "manda_ra", "suru_yer"]},
	"monkey_small": {"path": DIR + "kibi/kibi.glb", "h": 1.3, "stand": ["head_top", Vector3.INF], "fx": ["atlayis", "pence", "firlat", "kuyruk"],
	"run": 3.61, "walk": 0.72, "hit_a": 14, "hit_b": 17, "land": 8.0, "reach": 1.35, "za": [1.5, 50.0, 1.0, 3.0], "zb": [1.7, 60.0, 1.2, 9.0],
	"arts": ["kibi_atla", "kibi_pence", "kibi_tas", "kibi_kuyruk"]},
	"monkey_king": {"path": DIR + "enma/enma.glb", "h": 2.4, "stand": ["head_top", Vector3.INF], "fx": ["donusum", "uzama", "kafes", "yakala"], "solid": false,
	"run": 6.06, "walk": 1.21, "hit_a": 14, "hit_b": 17, "land": 8.0, "reach": 1.9, "za": [2.1, 50.0, 1.0, 5.0], "zb": [2.4, 60.0, 1.2, 12.0],
	"arts": ["enma_uza", "enma_kafes", "enma_yakala"]},
	"salamander": {"path": DIR + "ibuse/ibuse.glb", "h": 6.0, "stand": ["head_top", Vector3.INF], "fx": ["dokugiri", "yutma", "yutma_dalis", "pusu", "kuyruk"],
	"run": 9.51, "walk": 2.53, "hit_a": 20, "hit_b": 26, "land": 8.0, "reach": 12.5, "za": [16.0, 24.0, 1.2, 8.0], "zb": [11.0, 60.0, 1.1, 12.0], "segs": IBUSE_SEGS,
	"arts": ["dokugiri", "ibu_yut", "pusu", "ibu_kuyruk"]},
	"hawk_giant": {"path": DIR + "garuda/garuda.glb", "h": 9.0, "stand": ["saddle", Vector3.INF], "fx": ["kanat", "pence", "pike", "kurtar"],
	"run": 28.0, "walk": 7.0, "hit_a": 15, "hit_b": 17, "land": 8.0, "reach": 7.0, "za": [8.5, 35.0, 1.0, 6.0], "zb": [8.0, 45.0, 1.2, 12.0], "segs": GARUDA_SEGS,
	"arts": ["kanat", "tsume", "pike"]},
	"hawk_small": {"path": DIR + "haberci/haberci.glb", "h": 0.7, "stand": ["head_top", Vector3.INF], "fx": ["goz", "isaret", "tirmik", "pike"],
	"run": 14.0, "walk": 4.0, "hit_a": 15, "hit_b": 17, "land": 8.0, "reach": 0.9, "za": [1.4, 45.0, 1.0, 1.0], "zb": [1.4, 50.0, 1.2, 2.0],
	"arts": ["taka_goz", "taka_tirmik", "taka_pike"]},
	"hawk_mount": {"path": DIR + "kazamaru/kazamaru.glb", "h": 4.0, "stand": ["saddle", Vector3.INF], "fx": ["firtina", "bicak", "pence", "kurtar"],
	"run": 22.0, "walk": 5.0, "hit_a": 15, "hit_b": 17, "land": 8.0, "reach": 3.2, "za": [4.2, 35.0, 1.0, 4.0], "zb": [4.0, 45.0, 1.2, 8.0], "segs": KAZA_SEGS, "back": 2.9,
	"arts": ["kaza_firtina", "kaza_bicak", "kaza_pence"]},
	"spider": {"path": DIR + "kumo/kumo.glb", "h": 4.0, "stand": ["saddle", Vector3.INF], "fx": ["ag", "yagmur", "dusus", "koza", "olum_ag"],
	"run": 11.0, "walk": 3.0, "hit_a": 14, "hit_b": 15, "land": 8.0, "reach": 4.6, "za": [5.8, 35.0, 1.1, 5.0], "zb": [6.0, 50.0, 1.0, 7.0], "segs": KUMO_SEGS,
	"arts": ["kumo_ag", "kumo_yagmur", "kumo_koza", "kumo_dusus"]},
	# rate: küçük adımlı hayvanda hareketin en çok hızlanması
	"turtle_small": {"path": DIR + "ningame/ningame.glb", "h": 0.9, "stand": ["head_top", Vector3.INF], "fx": ["siper", "donus", "kalkan", "sarsinti"],
	"run": 0.66, "walk": 0.18, "hit_a": 14, "hit_b": 24, "land": 9.0, "rate": 3.6, "reach": 1.2, "za": [1.6, 45.0, 1.0, 3.0], "zb": [1.5, 60.0, 1.2, 4.0],
	"arts": ["ning_don", "ning_sars"], "care": ["ning_kalkan", "ning_siper"]},
	"turtle_giant": {"path": DIR + "genbu/genbu.glb", "h": 12.0, "stand": ["saddle", Vector3.INF], "fx": ["deprem", "siper", "yilan", "toprak"],
	"run": 4.46, "walk": 1.21, "hit_a": 22, "hit_b": 37, "land": 14.0, "reach": 13.5, "za": [17.5, 24.0, 1.2, 12.0], "zb": [15.0, 60.0, 1.1, 14.0], "segs": GENBU_SEGS,
	"arts": ["gen_deprem", "gen_toprak", "gen_kuyruk"], "care": ["gen_siper"]},
	"baku": {"path": DIR + "baku/baku.glb", "h": 9.0, "stand": ["saddle", Vector3.INF], "fx": ["yutus", "ruzgar", "ruya", "hucum"],
	"run": 7.74, "walk": 1.95, "hit_a": 18, "hit_b": 17, "land": 10.0, "reach": 9.5, "za": [12.5, 26.0, 1.2, 8.0], "zb": [11.0, 40.0, 1.1, 14.0], "segs": BAKU_SEGS,
	"arts": ["baku_yut", "baku_ruzgar", "baku_ruya", "baku_hucum"]},
	"crow_flock": {"path": DIR + "karga/karga.glb", "h": 0.35, "stand": ["head_top", Vector3.INF], "fx": ["suru", "dagil", "dalis"], "solid": false,
	"run": 13.0, "walk": 9.0, "hit_a": 9, "hit_b": 9, "land": 8.0, "reach": 0.8, "za": [1.3, 45.0, 1.0, 0.0], "zb": [1.3, 45.0, 1.0, 1.0],
	"clips": {"summon": "takeoff", "idle": "fly", "idle_aggro": "fly", "walk": "fly"}, "arts": ["karga_suru", "karga_dalis"], "care": ["karga_dagil"]}}
## Gövde parçaları [kemik, yarıçap, boy] (modellerden ölçüldü): katı gövde ve isabet bunlardan, kemikle birlikte kıvrılır
const KATSU_SEGS := [["hips", 4.61, 2.21], ["tail_01", 4.72, 2.24], ["tail_02", 4.61, 2.18], ["tail_03", 4.45, 2.32], ["tail_04", 4.16, 2.27], ["tail_05", 3.83, 2.28], ["tail_06", 3.35, 2.29], ["tail_07", 2.80, 2.22],
	["tail_08", 2.07, 2.23], ["tail_09", 1.26, 2.61], ["spine_01", 4.51, 2.22], ["spine_02", 4.31, 2.16], ["chest", 4.13, 2.19], ["neck_01", 4.12, 2.14], ["neck_02", 4.11, 2.36], ["head", 3.76, 3.89]]
const KATSU2_SEGS := [["hips", 1.16, 0.53], ["tail_01", 1.21, 0.56], ["tail_02", 1.18, 0.54], ["tail_03", 1.15, 0.58], ["tail_04", 1.10, 0.58], ["tail_05", 0.98, 0.54], ["tail_06", 0.89, 0.54], ["tail_07", 0.73, 0.54],
	["tail_08", 0.52, 0.59], ["tail_09", 0.32, 0.62], ["spine_01", 1.15, 0.56], ["spine_02", 1.09, 0.54], ["chest", 1.03, 0.51], ["neck_01", 1.03, 0.54], ["neck_02", 1.02, 0.59], ["head", 0.94, 0.97]]
const YILAN_SEGS := [["hips", 0.52, 0.39], ["tail_01", 0.53, 0.41], ["tail_02", 0.54, 0.42], ["tail_03", 0.55, 0.41], ["tail_04", 0.56, 0.42], ["tail_05", 0.56, 0.44], ["tail_06", 0.56, 0.44], ["tail_07", 0.55, 0.46],
	["tail_08", 0.55, 0.40], ["tail_09", 0.53, 0.42], ["tail_10", 0.52, 0.43], ["tail_11", 0.50, 0.46], ["tail_12", 0.48, 0.34], ["tail_13", 0.45, 0.38], ["tail_14", 0.42, 0.38], ["tail_15", 0.37, 0.43],
	["tail_16", 0.34, 0.42], ["tail_17", 0.29, 0.43], ["tail_18", 0.24, 0.44], ["tail_19", 0.19, 0.44], ["tail_20", 0.14, 0.43], ["tail_21", 0.07, 0.61], ["spine_01", 0.50, 0.37], ["spine_02", 0.48, 0.36],
	["chest", 0.45, 0.45], ["neck_01", 0.42, 0.43], ["neck_02", 0.50, 0.55], ["head", 0.56, 1.18]]
const IBUSE_SEGS := [["hips", 1.90, 1.46], ["spine_01", 2.41, 1.71], ["spine_02", 2.44, 1.49], ["chest", 2.30, 2.07], ["neck_01", 2.51, 1.70], ["head", 2.67, 6.13], ["upper_arm.R", 1.16, 2.57], ["forearm.R", 0.84, 1.77],
	["upper_arm.L", 1.16, 2.62], ["forearm.L", 0.87, 1.75], ["tail_2", 1.24, 1.10], ["tail_3", 1.14, 1.05], ["tail_4", 1.02, 1.01], ["tail_5", 0.90, 0.99], ["tail_6", 0.75, 1.00], ["tail_7", 0.58, 1.03],
	["tail_8", 0.45, 1.03], ["tail_9", 0.28, 1.19], ["thigh.R", 1.27, 2.68], ["shin.R", 0.93, 2.63], ["thigh.L", 1.29, 2.60], ["shin.L", 0.93, 2.55]]
const GARUDA_SEGS := [["hips", 2.07, 0.85], ["chest", 2.36, 2.04], ["neck_01", 1.92, 1.03], ["neck_02", 1.49, 0.87], ["head", 0.55, 1.30], ["upper_arm.R", 1.25, 2.48], ["upper_arm.L", 1.25, 2.43], ["tail_1", 0.63, 1.75],
	["tail_2", 1.10, 2.41], ["thigh.R", 1.23, 2.37], ["thigh.L", 1.25, 2.37]]
const KAZA_SEGS := [["hips", 0.76, 0.53], ["chest", 0.84, 1.15], ["neck_01", 0.68, 0.50], ["head", 0.36, 0.99], ["upper_arm.R", 0.50, 1.30], ["upper_arm.L", 0.50, 1.29], ["tail_1", 0.40, 0.86],
	["tail_2", 0.60, 1.22], ["thigh.R", 0.50, 0.89], ["thigh.L", 0.50, 0.91]]
const KUMO_SEGS := [["karin_1", 1.56, 1.90], ["karin_2", 1.61, 1.60], ["hips", 0.85, 0.90], ["head", 0.70, 1.00],
	["femur1.R", 0.30, 2.40], ["tibia1.R", 0.28, 1.68], ["meta1.R", 0.25, 1.60], ["femur1.L", 0.30, 2.40], ["tibia1.L", 0.28, 1.68], ["meta1.L", 0.25, 1.60], ["femur2.R", 0.30, 2.40], ["tibia2.R", 0.28, 1.68], ["meta2.R", 0.25, 1.60], ["femur2.L", 0.30, 2.40], ["tibia2.L", 0.28, 1.68], ["meta2.L", 0.25, 1.60], ["femur3.R", 0.30, 2.40], ["tibia3.R", 0.28, 1.68], ["meta3.R", 0.25, 1.60], ["femur3.L", 0.30, 2.40], ["tibia3.L", 0.28, 1.68], ["meta3.L", 0.25, 1.60], ["femur4.R", 0.30, 2.40], ["tibia4.R", 0.28, 1.68], ["meta4.R", 0.25, 1.60], ["femur4.L", 0.30, 2.40], ["tibia4.L", 0.28, 1.68], ["meta4.L", 0.25, 1.60]]
## Manda'nın gövde parçaları [kemik, yarıçap, boy] (modelden ölçüldü): katı gövde ve isabet bu parçalardan, kemikle birlikte kıvrılır.
## (Ağ dinlenirken dümdüz 72 m: çöreklenmiş yılanın katı şekli ondan alınamaz.)
const MANDA_SEGS := [["hips", 2.6, 2.2], ["tail_01", 2.7, 2.3], ["tail_02", 2.74, 2.3], ["tail_03", 2.78, 2.3], ["tail_04", 2.82, 2.3], ["tail_05", 2.83, 2.3],
	["tail_06", 2.8, 2.3], ["tail_07", 2.8, 2.3], ["tail_08", 2.75, 2.3], ["tail_09", 2.68, 2.3], ["tail_10", 2.61, 2.3], ["tail_11", 2.49, 2.3],
	["tail_12", 2.4, 2.3], ["tail_13", 2.24, 2.3], ["tail_14", 2.08, 2.3], ["tail_15", 1.87, 2.3], ["tail_16", 1.69, 2.3], ["tail_17", 1.44, 2.3],
	["tail_18", 1.22, 2.3], ["tail_19", 0.97, 2.3], ["tail_20", 0.72, 2.3], ["tail_21", 0.43, 3.0], ["spine_01", 2.53, 2.3], ["spine_02", 2.41, 2.3],
	["chest", 2.29, 2.3], ["neck_01", 2.11, 2.3], ["head", 2.2, 5.5]]
## Aoda
const AODA_SEGS := [["hips", 2.60, 1.97], ["tail_01", 2.68, 2.20], ["tail_02", 2.73, 2.09], ["tail_03", 2.76, 2.15], ["tail_04", 2.80, 2.13], ["tail_05", 2.81, 2.15], ["tail_06", 2.80, 2.09], ["tail_07", 2.78, 1.99],
	["tail_08", 2.74, 2.22], ["tail_09", 2.66, 2.09], ["tail_10", 2.59, 2.16], ["tail_11", 2.50, 2.29], ["tail_12", 2.38, 2.03], ["tail_13", 2.24, 2.15], ["tail_14", 2.07, 1.92], ["tail_15", 1.88, 2.03],
	["tail_16", 1.70, 2.05], ["tail_17", 1.45, 2.18], ["tail_18", 1.21, 2.20], ["tail_19", 0.96, 2.13], ["tail_20", 0.70, 2.11], ["tail_21", 0.39, 2.94], ["spine_01", 2.52, 2.14], ["spine_02", 2.41, 2.17],
	["chest", 2.27, 2.19], ["neck_01", 2.07, 2.01], ["neck_02", 3.06, 2.03], ["head", 3.02, 6.07]]
const GENBU_SEGS := [["hips", 3.66, 2.35], ["spine_01", 5.33, 2.30], ["chest", 3.55, 5.61], ["neck_01", 2.12, 1.73], ["neck_02", 2.01, 2.06], ["head", 1.94, 3.18], ["upper_arm.R", 1.85, 3.03], ["forearm.R", 1.78, 0.44],
	["upper_arm.L", 1.83, 2.98], ["forearm.L", 1.78, 0.45], ["shell", 6.00, 3.82], ["tail_1", 2.00, 2.28], ["tail_2", 1.65, 2.18], ["tail_3", 1.32, 1.85], ["tail_4", 1.00, 1.62], ["tail_5", 0.74, 1.32],
	["tail_6", 0.47, 1.43], ["thigh.R", 1.86, 2.87], ["shin.R", 1.72, 0.92], ["thigh.L", 1.88, 2.94]]
const BAKU_SEGS := [["hips", 2.89, 1.84], ["spine_01", 2.89, 1.75], ["spine_02", 2.89, 1.24], ["chest", 2.53, 3.03], ["head", 1.48, 2.81], ["trunk_1", 0.82, 1.20], ["trunk_2", 0.68, 1.12], ["trunk_3", 0.67, 1.08],
	["trunk_4", 0.63, 0.99], ["trunk_5", 0.55, 0.73], ["trunk_6", 0.49, 0.97], ["ear_1.R", 0.62, 0.54], ["ear_2.R", 0.48, 0.77], ["ear_1.L", 0.66, 0.54], ["ear_2.L", 0.54, 0.77], ["upper_arm.R", 1.18, 2.00],
	["forearm.R", 0.75, 1.73], ["upper_arm.L", 1.17, 2.02], ["forearm.L", 0.76, 1.75], ["tail_1", 0.28, 1.31], ["tail_2", 0.28, 1.25], ["tail_3", 0.19, 1.45], ["tail_4", 0.22, 2.75], ["thigh.R", 1.48, 2.35],
	["shin.R", 0.76, 1.78], ["thigh.L", 1.46, 2.35], ["shin.L", 0.75, 1.78]]
const KEN_SEGS := [["hips", 0.93, 0.46], ["spine_01", 0.73, 0.40], ["spine_02", 0.72, 0.41], ["chest", 0.72, 0.53], ["head", 0.98, 1.15], ["sakazuki", 0.94, 0.53], ["kapuson", 0.49, 1.50], ["upper_arm.R", 0.40, 0.78],
	["forearm.R", 0.23, 0.80], ["thumb.R", 0.08, 0.44], ["upper_arm.L", 0.40, 0.80], ["forearm.L", 0.24, 0.80], ["thumb.L", 0.08, 0.45], ["belly", 0.51, 0.68], ["etek_B2", 0.55, 0.44], ["etek_F2", 0.58, 0.33],
	["thigh.R", 0.44, 1.34], ["shin.R", 0.27, 0.84], ["thigh.L", 0.43, 1.35], ["shin.L", 0.27, 0.86], ["sasumata", 0.54, 3.33]]
const BULL_SEGS := [["hips", 0.88, 0.67], ["spine_01", 1.51, 1.05], ["spine_02", 1.78, 0.77], ["chest", 1.54, 2.43], ["neck_01", 2.21, 0.81], ["neck_02", 1.52, 0.25], ["head", 1.79, 2.38], ["ear_1.R", 0.63, 0.64],
	["ear_2.R", 0.47, 1.02], ["ear_1.L", 0.65, 0.70], ["ear_2.L", 0.45, 1.02], ["upper_arm.R", 0.94, 1.21], ["forearm.R", 0.57, 1.20], ["upper_arm.L", 0.97, 1.25], ["forearm.L", 0.64, 0.86], ["tail_2", 0.26, 0.39],
	["tail_3", 0.22, 0.34], ["tail_4", 0.17, 0.48], ["thigh.R", 1.02, 1.53], ["shin.R", 0.59, 1.62], ["thigh.L", 0.97, 1.53], ["shin.L", 0.59, 1.64]]
const NEKO_SEGS := [["hips", 0.78, 0.77], ["spine_01", 1.18, 1.24], ["spine_02", 1.42, 0.99], ["chest", 1.70, 1.90], ["neck_01", 1.34, 2.37], ["neck_02", 1.11, 1.00], ["head", 1.48, 1.97], ["ear_1.R", 0.46, 0.71],
	["ear_2.R", 0.27, 0.82], ["ear_1.L", 0.46, 0.71], ["ear_2.L", 0.28, 0.82], ["upper_arm.R", 0.80, 1.29], ["forearm.R", 0.45, 1.50], ["upper_arm.L", 0.82, 1.39], ["forearm.L", 0.46, 1.50], ["tail_1", 0.39, 1.52],
	["tail_2", 0.40, 1.52], ["tail_3", 0.42, 1.53], ["tail_4", 0.32, 1.40], ["thigh.R", 0.90, 1.52], ["shin.R", 0.49, 1.92], ["thigh.L", 0.91, 1.53], ["shin.L", 0.49, 1.91], ["tail2_1", 0.38, 1.38],
	["tail2_2", 0.40, 1.68], ["tail2_3", 0.43, 1.56], ["tail2_4", 0.25, 1.56]]
const LOOPS := ["idle", "idle_aggro", "walk", "run", "fly"]
const FPS := 30.0
const ARTS := {"davul": "Ninpō: Iwadaiko", "tas": "Doton: Iwa Shigure", "gomul": "Doton: Chichū Gama",
	"teppo": "Suiton: Teppōdama", "yag": "Gamayudan", "dosu": "Gama Dosuzan", "sicra": "Gama Ōtobi",
	"sarma": "Makitsuki", "yeralti": "Chichū Senkō", "dappi": "Dappi", "kuyruk": "Shippo Yari",
	"zesshi": "Zesshi Nensan", "bolunme": "Katsuyu Daibunretsu", "sifa": "Katsuyu Chiyu Ami", "koruma": "Katsuyu Kabai", "yapisma": "Chiyu Kyūchaku", "yut": "Marunomi",
	"aoda_sarma": "Makitsuki Nage", "aoda_hucum": "Totsushin", "aoda_sicra": "Hebi Ōtobi", "aoda_koru": "Toguro Mamori",
	"suru_bag": "Hebi Shibari", "zehir": "Dokuga", "manda_ra": "Mandara no Jin", "suru_yer": "Chichū Senkō",
	"kibi_atla": "Saru Tobi", "kibi_pence": "Hikkaki", "kibi_tas": "Ishi Nage", "kibi_kuyruk": "Shippo Harai",
	"enma_uza": "Kongōnyoi: Nobi", "enma_kafes": "Kongō Rōheki", "enma_yakala": "Enma Nage",
	"dokugiri": "Dokugiri", "ibu_yut": "Marunomi", "pusu": "Chichū Dokugiri", "ibu_kuyruk": "Shippo Harai",
	"kanat": "Tsubasa Kaze", "tsume": "Tsume Nage", "pike": "Kyūkōka",
	"kumo_ag": "Kumo Sōkai", "kumo_yagmur": "Amagumo", "kumo_koza": "Kumo Shibari", "kumo_dusus": "Ōkumo Otoshi",
	"taka_goz": "Taka no Me", "taka_tirmik": "Hikkaki", "taka_pike": "Kyūkōka", "kaza_firtina": "Tsubasa Arashi", "kaza_bicak": "Hane Yaiba", "kaza_pence": "Tsume Nage",
	"kichi_agda": "Mizuame Teppō", "kichi_dil": "Shita Nobashi", "kichi_yag": "Gamayu", "kichi_goz": "Mihari",
	"ning_don": "Kōra Senkai", "ning_sars": "Kame Otoshi", "ning_kalkan": "Kōra Tate", "ning_siper": "Kōra Gomori",
	"gen_deprem": "Doton: Jiware", "gen_toprak": "Doton: Doryūsō", "gen_kuyruk": "Shippo Uchi", "gen_siper": "Kōra Yōsai",
	"baku_yut": "Akumu Gui", "baku_ruzgar": "Baku no Ibuki", "baku_ruya": "Yume Kui", "baku_hucum": "Kiba Totsushin",
	"karga_suru": "Magen: Karasu", "karga_dalis": "Karasu Kyūkōka", "karga_dagil": "Karasu Bunshin",
	"ken_patla": "Sasumata Bakuha", "ken_kistir": "Sasumata Osae", "ken_savur": "Sasumata Nage", "ken_kalkan": "Sakazuki Tate",
	"pak_toprak": "Doton: Tsuiga no Jutsu", "pak_kopya": "Kedama Bunshin", "pak_isir": "Kamitsuki", "pak_koku": "Nioi Tsuiseki",
	"nin_tsuiga": "Doton: Tsuiga no Jutsu", "nin_isir": "Kamitsuki", "nin_uluma": "Tōboe",
	"bull_tsuiga": "Doton: Tsuiga no Jutsu", "bull_isir": "Kamitsuki", "bull_kukre": "Hōkō", "bull_ezme": "Ōkami Tsubushi",
	"kama_kesik": "Kama Giri", "kama_itachi": "Kamaitachi no Jutsu", "kama_kiri": "Kirikiri Mai",
	"neko_pati": "Nikukyū Shō", "neko_hikkaki": "Hikkaki", "neko_tobi": "Neko Tobi",
	"neko_pence": "Nekomata Tsume", "neko_alev": "Nekobi: Aobashira", "neko_goz": "Magen: Neko no Me", "neko_atil": "Neko Ōtobi"}
## Teknik menzili [en az, en çok] (modelin kendi boyunda, hedefe yatay uzaklık)
const RANGE := {"davul": [0.0, 40.0], "tas": [16.0, 48.0], "gomul": [0.0, 1e6], "teppo": [20.0, 62.0], "yag": [14.0, 40.0], "dosu": [0.0, 32.0], "sicra": [18.0, 70.0],
	"sarma": [8.0, 24.0], "kuyruk": [10.0, 26.0], "yeralti": [0.0, 1e6], "dappi": [0.0, 1e6],
	"zesshi": [7.0, 34.0], "bolunme": [0.0, 1e6], "sifa": [0.0, 1e6], "koruma": [0.0, 1e6], "yapisma": [0.0, 1e6], "yut": [8.0, 24.0],
	"aoda_sarma": [8.0, 24.0], "aoda_hucum": [14.0, 44.0], "aoda_sicra": [32.0, 58.0], "aoda_koru": [0.0, 1e6],
	"suru_bag": [0.8, 5.0], "zehir": [0.0, 4.0], "manda_ra": [2.0, 11.0], "suru_yer": [3.0, 1e6],
	"kibi_atla": [2.5, 12.0], "kibi_pence": [0.0, 2.6], "kibi_tas": [4.0, 13.0], "kibi_kuyruk": [0.0, 1.6],
	"enma_uza": [3.0, 14.0], "enma_kafes": [0.0, 14.0], "enma_yakala": [0.0, 4.5],
	"dokugiri": [5.0, 27.0], "ibu_yut": [10.0, 70.0], "pusu": [0.0, 13.0], "ibu_kuyruk": [0.0, 11.0],
	"kanat": [4.0, 34.0], "tsume": [0.0, 16.0], "pike": [8.0, 70.0],
	"kumo_ag": [8.0, 17.0], "kumo_yagmur": [5.0, 14.0], "kumo_koza": [0.0, 9.0], "kumo_dusus": [7.0, 26.0],
	"taka_goz": [0.0, 1e6], "taka_tirmik": [0.0, 14.0], "taka_pike": [4.0, 24.0], "kaza_firtina": [0.0, 20.0], "kaza_bicak": [4.0, 15.0], "kaza_pence": [0.0, 12.0],
	"kichi_agda": [0.0, 14.0], "kichi_dil": [0.0, 12.0], "kichi_yag": [0.0, 12.0], "kichi_goz": [8.0, 1e6],
	"ning_don": [1.5, 14.0], "ning_sars": [0.0, 3.0], "ning_kalkan": [0.0, 1e6], "ning_siper": [0.0, 1e6],
	"gen_deprem": [6.0, 40.0], "gen_toprak": [16.0, 38.0], "gen_kuyruk": [0.0, 20.0], "gen_siper": [0.0, 1e6],
	"baku_yut": [8.0, 36.0], "baku_ruzgar": [8.0, 32.0], "baku_ruya": [8.0, 32.0], "baku_hucum": [0.0, 22.0],
	"karga_suru": [0.0, 24.0], "karga_dalis": [0.0, 24.0], "karga_dagil": [0.0, 1e6],
	"ken_patla": [3.0, 16.0], "ken_kistir": [0.0, 10.0], "ken_savur": [0.0, 9.0], "ken_kalkan": [0.0, 4.5],
	"pak_toprak": [0.0, 1e6], "pak_kopya": [0.0, 12.0], "pak_isir": [0.0, 4.0], "pak_koku": [14.0, 1e6],
	"nin_tsuiga": [2.0, 1e6], "nin_isir": [0.0, 6.0], "nin_uluma": [5.0, 1e6],
	"bull_tsuiga": [6.0, 60.0], "bull_isir": [0.0, 18.0], "bull_kukre": [4.0, 24.0], "bull_ezme": [0.0, 14.0],
	"kama_kesik": [0.0, 5.0], "kama_itachi": [0.0, 5.0], "kama_kiri": [1.5, 13.0],
	"neko_pati": [0.0, 4.0], "neko_hikkaki": [0.0, 3.5], "neko_tobi": [2.0, 12.0],
	"neko_pence": [0.0, 17.0], "neko_alev": [9.0, 42.0], "neko_goz": [6.0, 32.0], "neko_atil": [10.0, 48.0]}
## Binici sırtındayken yapılmayanlar (hayvan toprağa girer ya da dağılır)
const NO_RIDE := ["gomul", "yeralti", "dappi", "bolunme", "koruma", "suru_yer", "ibu_yut", "pusu", "aoda_koru", "bull_tsuiga"]
## Taş yağmuru: levhaların yere saplandığı [kare, x, z] (efekt modelinden ölçüldü; hayvan -Z'ye bakar, 14 m boyda)
const STONES := [[24, -14.6, -43.2], [26, -5.6, -26.0], [26, -4.2, -44.0], [26, 8.2, -21.9], [28, -13.3, -22.6], [30, -6.9, -27.5], [30, -3.3, -21.9],
	[30, 0.7, -29.1], [30, 3.8, -40.1], [32, -10.7, -27.7], [32, -0.2, -42.4], [32, 4.2, -39.4], [32, 6.4, -31.0], [34, -9.8, -21.0], [36, -11.5, -41.1],
	[36, 11.1, -18.5], [38, 2.0, -42.6], [38, 10.5, -27.5]]

var s: Summon
var ap: AnimationPlayer
var saddle: Node3D
var busy := ""          # süren tek seferlik hareket
var under := false      # toprağın altında: vurulamaz, gövdesi katı değil
var _art := ""
var _ev: Array = []     # [kare, iş]
var _n := 0
var _d: Dictionary = {}
var _k := 1.0           # boy / modelin kendi boyu
var _u := 1.0           # tekniklerdeki uzaklıkların ölçü birimi
var _who := -1          # sürüdeki kaçıncı köpek
static var _pack_n := 0
var _host: Node3D       # Katsuyu parçası: üstüne yapıştığı yaralı


static func has(model: String) -> bool:
	return GLB.has(model)


static func build(out: Dictionary, model: String, h: float) -> void:
	var d: Dictionary = GLB[model]
	var path := String(d["path"])
	if d.has("paths"):   # sürünün her üyesi ayrı köpek
		var who := String(d["paths"][_pack_n % (d["paths"] as Array).size()])
		_pack_n += 1
		path = DIR + "ninken_%s/ninken_%s.glb" % [who, who]
	var inst: Node3D = (load(path) as PackedScene).instantiate()
	inst.scale = Vector3.ONE * (h / float(d["h"]))
	out["root"].add_child(inst)
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		mi.layers = 4   # yerdeki kan / toprak izi hayvanın üstüne yansımasın (izler katman 1-2; diz boyu hayvan boydan boya boyanıyordu)
		for si in (mi as MeshInstance3D).mesh.get_surface_count():
			var sm = mi.mesh.surface_get_material(si)
			if sm is BaseMaterial3D:
				var bm := ShaderMaterial.new()
				bm.shader = load("res://shaders/beast.gdshader")
				bm.set_shader_parameter("clean", true)   # Blender'daki hâliyle: üstüne leke / kenar çizgisi / üçüncü gölge bandı yok
				bm.set_shader_parameter("sat_fix", 0.72)
				bm.set_shader_parameter("shadow_tint", Color(0.8, 0.77, 0.85))
				bm.set_shader_parameter("use_tint", true)
				bm.set_shader_parameter("tint", sm.albedo_color)
				if sm.albedo_texture != null:
					bm.set_shader_parameter("use_tex", true)
					bm.set_shader_parameter("tex", sm.albedo_texture)
				mi.set_surface_override_material(si, bm)
	var ap0: AnimationPlayer = inst.find_children("*", "AnimationPlayer", true, false)[0]
	var sk: Skeleton3D = inst.find_children("*", "Skeleton3D", true, false)[0]
	for a in LOOPS:
		if ap0.has_animation(a):
			ap0.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	var att := BoneAttachment3D.new()
	att.bone_name = d["stand"][0]
	sk.add_child(att)
	var stand := Node3D.new()
	att.add_child(stand)
	stand.transform = Transform3D(Basis(), sk.get_bone_global_rest(sk.find_bone(d["stand"][0])).affine_inverse() * (d["stand"][1] as Vector3)) \
		if d["stand"][1] != Vector3.INF else Transform3D.IDENTITY   # INF: kemiğin kendisi binme noktasıdır
	if d.has("segs"):
		var seg := []
		for e in d["segs"]:
			var ba := BoneAttachment3D.new()
			ba.bone_name = e[0]
			sk.add_child(ba)
			seg.append([ba, float(e[1]) * h / float(d["h"]), float(e[2]) * h / float(d["h"])])
		out["segs"] = seg
	ap0.play("idle")   # sürücüsüz kullanılan kopya (Yatai Kuzushi, menü) dondurulmuş durmasın
	out["anim"] = "bl"
	out["bl_ap"] = ap0
	out["saddle"] = stand
	out["mouth"] = Vector3(0, h * 0.45, -h * 0.8)


func setup(summon: Summon) -> void:
	s = summon
	ap = s.parts["bl_ap"]
	saddle = s.parts["saddle"]
	_d = GLB[String(s.def["model"])]
	_k = s.height / float(_d["h"])
	_u = _k * float(_d.get("u", 1.0))
	if _d.has("paths"):
		_who = _pack_n % 6
	for f in _d["fx"]:   # efektler çağrı gelirken yüklenir (ilk teknikte donma olmasın)
		ResourceLoader.load_threaded_request(_fx_path(f))
	_play("summon", [])
	ap.seek(float(_d["land"]) / FPS, true)   # duman açılırken yere iner


func _fx_path(f: String) -> String:
	return (DIR + String(_d["fxd"]) if _d.has("fxd") else String(_d["path"]).get_base_dir()) + "/fx_" + f + ".glb"


func _play(clip: String, ev: Array) -> void:
	clip = String((_d.get("clips", {}) as Dictionary).get(clip, clip))
	busy = clip
	_ev = ev
	ap.play(clip, 0.12)
	ap.seek(0.0, true)


func tick(_dt: float, moving: bool) -> void:
	if busy != "":
		var fr: float = ap.current_animation_position * FPS if ap.current_animation == busy else 1e6
		while not _ev.is_empty() and fr >= float(_ev[0][0]):
			var e: Array = _ev.pop_front()
			(e[1] as Callable).call()
		if fr >= 1e6 or not ap.is_playing():
			busy = ""
			_set_under(false)
			guard = 1.0
		else:
			return
	if catch_owner():
		return
	var want := "idle"
	if moving:
		want = "run" if Vector2(s.velocity.x, s.velocity.z).length() > 7.0 * _k else "walk"
	elif s.tgt != null and is_instance_valid(s.tgt):
		want = "idle_aggro"
	var gait := want
	want = String((_d.get("clips", {}) as Dictionary).get(want, want))
	if ap.current_animation != want:
		ap.play(want, 0.25)
	var sp := Vector2(s.velocity.x, s.velocity.z).length()
	ap.speed_scale = 1.0 if not moving else clampf(sp / (float(_d["run" if gait == "run" else "walk"]) * _k), 0.6, float(_d.get("rate", 1.4 if s.height > 4.0 else 2.6)))


## Yapay zekânın durduğu uzaklık (0: genel kural); ısırığı uzağa atılan hayvan hedefin dibine girmez
func reach() -> float:
	return float(_d.get("reach", 0.0)) * _k


## Nokta gövdenin bir parçasında mı (kıvrık gövdenin kendisi; boş halka içi sayılmaz)
func seg_hit(point: Vector3, extra: float) -> bool:
	for e in s.parts["segs"]:
		var x: Transform3D = (e[0] as Node3D).global_transform
		var a := x.origin
		var q := Geometry3D.get_closest_point_to_segment(point, a, a + x.basis.y.normalized() * float(e[2]))
		if q.distance_to(point) <= float(e[1]) + extra:
			return true
	return false


## Katı gövde: her parça kendi kalınlığında, kemiğiyle birlikte döner
func solids() -> Array:
	var r := []
	for e in s.parts["segs"]:
		if float(e[1]) < 0.9 * _k:
			continue   # kuyruk ucu
		var cs := CollisionShape3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = float(e[1])
		cap.height = float(e[2]) + float(e[1]) * 2.0
		cs.shape = cap
		cs.position.y = float(e[2]) * 0.5
		r.append([e[0], cs])
	return r


## Hareket sürerken yürümez (kayma olmasın); tokat ve tekniklerde yerinde basar
func locked() -> bool:
	return busy != "" and busy != "hit"


func hurt() -> void:
	if busy == "" and s.velocity.length() < 2.0 and not _d.has("clips"):
		_play("hit", [])


func _info(dmg: float, more: Dictionary) -> Dictionary:
	var i := {"dmg": dmg, "kind": "heavy", "dir": s.face_dir()}
	i.merge(more, true)
	return i


func attack(dmg: float) -> void:
	if busy != "" and busy != "hit":
		return
	ap.speed_scale = 1.0
	_n += 1
	if _d.has("bite"):   # yılan: öndekini atılıp ısırır, dibindekini / yanındakini kuyruğuyla süpürür
		var dd: float = 1e6 if s.tgt == null or not is_instance_valid(s.tgt) else Vector2(s.tgt.global_position.x - s.global_position.x, s.tgt.global_position.z - s.global_position.z).length()
		if dd > float(_d["bite"][0]) * _k and _n % 3 != 0:
			_play("attack_a", [[int(_d["hit_a"]), func():
				Combat.hit_zone(s, s.global_position, s.face_dir(), float(_d["bite"][1]) * _k, 18.0, s.height, _info(dmg * 1.2, {"knock": 10.0, "launch": 4.0, "hitstop": 0.07}))
				Sfx.play("bite", s.global_position + s.face_dir() * 18.0 * _k, 0.7)]])
		else:
			_play("attack_b", [[int(_d["hit_b"]), func():
				Combat.hit_zone(s, s.global_position, s.face_dir(), float(_d["tail_r"]) * _k, 85.0, s.height, _info(dmg, {"knock": 20.0, "launch": 5.0, "hitstop": 0.06}))
				Sfx.play("whoosh", s.global_position, 0.5)
				_shake(0.6)]])
		return
	if _d.has("za"):
		var b := _n % 2 == 0
		var z: Array = _d["zb" if b else "za"]
		_play("attack_b" if b else "attack_a", [[int(_d["hit_b" if b else "hit_a"]), func():
			Combat.hit_zone(s, _org(), s.face_dir(), float(z[0]) * _k, float(z[1]), s.height, _info(dmg * float(z[2]), {"knock": float(z[3]), "launch": float(z[3]) * 0.3, "hitstop": 0.05}))
			Sfx.play("punch" if s.height < 5.0 else "boom", s.global_position, 1.1 if s.height < 5.0 else 0.8)
			if s.height > 5.0:
				_shake(0.6)]])
		return
	if _n % 2 == 1:   # sağ ön ayak tokadı
		_play("attack_a", [[int(_d["hit_a"]), func():
			Combat.hit_zone(s, s.global_position, s.face_dir(), s.radius + s.height * 0.9, 55.0, s.height, _info(dmg, {"knock": 18.0, "launch": 4.0, "hitstop": 0.06}))
			Sfx.play("punch", s.global_position, 0.6)]])
	else:   # gövde baskısı
		_play("attack_b", [[int(_d["hit_b"]), func():
			Combat.hit_zone(s, s.global_position, s.face_dir(), s.radius + s.height * 0.8, 80.0, s.height, _info(dmg * 1.1, {"knock": 12.0, "launch": 7.0, "hitstop": 0.08}))
			Sfx.play("boom", s.global_position, 0.8)
			_shake(0.7)]])


## Teknik seçimi: sıradaki, hedefin uzaklığına uyan teknik; aynısı art arda gelmez. Binici varken dalmaz (çağıranı gömmez)
func pick() -> String:
	var order: Array = _d["arts"]
	if "dappi" in _d["fx"] and not s.mounted and s.hp < s.max_hp * 0.6 and s.hp < _shed_hp:
		return "dappi"   # yaralanınca deri değiştirir (kanon: Manda boş derisini bırakıp toprağa kaçar)
	var can := func(a: String) -> bool:
		if a in NO_RIDE and (s.mounted or s.tgt == null or not is_instance_valid(s.tgt)):
			return false
		if a == _art and order.size() > 1:
			return false
		if a == "nin_uluma" and is_instance_valid(s.owner_f) and Time.get_ticks_msec() < int(s.owner_f.get_meta("uluma_son", 0)):
			return false
		if a == "karga_suru" and s.tgt != null and is_instance_valid(s.tgt) and Time.get_ticks_msec() < int(s.tgt.get_meta("karga_son", 0)):
			return false
		if s.tgt != null and is_instance_valid(s.tgt):
			var d: float = Vector2(s.tgt.global_position.x - s.global_position.x, s.tgt.global_position.z - s.global_position.z).length()
			return d >= float(RANGE[a][0]) * _u and d < float(RANGE[a][1]) * _u
		return true
	var i0 := order.find(_art) + 1
	for i in order.size():
		var a: String = order[(i0 + i) % order.size()]
		if can.call(a):
			return a
	return order[0]


func special(dmg: float, force := "") -> bool:
	if busy != "" and busy != "hit":
		return false
	ap.speed_scale = 1.0
	if force == "":
		force = care()
	_art = force if force != "" else pick()
	var col: Color = Contracts.DEFS[s.contract]["color"] if Contracts.DEFS.has(s.contract) else Color(0.8, 0.7, 0.4)
	Combat.popup_text(s.global_position + Vector3.UP * (s.height + 1.2), String(ARTS[_art]) + "!", col.lightened(0.35))
	match _art:
		"davul":
			# boğaz davulu: üç vuruşluk ses dalgası, önündeki 40 m'yi sarsar; kulağı çınlayan sersemler, son vuruş savurur
			_play("sk_davul", [[27, func():
				_fx("davul")
				_drum(dmg * 0.3, 0.5, 2.0)], [38, func(): _drum(dmg * 0.3, 0.5, 2.0)], [51, func(): _drum(dmg * 0.6, 0.8, 20.0)]])
		"tas":
			# sırtını silkeler: levhalar havada yay çizip öne saplanır; hasar yalnız taşın düştüğü yerde (arasından kaçılabilir)
			_play("sk_tas_yagmuru", [[35, func(): _rain(dmg)]])
		"gomul":
			_play("sk_gomul", [[14, func():
				_fx("gomul")
				Sfx.play("earth", s.global_position, 0.6)
				_shake(0.8)], [26, func(): _set_under(true)], [38, _under_target], [49, func():
				_fx("gomul")
				_set_under(false)
				Combat.hit_zone(s, s.global_position, Vector3.ZERO, s.radius + 6.0 * _k, 180.0, s.height, _info(dmg * 1.2, {"knock": 9.0, "launch": 14.0, "element": "doton", "stun": 0.6}))
				Sfx.play("boom", s.global_position, 0.6)
				_shake(1.2)]])
		"teppo":
			# üç su topu: her biri 42 m uçar (8 kare), yolundakini ve düştüğü yeri vurur
			_play("sk_teppodama", [[27, func():
				_teppo_fx = _aim(_fx("teppodama"), 42.0, 0.5, 1.45)
				_teppo(dmg)], [38, func(): _teppo(dmg)], [48, func(): _teppo(dmg)]])
		"yag":
			# yağ seli: düştüğü yer göl olur; yağa bulanan yavaşlar ve katonla tutuşur (Elements "oil")
			_play("sk_gamayudan", [[24, func():
				var fx := _aim(_fx("gamayudan"), 29.0, 0.6, 1.4)
				Sfx.play("water", s.global_position, 0.5)
				if fx != null:
					_oil(fx.global_transform * Vector3(0, 0, -29.0), dmg)]])
		"dosu":
			_play("sk_dosu", [[36, func():
				_fx("dosu")
				Sfx.play("whoosh", s.global_position, 0.45)], [42, func():
				Combat.hit_zone(s, s.global_position, s.face_dir(), 31.0 * _k, 32.0, s.height, _info(dmg * 1.4, {"knock": 20.0, "launch": 5.0, "hitstop": 0.08, "bleed": 3.0}))
				Sfx.play("boom", s.global_position, 0.7)
				_shake(1.0)]])
		"sicra":
			_play("sk_sicrama", [[18, _leap], [51, func():
				_fx("sicrama")
				Combat.hit_zone(s, s.global_position, Vector3.ZERO, 22.0 * _k, 180.0, s.height * 0.4, _info(dmg * 1.2, {"knock": 14.0, "launch": 10.0, "stun": 0.6}))
				Sfx.play("boom", s.global_position, 0.4)
				_shake(1.8)]])
		"sarma":
			# gövdesi hedefe dolanır, iki kez sıkar; halkanın dışına çıkan yakalanmaz
			_play("sk_sarma", [[9, func(): _slide(16.0 * _u, 24.0)], [38, func(): _coil(dmg * 0.2, true)], [40, func(): _fx("sarma")],
				[46, func(): _coil(dmg * 0.8, false)], [56, func(): _coil(dmg * 0.8, false)]])
		"aoda_sarma":
			# dolanır, iki kez sıkar, sonra bütün gövdesiyle savurup fırlatır (On Kuyruk kopyalarına yaptığı)
			_play("sk_sarma", [[3, func(): _slide(16.0 * _u, 18.0)], [14, func(): _fx("sarma")], [38, func(): _coil(dmg * 0.2, true)],
				[44, func(): _coil(dmg * 0.6, false)], [54, func(): _coil(dmg * 0.6, false)], [66, func():
				var at: Vector3 = s.global_position + s.face_dir() * 16.0 * _u
				at.y = Game.jutsu_floor_at(at).y + 2.0
				Combat.hit_sphere(s, at, 6.5 * _u, _info(dmg * 0.7, {"dir": (s.face_dir() + s.face_dir().cross(Vector3.UP) * 0.8).normalized(), "knock": 30.0, "launch": 11.0, "hitstop": 0.08}))
				Sfx.play("whoosh", at, 0.45)
				_shake(0.9)]])
		"aoda_hucum":
			# toprağı yararak kıvrılıp geçer: 30 m/sn, yolundakini iki yana savurur; binici başında durur
			_play("sk_hucum", [[1, func(): _charge(dmg * 1.2, 33.0)]])
		"aoda_sicra":
			# gerilip fırlar, kafası hedefin üstüne iner, gövdesi arkasından akar
			var goal := [s.global_position]
			_play("sk_sicrama", [[18, func():
				_fx("sicrama_kalkis")
				goal[0] = _spring()
				Sfx.play("earth", s.global_position, 0.6)], [38, func():
				var fx := _fx("sicrama_inis")
				if fx != null:
					fx.global_position = goal[0] + s.face_dir() * 16.0 * _k + Vector3.UP * 0.05   # efektin kafa izi kendi kökünün 16 m gerisinde
				var at: Vector3 = goal[0]
				Combat.hit_zone(s, at, Vector3.ZERO, 8.0 * _k, 180.0, s.height * 0.6, _info(dmg * 1.5, {"knock": 14.0, "launch": 10.0, "stun": 0.6, "hitstop": 0.07}))
				Sfx.play("boom", at, 0.5)
				_shake(1.3)]])
		"aoda_koru":
			# çağıranın çevresine iki kat dolanır (34-84 arası darbeler gövdesine iner), yaklaşana tıslayıp atılır (kanon olay: Boruto 76, Sarada)
			_play("sk_koruma", [[0, func(): _cover_move(12.0, 10.0)], [10, func(): _fx("koruma")], [34, func():
				if is_instance_valid(s.owner_f) and s.owner_f.global_position.distance_to(s.global_position + s.face_dir() * 12.0 * _u) < 4.5 * _u:
					_ward(s.owner_f, 50.0 / FPS, "Toguro Mamori", "Aoda çevrene dolandı: darbeler ona iner")], [49, func():
				Combat.hit_zone(s, s.global_position + s.face_dir() * 12.0 * _u, s.face_dir(), 15.0 * _u, 70.0, s.height, _info(dmg * 0.9, {"knock": 16.0, "launch": 4.0}))
				Sfx.play("th_snake", s.global_position, 0.8)
				_shake(0.5)]])
		"kuyruk":
			# kuyruğu yandan toprağa dalar, hedefin altından mızrak gibi çıkar; yer son 0.5 sn sabit (kaçılabilir)
			_play("sk_kuyruk", [[4, func(): _slide(18.0 * _u, 26.0)], [22, func():
				_fx("kuyruk")
				Sfx.play("earth", s.global_position, 0.7)], [46, func():
				var at: Vector3 = s.global_position + s.face_dir() * 18.0 * _u
				at.y = Game.jutsu_floor_at(at).y + minf(2.0, 5.0 * _u)
				Combat.hit_sphere(s, at, maxf(1.4, 4.5 * _u), _info(dmg * 1.5, {"knock": 4.0, "launch": 15.0, "hitstop": 0.07, "bleed": 3.0}))
				Sfx.play("boom", at, 0.8)
				_shake(0.9)]])
		"yeralti":
			_play("sk_yeralti", [[13, func():
				_fx("yeralti_dalis")
				Sfx.play("earth", s.global_position, 0.6)
				_shake(0.7)], [44, func(): _set_under(true)], [46, _under_target], [48, func(): _fx("yeralti_cikis")], [54, func(): _set_under(false)],
				[56, func(): _burst(dmg * 1.5)]])
		"dappi":
			_shed_hp = s.hp - s.max_hp * 0.25   # yeniden soyunması için yeni yara gerekir
			_play("sk_dappi", [[22, func():
				_fx("dappi")
				_set_under(true)
				s.statuses.clear()
				s.hp = minf(s.max_hp, s.hp + s.max_hp * 0.12)], [24, func(): _fx("yeralti_dalis")], [50, _under_target], [58, func(): _fx("yeralti_cikis")],
				[64, func(): _set_under(false)], [66, func(): _burst(dmg)]])
		"zesshi":
			# asit kolu 21 m öne iner, orada 6 m'lik göl kalır; değen erir (zehir gibi sürer) ve yapışkan asitte yavaşlar
			_play("sk_zesshi", [[27, func():
				var fx := _aim(_fx("zesshi"), 21.0, 0.45, 1.5)
				Sfx.play("water", s.global_position, 0.6)
				if fx != null:
					_acid_pool(fx.global_transform * Vector3(0, 0, -21.0), dmg)]])
		"sifa":
			# tabandan yayılan chakra ağı: içindeki dostlar beş kez iyileşir (toplam canın %20'si)
			_play("sk_sifa", [[18, func():
				_fx("sifa")
				Sfx.play("chakra", s.global_position, 1.2)], [40, _net], [50, _net], [60, _net], [70, _net], [80, _net]])
		"koruma":
			# çağıranın üstüne köprü gibi kapanır; 26-74 arası altındakine darbe işlemez
			_play("sk_koruma", [[0, func(): _cover_move()], [24, func(): _fx("koruma")], [26, func():
				if is_instance_valid(s.owner_f) and s.owner_f.global_position.distance_to(s.global_position + s.face_dir() * 6.5 * _u) < maxf(2.5, 5.0 * _u):
					_ward(s.owner_f, 1.6)]])
		"bolunme":
			# 28 parçaya dağılır (bu sırada tutulacak gövde yok), parçalar yaralı dostlara yapışıp iyileştirir, sonra yeniden birleşir
			_play("sk_bolunme", [[12, func(): _fx("bolunme")], [30, func(): _set_under(true)], [56, _send_parts], [100, func(): _set_under(false)]])
		"yut":
			_play("sk_yutma", [[4, func(): _slide(16.0 * _u, 14.0)], [20, func(): _fx("yutma")], [24, func():
				Sfx.play("bite", s.global_position, 0.8)
				_swallow(s.global_position + s.face_dir() * 18.0 * _u, 7.0 * _u, dmg * 1.6, 58.0)]])
		"suru_bag":
			_play("sk_baglama", [[8, func(): _slide(2.2 * _u, 22.0)], [34, func(): _fx("baglama")], [36, func(): _coil(dmg * 0.2, true, 2.2, 1.1)],
				[40, func(): _coil(dmg * 0.6, false, 2.2, 1.1)], [52, func(): _coil(dmg * 0.6, false, 2.2, 1.1)]])
		"zehir":
			var ev := [[2, func(): _slide(1.95 * _u, 12.0)], [14, func(): _fx("zehir")]]
			for i in 7:   # yedi yılan sırayla ısırır
				ev.append([15 + i * 4, func():
					Combat.hit_sphere(s, s.global_position + s.face_dir() * 1.95 * _u + Vector3.UP * 0.6, 1.1 * _u, _info(dmg * 0.2, {"knock": 0.0, "kind": "light", "poison": 0.8}))
					Sfx.play("bite", s.global_position, 1.6, 0.5)])
			_play("sk_zehir", ev)
		"manda_ra":
			# yüzlerce yılan dalga hâlinde akar: hasar ilerleyen ön kenarda (11 m)
			var ev := [[20, func():
				_fx("manda_ra")
				Sfx.play("earth", s.global_position, 1.1)]]
			var hit: Array = []
			for q in [[28, 2.0], [34, 4.0], [41, 5.8], [48, 7.6], [55, 9.3], [62, 11.0]]:
				ev.append([q[0], func():
					for x in [-1.8, 1.8]:
						var at: Vector3 = s.global_position + (s.face_dir() * float(q[1]) + s.face_dir().cross(Vector3.UP) * float(x)) * _u
						at.y = Game.jutsu_floor_at(at).y + 0.8
						hit.append_array(Combat.hit_sphere(s, at, 1.9 * _u, _info(dmg * 1.3, {"knock": 6.0, "stun": 0.5, "poison": 1.5}), hit))])
			_play("sk_manda_ra", ev)
		"suru_yer":
			_play("sk_yeralti", [[6, func():
				var fx := _fx("yeralti")
				if fx != null:
					get_tree().create_timer(30.0 / FPS).timeout.connect(fx.queue_free)
				Sfx.play("earth", s.global_position, 1.2)], [31, func(): _set_under(true)], [33, _under_target], [42, func():
				_fx("yeralti", 36.0)
				_set_under(false)], [52, func():
				Combat.hit_zone(s, s.global_position, Vector3.ZERO, 2.2 * _u, 180.0, 2.5, _info(dmg * 1.2, {"knock": 4.0, "launch": 7.0, "poison": 2.0}))
				Sfx.play("earth", s.global_position, 0.9)]])
		"kibi_atla":
			_play("sk_atlayis", [[10, func(): _leap_to(1.45, 18.0)], [28, func():
				_fx("atlayis")
				Combat.hit_sphere(s, s.global_position + s.face_dir() * 1.45 * _k + Vector3.UP * 0.6, 1.6 * _k, _info(dmg * 1.3, {"knock": 9.0, "launch": 4.0, "hitstop": 0.06}))
				Sfx.play("punch", s.global_position, 0.8)]])
		"kibi_pence":
			var ev := [[8, func(): _fx("pence")]]
			for q in [[10, 0.4, 1.0], [22, 0.4, 1.0], [34, 0.7, 7.0]]:
				ev.append([q[0], func():
					Combat.hit_zone(s, s.global_position, s.face_dir(), 1.7 * _k, 50.0, 2.0, _info(dmg * float(q[1]), {"knock": float(q[2]), "kind": "light", "bleed": 1.0}))
					Sfx.play("whoosh", s.global_position, 1.4, 0.7)])
			_play("sk_pence", ev)
		"kibi_tas":
			_play("sk_firlat", [[27, func():
				var fx := _aim(_fx("firlat"), 9.0, 0.4, 1.5)
				Sfx.play("whoosh", s.global_position, 1.1)
				if fx != null:
					_throw(fx.global_transform, dmg)]])
		"kibi_kuyruk":
			_play("sk_kuyruk", [[10, func(): _fx("kuyruk")], [18, func():
				Combat.hit_zone(s, s.global_position, Vector3.ZERO, 1.4 * _k, 180.0, 1.5, _info(dmg, {"knock": 8.0, "launch": 2.0}))
				Sfx.play("whoosh", s.global_position, 1.2)]])
		"enma_uza":
			# sopaya dönüşüp 12 m uzar, önündeki hattı deler
			_play("sk_uzama", [[25, func(): _fx("uzama")], [29, func():
				Combat.hit_zone(s, s.global_position, s.face_dir(), 12.0 * _k, 7.0, 2.6, _info(dmg * 1.5, {"knock": 20.0, "launch": 3.0, "hitstop": 0.07}))
				Sfx.play("metal", s.global_position + s.face_dir() * 6.0, 0.7)]])
		"enma_kafes":
			# Kongō Rōheki: hedefin çevresinden elmas sopalar yükselir; yalnız kafesin içinde kalan tutulur
			var at: Vector3 = s.tgt.global_position if s.tgt != null and is_instance_valid(s.tgt) else s.global_position + s.face_dir() * 6.0 * _k
			at.y = Game.jutsu_floor_at(at).y
			_play("sk_kafes", [[17, func():
				var fx := _fx("kafes")
				if fx != null:
					fx.global_position = at
				Sfx.play("earth", at, 0.9)], [27, func():
				for f in Combat.hit_sphere(s, at + Vector3.UP, 2.1 * _k, _info(dmg * 0.7, {"knock": 0.0})):
					if is_instance_valid(f) and f.has_method("apply_status") and float(f.height) < 4.5 * _k:
						f.apply_status("bind", 2.0)
				Sfx.play("metal", at, 0.6)]])
		"enma_yakala":
			_play("sk_yakala", [[6, func(): _slide(1.7 * _k, 12.0)], [20, func():
				for f in Combat.hit_sphere(s, s.global_position + s.face_dir() * 1.7 * _k + Vector3.UP, 1.3 * _k, _info(dmg * 0.3, {"knock": 0.0, "kind": "light"})):
					if is_instance_valid(f) and f.has_method("apply_status"):
						f.apply_status("bind", 0.6)], [38, func():
				_fx("yakala")
				Combat.hit_sphere(s, s.global_position + s.face_dir() * 1.75 * _k + Vector3.UP, 2.0 * _k, _info(dmg * 1.4, {"knock": 8.0, "launch": 6.0, "stun": 0.6, "hitstop": 0.08}))
				Sfx.play("boom", s.global_position, 0.9)]])
		"dokugiri":
			# mor zehir bulutu yuvarlanır: 24 karede 12 m, 50'de 24 m; içinde kalan zehirlenir ve ağırlaşır
			var ev := [[30, func():
				_fx("dokugiri")
				Sfx.play("wind", s.global_position, 0.6)]]
			for q in [[42, 8.0], [52, 13.0], [64, 18.0], [76, 24.0], [88, 24.0]]:
				ev.append([q[0], func(): _mist(_mouth_at(), s.face_dir(), float(q[1]) * _k, 25.0, dmg * 0.3)])
			_play("sk_dokugiri", ev)
			_late_mist(dmg)
		"pusu":
			# gövdesini gömer, yalnız başı dışarıda; göğe püskürttüğü sis çevresine çöker (13 m)
			var ev := [[10, func():
				_fx("pusu")
				Sfx.play("earth", s.global_position, 0.6)]]
			for q in [72, 82, 92, 102, 112]:
				ev.append([q, func(): _mist(s.global_position, Vector3.ZERO, 13.0 * _k, 180.0, dmg * 0.35)])
			_play("sk_pusu", ev)
		"ibu_yut":
			_play("sk_yutma", [[12, func():
				_fx("yutma_dalis")
				Sfx.play("earth", s.global_position, 0.6)
				_shake(0.7)], [31, func(): _set_under(true)], [34, _under_target], [46, func(): _fx("yutma")], [48, func(): _set_under(false)], [52, func():
				_swallow(s.global_position, 3.2 * _k, dmg * 1.8, 40.0)
				Combat.hit_zone(s, s.global_position, Vector3.ZERO, 6.0 * _k, 180.0, s.height, _info(dmg * 0.6, {"knock": 8.0, "launch": 8.0, "element": "doton"}))
				Sfx.play("boom", s.global_position, 0.5)
				_shake(1.1)]])
		"ibu_kuyruk":
			# kuyruk arkasını ve sağını süpürür: önce döner, hedef süpürülen yana gelir
			create_tween().tween_property(s, "facing", s.facing + deg_to_rad(125.0), 16.0 / FPS).set_trans(Tween.TRANS_SINE)
			_play("sk_kuyruk", [[20, func(): _fx("kuyruk")], [25, func():
				Combat.hit_zone(s, s.global_position, s.face_dir().rotated(Vector3.UP, deg_to_rad(-135.0)), 11.5 * _k, 95.0, s.height * 0.6, _info(dmg * 1.2, {"knock": 22.0, "launch": 5.0, "hitstop": 0.07}))
				Sfx.play("whoosh", s.global_position, 0.5)
				_shake(0.8)]])
		"kanat":
			# iki ağır kanat vuruşu: rüzgâr 34 m'ye sürükler
			var gust := func():
				Combat.hit_zone(s, _org(), s.face_dir(), 34.0 * _k, 32.0, s.height, _info(dmg * 0.8, {"knock": 24.0, "launch": 6.0, "element": "fuuton"}))
				Sfx.play("wind", s.global_position, 0.6)
				_shake(0.7)
			_play("sk_kanat", [[22, func(): _fx("kanat")], [27, gust], [51, gust]])
		"tsume":
			# iki pençeyle kapar, savurup fırlatır (kanon: Garuda'nın Danzō'ya dalışı)
			_play("sk_pence", [[4, func(): _slide(5.0 * _k, 18.0)], [16, func(): _fx("pence")], [25, func():
				for f in Combat.hit_sphere(s, _org() + s.face_dir() * 5.0 * _k + Vector3.UP * 1.5, 3.2 * _k, _info(dmg * 0.5, {"knock": 0.0})):
					if is_instance_valid(f) and f.has_method("apply_status"):
						f.apply_status("bind", 0.6)
				Sfx.play("bite", s.global_position, 0.8)], [43, func():
				Combat.hit_sphere(s, _org() + s.face_dir() * 5.0 * _k + Vector3.UP * 1.5, 3.6 * _k, _info(dmg * 1.1, {"knock": 28.0, "launch": 11.0, "hitstop": 0.07}))
				Sfx.play("whoosh", s.global_position, 0.6)]])
		"pike":
			_play("sk_pike", [[12, func(): _leap_to(0.0, 28.0)], [20, func(): _fx_follow("pike", 20.0)], [40, func():
				Combat.hit_zone(s, _org(), Vector3.ZERO, 6.5 * _k, 180.0, s.height, _info(dmg * 1.5, {"knock": 14.0, "launch": 8.0, "stun": 0.5, "hitstop": 0.08}))
				Sfx.play("boom", s.global_position, 0.5)
				_shake(1.3)]])
		"kumo_ag":
			# karnındaki örgü ucundan ağ fırlatır: 12 m önde açılıp üstüne kapanır, altında kalan yere yapışır
			_play("sk_ag", [[23, func():
				_web = _aim(_fx("ag"), 12.0, 0.7, 1.4)
				Sfx.play("whoosh", s.global_position, 1.3)], [37, func():
				if _caught(_web, 12.0, 3.0, dmg * 0.5, 3.0):
					_hold(_web, 40.0, 1.5)]])
		"kumo_yagmur":
			# yumurta kesesini ipiyle göğe asar; kese yarılır, yavrular ipten iner: indikleri yerde 5 m'ye dağılıp ısırır
			var ev := [[36, func():
				_web = _aim(_fx("yagmur"), 9.0, 0.7, 1.45)
				Sfx.play("whoosh", s.global_position, 1.1)]]
			for q in [66, 74, 82, 90]:
				ev.append([q, func(): _brood(_web, dmg * 0.4)])
			_play("sk_yagmur", ev)
		"kumo_koza":
			# ön ayaklarıyla döndüre döndüre ipe sarar; koza yalnız gerçekten yakalananın çevresinde örülür
			_play("sk_koza", [[3, func(): _slide(5.2 * _k, 14.0)], [18, func(): _cocoon(dmg)]])
		"kumo_dusus":
			_play("sk_dusus", [[14, func(): _leap_to(0.0, 30.0)], [44, func():
				_fx("dusus")
				Combat.hit_zone(s, _org(), Vector3.ZERO, 4.2 * _k, 180.0, s.height, _info(dmg * 1.5, {"knock": 12.0, "launch": 7.0, "stun": 0.5, "hitstop": 0.08}))
				Sfx.play("boom", s.global_position, 0.7)
				_shake(0.9)]])
		"taka_goz":
			# Keskin Göz: yükselip tarar, bakışı hedefe kilitlenir; hedefin üstünde şahin gözü açık kaldıkça saklanamaz, yavaşlar
			_play("sk_goz", [[20, func(): _fx("goz")], [24, func():
				if s.tgt != null and is_instance_valid(s.tgt):
					s.tgt.apply_status("slow", 2.5)
					s._mark(s.tgt, Color(1.0, 0.85, 0.3))
					_eye_over(s.tgt)]])
		"taka_tirmik":
			# yüzüne dalıp beş pençe atar
			var ev := [[2, func(): _to_face(14.0)], [10, func(): _fx("tirmik")]]
			for q in [18, 24, 30, 36, 42]:
				ev.append([q, func():
					Combat.hit_sphere(s, s.global_position + s.face_dir() * 0.5 + Vector3.UP * 0.3, 1.1, _info(dmg * 0.35, {"knock": 0.0, "kind": "light", "bleed": 1.0}))])
			_play("sk_tirmik", ev)
		"taka_pike":
			_play("sk_pike", [[12, func(): _leap_to(0.0, 28.0)], [20, func(): _fx_follow("pike", 20.0)], [40, func():
				Combat.hit_zone(s, _org(), Vector3.ZERO, 1.6, 180.0, 2.0, _info(dmg * 1.5, {"knock": 5.0, "stun": 0.4}))
				Sfx.play("punch", s.global_position, 1.3)]])
		"kaza_firtina":
			# kendi ekseninde döner: çevresini savurur, sonunda hortumu ileri salar (20 m)
			var ev := [[14, func():
				_fx("firtina")
				Sfx.play("wind", s.global_position, 0.8)]]
			for q in [24, 38, 52]:
				ev.append([q, func(): Combat.hit_zone(s, _org(), Vector3.ZERO, 7.0 * _k, 180.0, s.height, _info(dmg * 0.4, {"knock": 5.0, "element": "fuuton"}))])
			for q in [[76, 6.0], [83, 12.0], [90, 18.0]]:
				ev.append([q[0], func():
					Combat.hit_sphere(s, _org() + s.face_dir() * float(q[1]) * _k + Vector3.UP * 1.2, 3.2 * _k, _info(dmg * 0.9, {"knock": 16.0, "launch": 9.0, "element": "fuuton"}))])
			_play("sk_firtina", ev)
		"kaza_bicak":
			_play("sk_bicak", [[22, func(): _fx("bicak")], [31, func():
				Combat.hit_zone(s, _org(), s.face_dir(), 14.0 * _k, 13.0, s.height, _info(dmg * 1.3, {"knock": 8.0, "element": "fuuton", "bleed": 2.0, "hitstop": 0.05}))
				Sfx.play("whoosh", s.global_position, 0.9)]])
		"kaza_pence":
			_play("sk_pence", [[4, func(): _slide(2.5 * _k, 18.0)], [16, func(): _fx("pence")], [25, func():
				for f in Combat.hit_sphere(s, _org() + s.face_dir() * 2.5 * _k + Vector3.UP, 1.7 * _k, _info(dmg * 0.5, {"knock": 0.0})):
					if is_instance_valid(f) and f.has_method("apply_status"):
						f.apply_status("bind", 0.6)], [43, func():
				Combat.hit_sphere(s, _org() + s.face_dir() * 2.5 * _k + Vector3.UP, 2.0 * _k, _info(dmg * 1.1, {"knock": 20.0, "launch": 9.0, "hitstop": 0.06}))
				Sfx.play("whoosh", s.global_position, 0.8)]])
		"kichi_agda":
			# ağda topu tükürür: düştüğü yer yapışkan gölet olur, basan yapışır
			_play("sk_mizuame", [[3, func(): _slide(3.0 * _u, 17.0)], [21, func():
				var fx := _aim(_fx("mizuame"), 3.0, 0.5, 2.0)
				Sfx.play("water", s.global_position, 1.4, 0.7)
				_puddle(fx, 3.0, 1.5, 9.0, 70.0, dmg, "bind")]])
		"kichi_yag":
			_play("sk_yag", [[2, func(): _slide(1.9 * _u, 16.0)], [19, func():
				var fx := _aim(_fx("yag"), 1.9, 0.6, 2.0)
				Sfx.play("water", s.global_position, 1.2, 0.7)
				_puddle(fx, 1.8, 1.3, 8.0, 62.0, dmg * 0.6, "oil")]])
		"kichi_dil":
			# dili yapışır (12), 20'ye dek geri çekerken küçük hedefi de sürükler
			_play("sk_dil", [[1, func(): _slide(2.1 * _u, 10.0)], [11, func(): _fx("dil")], [12, func():
				for f in Combat.hit_sphere(s, s.global_position + s.face_dir() * 2.0 * _u + Vector3.UP * 0.6, 1.1, _info(dmg * 1.1, {"knock": 0.0, "kind": "light"})):
					if is_instance_valid(f) and f.has_method("apply_status") and float(f.height) < 3.0:
						f.apply_status("bind", 0.7)
						var to: Vector3 = s.global_position + s.face_dir() * 1.0
						to.y = f.global_position.y
						f.create_tween().tween_property(f, "global_position", to, 8.0 / FPS)
				Sfx.play("whoosh", s.global_position, 1.6, 0.6)]])
		"kichi_goz":
			# zıplayıp etrafa bakar, gördüğü düşmanları bağırarak gösterir
			_play("sk_gozcu", [[4, func(): _fx("gozcu")], [37, func():
				for f in get_tree().get_nodes_in_group("fighters"):
					if Combat.hostile(s, f) and not f.is_dead() and f.global_position.distance_to(s.global_position) < 70.0:
						s._mark(f, Color(1.0, 0.85, 0.3))
				s.say("Düşman görüyorum!", 2.0)]])
		"ning_don":
			# kabuğuna çekilip topaç gibi döner, 22-60 arası hedefe sürülür
			_play("sk_donus", [[22, func(): _spin(dmg)]])
		"ning_sars":
			_play("sk_sarsinti", [[4, func(): _slide(1.0 * _k, 14.0)], [29, func():
				_fx("sarsinti")
				Combat.hit_zone(s, s.global_position, Vector3.ZERO, 2.6 * _k, 180.0, 2.5, _info(dmg * 1.4, {"knock": 5.0, "launch": 6.0, "stun": 0.8, "element": "doton", "hitstop": 0.06}))
				Sfx.play("boom", s.global_position, 1.1)
				_shake(0.3)]])
		"ning_kalkan":
			# çağıranın önüne geçip kabuk levhalarını duvar gibi büyütür (16-54)
			_play("sk_kalkan", [[0, _front_of_owner], [14, func(): _fx("kalkan")], [16, func():
				if is_instance_valid(s.owner_f) and s.owner_f.global_position.distance_to(s.global_position) < 4.0 * _k:
					_ward(s.owner_f, 38.0 / FPS, "Kōra Tate", "Ningame kabuğunu önüne gerdi: darbelerin çoğu ona iner", 0.15)]])
		"ning_siper":
			_play("sk_siper", [[12, func():
				_fx("siper")
				guard = 0.15], [58, func(): guard = 1.0]])
		"gen_deprem":
			# iki ön ayağıyla yere basar: yarık 1.5 m/kare hızla 38 m öne yürür
			var ev := [[65, func():
				_fx("deprem")
				Combat.hit_zone(s, s.global_position, s.face_dir(), 14.0 * _k, 60.0, s.height, _info(dmg, {"knock": 10.0, "launch": 6.0, "element": "doton"}))
				Sfx.play("boom", s.global_position, 0.4)
				_shake(1.4)]]
			var hit: Array = []
			for i in 9:
				ev.append([67 + i * 2, func():
					var at: Vector3 = s.global_position + s.face_dir() * (11.0 + 3.2 * i) * _k
					at.y = Game.jutsu_floor_at(at).y + 1.0
					hit.append_array(Combat.hit_sphere(s, at, 3.0 * _k, _info(dmg * 1.3, {"knock": 5.0, "launch": 13.0, "stun": 0.5, "element": "doton", "hitstop": 0.05}), hit))
					if i % 3 == 0:
						Sfx.play("earth", at, 0.6)])
			_play("sk_deprem", ev)
		"gen_toprak":
			# ağzından ağır çamur seli: 18 m önde yere vurup yığılır; yığında kalan ağırlaşır
			var mud: Array = [null]
			_play("sk_toprak", [[53, func():
				mud[0] = _aim(_fx_mouth("toprak"), 18.5, 0.55, 1.5)
				Sfx.play("earth", s.global_position, 0.5)], [62, func(): _mud(mud[0], dmg * 1.3, 8.0)], [74, func(): _mud(mud[0], dmg * 0.4, 0.0)], [86, func(): _mud(mud[0], dmg * 0.4, 0.0)]])
		"gen_kuyruk":
			# kuyruğu arkasındakine iner: hedef öndeyse önce döner
			var want: float = s.facing
			if s.tgt != null and is_instance_valid(s.tgt):
				var v: Vector3 = s.tgt.global_position - s.global_position
				want = atan2(v.x, v.z)
			create_tween().tween_property(s, "facing", s.facing + wrapf(want - s.facing, -PI, PI), 30.0 / FPS).set_trans(Tween.TRANS_SINE)
			_play("sk_yilan", [[46, func():
				_fx("yilan")
				var at: Vector3 = s.global_position - s.face_dir() * 14.5 * _k
				at.y = Game.jutsu_floor_at(at).y + 1.0
				Combat.hit_sphere(s, at, 6.0 * _k, _info(dmg * 1.5, {"knock": 12.0, "launch": 10.0, "stun": 0.6, "hitstop": 0.08}))
				Sfx.play("boom", at, 0.5)
				_shake(1.1)]])
		"gen_siper":
			# kabuğuna kapanır, çevresinde kaya dişleri yükselir; yanındaki ve sırtındaki dostlar korunur
			_play("sk_siper", [[34, func():
				_fx("siper")
				guard = 0.1
				for f in _friends(20.0 * _k, s.global_position):
					_ward(f, 78.0 / FPS, "Kōra Yōsai", "Genbu'nun kaya siperi seni koruyor", 0.2)
				Sfx.play("earth", s.global_position, 0.5)
				_shake(0.9)], [112, func(): guard = 1.0]])
		"baku_yut":
			# önündeki 30 m'yi ağzına çeker, dibine geleni yutar
			_play("sk_yutus", [[20, func():
				_fx_mouth("yutus")
				Sfx.play("wind", s.global_position, 0.5)
				_inhale(60.0)], [84, func():
				_swallow(s.global_position + s.face_dir() * 8.0 * _k, 5.0 * _k, dmg * 1.8, 20.0)
				Sfx.play("bite", s.global_position, 0.6)]])
		"baku_ruzgar":
			var ev := [[26, func():
				_fx("ruzgar")
				Sfx.play("wind", s.global_position, 0.7)]]
			for q in [[30, 14.0, 0.5], [38, 24.0, 0.5], [47, 32.0, 0.6]]:
				ev.append([q[0], func():
					Combat.hit_zone(s, s.global_position, s.face_dir(), float(q[1]) * _k, 16.0, s.height, _info(dmg * float(q[2]), {"knock": 18.0, "launch": 5.0, "element": "fuuton"}))
					_shake(0.4)])
			_play("sk_ruzgar", ev)
		"baku_ruya":
			# düşlerini çeker: hedef uykuya dalar, Baku yediği düşle iyileşir
			_play("sk_ruya", [[28, func():
				_aim(_fx("ruya"), 24.0, 0.25, 1.4)
				if s.tgt != null and is_instance_valid(s.tgt) and s.tgt.has_method("apply_status") and not s.tgt.is_dead():
					s.tgt.apply_status("slow", 3.0)
				Sfx.play("genjutsu", s.global_position, 0.6)], [52, func():
				var t = s.tgt
				if t == null or not is_instance_valid(t) or t.is_dead() or t.global_position.distance_to(s.global_position) > 36.0 * _k:
					return
				t.take_hit(_info(dmg * 0.8, {"knock": 0.0, "kind": "light", "attacker": s}))
				if t.has_method("apply_status"):
					t.apply_status("stun", 2.5)
				s.hp = minf(s.max_hp, s.hp + s.max_hp * 0.05)]])
		"baku_hucum":
			_play("sk_hucum", [[18, func(): _slide(8.0 * _k, 15.0)], [34, func():
				_fx("hucum")
				Combat.hit_zone(s, s.global_position, s.face_dir(), 11.5 * _k, 32.0, s.height, _info(dmg * 1.5, {"knock": 10.0, "launch": 15.0, "hitstop": 0.08, "bleed": 3.0}))
				Sfx.play("boom", s.global_position, 0.6)
				_shake(1.0)]])
		"karga_suru":
			# kargalar hedefin çevresini sarar: görüşü kapanır, yanılsamada kalır
			var t = s.tgt
			_play("sk_suru", [[1, func():
				if t == null or not is_instance_valid(t) or t.is_dead() or Time.get_ticks_msec() < int(t.get_meta("karga_son", 0)):
					return
				t.set_meta("karga_son", Time.get_ticks_msec() + 12000)
				_swarm_on(t, dmg)]])
		"karga_dalis":
			var t = s.tgt
			_play("sk_dalis", [[1, func(): _to_face(20.0)], [4, func():
				if t != null and is_instance_valid(t) and Time.get_ticks_msec() > int(t.get_meta("karga_dal", 0)):
					t.set_meta("karga_dal", Time.get_ticks_msec() + 4000)   # sürü birlikte dalar; öteki kargalar yalnız kendi pençesini vurur
					var fx := _fx("dalis")
					if fx != null:
						fx.global_position = Game.jutsu_floor_at(t.global_position)
						for q in [10, 16, 22]:
							get_tree().create_timer(q / FPS).timeout.connect(func():
								if not s.dead and is_instance_valid(t):
									Combat.hit_sphere(s, t.global_position + Vector3.UP, 1.5, _info(dmg * 0.7, {"knock": 0.0, "kind": "light", "bleed": 1.0})))], [22, func():
				Combat.hit_sphere(s, s.global_position + s.face_dir() * 0.5, 1.2, _info(dmg * 0.6, {"knock": 1.0, "kind": "light"}))]])
		"karga_dagil":
			# Karasu Bunshin: darbe yiyen çağıran kargalara dağılır, vuran boşa savurur ve yanılsamaya düşer
			var o = s.owner_f
			_play("sk_dagil", [[1, func():
				if not is_instance_valid(o) or Time.get_ticks_msec() < int(o.get_meta("karga_kac", 0)):
					return
				o.set_meta("karga_kac", Time.get_ticks_msec() + 20000)
				var fx := _fx("dagil")
				if fx != null:
					fx.global_position = o.global_position
				_ward(o, 1.6, "Karasu Bunshin", "Kargalara dağıldın: darbeler boşa gidiyor")
				Combat.hit_zone(s, o.global_position, Vector3.ZERO, 5.0, 180.0, 3.0, _info(dmg * 0.4, {"knock": 0.0, "kind": "light", "stun": 1.6}))
				Sfx.play("genjutsu", o.global_position, 1.2)]])
		"ken_patla":
			# sıçrayıp çatalı saplar; çatal ucu patlar (Pain'e karşı kullandığı patlayan sasumata)
			_play("sk_patlama", [[3, func(): _slide(4.8 * _k, 22.0)], [28, func(): _fx("patlama")], [29, func():
				Combat.hit_sphere(s, _org() + s.face_dir() * 4.8 * _k + Vector3.UP, 3.0 * _k, _info(dmg * 1.7, {"knock": 15.0, "launch": 9.0, "hitstop": 0.08}))
				Sfx.play("boom", s.global_position, 0.9)
				_shake(0.8)]])
		"ken_kistir":
			_play("sk_kistir", [[2, func(): _slide(4.1 * _k, 16.0)], [18, func(): _fx("kistir")], [19, func():
				for f in Combat.hit_sphere(s, _org() + s.face_dir() * 4.1 * _k + Vector3.UP * 0.8, 1.5 * _k, _info(dmg * 0.9, {"knock": 0.0, "hitstop": 0.06})):
					if is_instance_valid(f) and f.has_method("apply_status"):
						f.apply_status("bind", 37.0 / FPS)
				Sfx.play("boom", s.global_position, 1.2)
				_shake(0.4)], [40, func():
				Combat.hit_sphere(s, _org() + s.face_dir() * 4.1 * _k + Vector3.UP * 0.8, 1.5 * _k, _info(dmg * 0.6, {"knock": 0.0, "kind": "light"}))]])
		"ken_savur":
			# çatalın arasına alıp başının üstünden arkasına fırlatır
			_play("sk_savur", [[1, func(): _slide(4.4 * _k, 14.0)], [15, func(): _fx("savur")], [16, func():
				var c: Array = Combat.hit_sphere(s, _org() + s.face_dir() * 4.4 * _k + Vector3.UP * 0.8, 1.5 * _k, _info(dmg * 0.4, {"knock": 0.0, "kind": "light"}))
				_grip(c, "sasumata", Vector3(0.0, 3.2, 0.0), 18.0)
				Sfx.play("whoosh", s.global_position, 0.7)], [34, func():
				Combat.hit_sphere(s, _org() - s.face_dir() * 2.6 * _k + Vector3.UP * 3.0 * _k, 2.8 * _k, _info(dmg * 1.3, {"dir": -s.face_dir(), "knock": 24.0, "launch": 8.0}))]])
		"ken_kalkan":
			_play("sk_kalkan", [[9, func(): guard = 0.15], [37, func(): _fx("kalkan")], [38, func():
				Combat.hit_zone(s, _org(), s.face_dir(), 3.4 * _k, 55.0, s.height, _info(dmg * 0.9, {"knock": 18.0, "launch": 3.0, "stun": 0.4}))
				Sfx.play("clash", s.global_position, 0.7)], [64, func(): guard = 1.0]])
		"pak_toprak":
			_burrow("sk_toprak", "toprak", 0.5, dmg)
		"nin_tsuiga":
			_burrow("sk_tsuiga", "tsuiga", 0.95, dmg)
		"bull_tsuiga":
			_burrow("sk_tsuiga", "tsuiga", 2.0, dmg)
		"pak_isir":
			_bite(0.46, 0.5, dmg, "")
		"nin_isir":
			_bite(0.95, 0.75, dmg, "")
		"bull_isir":
			_bite(7.2, 3.2, dmg, "mouth")   # küçük hedefi ağzına alıp silkeler
		"pak_kopya":
			_play("sk_kopya", [[20, func(): _fx("kopya")], [29, func(): _pug_copies(dmg)]])
		"pak_koku":
			# izi koklar, başını kaldırınca ayak izleri hedefe doğru belirir
			var near = Combat.nearest_enemy(s, 160.0)
			if near != null:
				var v: Vector3 = near.global_position - s.global_position
				s.facing = atan2(-v.x, -v.z)
			_play("sk_koku", [[6, func(): _fx("koku")], [66, func():
				for f in get_tree().get_nodes_in_group("fighters"):
					if Combat.hostile(s, f) and not f.is_dead() and f.global_position.distance_to(s.global_position) < 160.0:
						s._mark(f, Color(1.0, 0.6, 0.3))
				Sfx.play("th_dog", s.global_position, 1.5, 0.7)]])
		"nin_uluma":
			# uluyunca bütün sürü aynı anda saldırır
			if is_instance_valid(s.owner_f):
				s.owner_f.set_meta("uluma_son", Time.get_ticks_msec() + 20000)
			_play("sk_uluma", [[26, func(): Sfx.play("th_dog", s.global_position, 0.75)], [56, func():
				for m in get_tree().get_nodes_in_group("fighters"):
					if m is Summon and m != s and m.owner_f == s.owner_f and m.contract == "köpek" and not m.dead:
						m.special_cd = 0.0]])
		"bull_kukre":
			var ev := [[18, func():
				_fx("kukreme")
				Sfx.play("growl", s.global_position, 0.5)]]
			for q in [[22, 14.0], [31, 20.0], [40, 25.0]]:
				ev.append([q[0], func():
					Combat.hit_zone(s, s.global_position, s.face_dir(), float(q[1]) * _k, 30.0, s.height, _info(dmg * 0.45, {"knock": 9.0, "stun": 0.7}))
					_shake(0.6)])
			_play("sk_kukreme", ev)
		"bull_ezme":
			_play("sk_ezme", [[8, func(): _slide(3.0 * _k, 20.0)], [27, func(): _fx("ezme")], [29, func():
				Combat.hit_sphere(s, s.global_position + s.face_dir() * 2.6 * _k + Vector3.UP, 7.0 * _k, _info(dmg * 1.6, {"knock": 11.0, "launch": 11.0, "stun": 0.6, "hitstop": 0.09}))
				Sfx.play("boom", s.global_position, 0.5)
				_shake(1.3)]])
		"kama_kesik":
			_play("sk_kesik", [[1, func(): _slide(1.2 * _k, 14.0)], [13, func(): _fx("kesik")], [16, func():
				Combat.hit_zone(s, _org(), s.face_dir(), 2.3 * _k, 75.0, s.height + 1.0, _info(dmg * 1.1, {"knock": 5.0, "element": "fuuton", "bleed": 2.0}))
				Sfx.play("slash", s.global_position, 1.2)]])
		"kama_itachi":
			# rüzgâra binip havada döner, orağı çevresindeki herkesi biçer
			var ev := [[1, func(): _slide(0.9 * _k, 18.0)], [18, func():
				_fx("kamaitachi")
				Sfx.play("wind", s.global_position, 1.3)]]
			for q in [24, 32, 40, 48, 56]:
				ev.append([q, func():
					Combat.hit_sphere(s, _org() + Vector3.UP * 0.9 * _k, 2.4 * _k, _info(dmg * 0.35, {"knock": 1.0 if q < 56 else 10.0, "launch": 0.0 if q < 56 else 5.0, "kind": "light", "element": "fuuton", "bleed": 1.0}))
					Sfx.play("slash", s.global_position, 1.4, 0.6)])
			_play("sk_kamaitachi", ev)
		"kama_kiri":
			_play("sk_kirikiri", [[14, func(): _drill(dmg)]])
		"neko_pati":
			_play("sk_pati", [[1, func(): _slide(0.9 * _k, 15.0)], [16, func(): _fx("pati")], [18, func():
				Combat.hit_zone(s, _org(), s.face_dir(), 2.0 * _k, 45.0, 2.0, _info(dmg * 1.3, {"knock": 14.0, "launch": 3.0, "stun": 0.6}))
				Sfx.play("punch", s.global_position, 1.4)]])
		"neko_hikkaki":
			var ev := [[1, func(): _slide(0.6 * _k, 12.0)], [12, func(): _fx("hikkaki")]]
			for q in [14, 20, 26, 32, 38, 45]:
				ev.append([q, func():
					Combat.hit_zone(s, _org(), s.face_dir(), 1.4 * _k, 55.0, 2.0, _info(dmg * 0.35, {"knock": 0.5, "kind": "light", "bleed": 1.0}))
					Sfx.play("slash", s.global_position, 1.6, 0.5)])
			_play("sk_hikkaki", ev)
		"neko_tobi":
			_play("sk_tobi", [[10, func(): _leap_to(0.35, 15.0)], [24, func(): _fx("tobi")], [25, func():
				Combat.hit_sphere(s, _org() + s.face_dir() * 0.3 * _k + Vector3.UP * 0.4, 1.2, _info(dmg * 1.1, {"knock": 1.0, "stun": 0.5, "bleed": 1.0}))
				Sfx.play("slash", s.global_position, 1.4)]])
		"neko_pence":
			var ev := [[1, func(): _slide(7.0 * _k, 18.0)], [23, func(): _fx("pence")]]
			for q in [25, 38]:
				ev.append([q, func():
					Combat.hit_zone(s, s.global_position, s.face_dir(), 12.0 * _k, 40.0, s.height, _info(dmg * 0.9, {"knock": 4.0 if q == 25 else 16.0, "launch": 5.0, "bleed": 3.0, "hitstop": 0.07}))
					Sfx.play("slash", s.global_position, 0.6)
					_shake(0.7)])
			_play("sk_pence", ev)
		"neko_alev":
			# iki kuyruğunun ucunda mavi alev yanar; yedi alev direği sırayla yükselir, içinde kalan yanar
			_play("sk_alev", [[22, func():
				_tail_flame("tail_4")
				_tail_flame("tail2_4")
				Sfx.play("fire", s.global_position, 0.7)], [28, func(): _pillars(dmg)]])
		"neko_goz":
			# genjutsu: göz göze gelen korkuya kapılır (genjutsu bağışıklığı olanda tutmaz)
			_play("sk_goz", [[26, func():
				_fx("goz")
				Sfx.play("genjutsu", s.global_position, 0.6)], [34, func():
				for f in Combat.hit_zone(s, s.global_position, s.face_dir(), 34.0 * _k, 32.0, s.height, _info(dmg * 0.4, {"knock": 0.0, "kind": "light"})):
					if is_instance_valid(f) and f.has_method("apply_status") and not f.is_dead() and Eyes.genjutsu_resist(f) > 0.0:
						f.apply_status("fear", 2.5)]])
		"neko_atil":
			_play("sk_atil", [[12, func(): _leap_to(5.5, 17.0)], [27, func(): _fx("atil")], [29, func():
				Combat.hit_sphere(s, s.global_position + s.face_dir() * 5.0 * _k + Vector3.UP, 6.0 * _k, _info(dmg * 1.5, {"knock": 10.0, "launch": 8.0, "stun": 0.5, "bleed": 3.0, "hitstop": 0.09}))
				Sfx.play("boom", s.global_position, 0.6)
				_shake(1.2)]])
	return true


## Kirikiri Mai: 16-40 arası burgu gibi dönerek ileri atılır, yolundakini biçer; oyuncu çağırdıysa da yapay zekâda da aynı
func _drill(dmg: float) -> void:
	if not s.mounted and s.tgt != null and is_instance_valid(s.tgt):
		var v: Vector3 = s.tgt.global_position - s.global_position
		s.facing = atan2(-v.x, -v.z)
	_fx_follow("kirikiri", 28.0)
	Sfx.play("wind", s.global_position, 1.2)
	var hit: Array = []
	var last := [0.0]
	create_tween().tween_method(func(x: float):
		var dt: float = (x - float(last[0])) * 26.0 / FPS
		last[0] = x
		if s.dead or x < 0.07:
			return
		var p: Vector3 = s.global_position + s.face_dir() * 17.0 * dt
		p.y = Game.jutsu_floor_at(p).y
		s.global_position = p
		hit.append_array(Combat.hit_sphere(s, p + s.face_dir() * 0.6 * _k + Vector3.UP * 0.8, 1.5 * _k, _info(dmg * 1.5, {"knock": 9.0, "launch": 5.0, "element": "fuuton", "bleed": 3.0}), hit)), 0.0, 1.0, 26.0 / FPS)


## Kuyruk ucundaki mavi alev: ucu izler, hep yukarı yanar
func _tail_flame(bone: String) -> void:
	var n := _fx("kuyruk")
	if n == null:
		return
	var sk: Skeleton3D = s.parts["root"].find_children("*", "Skeleton3D", true, false)[0]
	var b := sk.find_bone(bone)
	n.create_tween().tween_method(func(_x: float):
		if is_instance_valid(sk):
			n.global_position = sk.global_transform * (sk.get_bone_global_pose(b) * Vector3(0.0, 1.5, 0.0)), 0.0, 1.0, 40.0 / FPS)


## Alev direkleri [yana, öne, yarıçap, kare] (efekt modelinden); orta direk hedefin durduğu yere getirilir
const PILLARS := [[0.0, 11.0, 2.0, 0], [-4.6, 14.5, 1.7, 3], [4.8, 15.5, 1.8, 5], [-1.2, 20.0, 2.1, 8], [-8.0, 21.0, 1.6, 11], [6.6, 22.5, 1.9, 13], [1.6, 28.0, 2.2, 17]]


func _pillars(dmg: float) -> void:
	var fx := _fx("alev")
	if fx == null:
		return
	var org: Vector3 = s.global_position
	var dir: Vector3 = s.face_dir()
	if s.tgt != null and is_instance_valid(s.tgt):
		var v: Vector3 = (s.tgt.global_position - org) * Vector3(1, 0, 1)
		if v.normalized().dot(dir) > 0.5:
			dir = v.normalized()
		org += dir * clampf(v.length() - 20.0 * _k, -9.0 * _k, 16.0 * _k)
	org.y = Game.jutsu_floor_at(org + dir * 20.0 * _k).y
	var b := Basis(Vector3.UP, atan2(-dir.x, -dir.z)).scaled(Vector3.ONE * _k)
	fx.global_transform = Transform3D(b, org + Vector3.UP * 0.05)
	for p in PILLARS:
		var at: Vector3 = org + b * Vector3(float(p[0]), 0.0, -float(p[1]))
		for j in 4:
			get_tree().create_timer((6.0 + float(p[3]) + j * 9.0) / FPS).timeout.connect(func():
				if not s.dead:
					Combat.hit_sphere(s, at + Vector3.UP * 1.5 * _k, (float(p[2]) + 0.8) * _k, _info(dmg * (0.7 if j == 0 else 0.25), {"knock": 0.0, "launch": 4.0 if j == 0 else 0.0, "kind": "heavy" if j == 0 else "light", "element": "katon", "burn": 3.0})))
	Sfx.play("fire", org + dir * 20.0 * _k, 0.6)


## Yakalanan küçük hedefler kemiğin ucunu izler (çatalın arası, köpeğin ağzı); dev gövdeler kaldırılamaz, yalnız bağlanır
func _grip(who: Array, bone: String, tip: Vector3, frames: float) -> void:
	var sk: Skeleton3D = s.parts["root"].find_children("*", "Skeleton3D", true, false)[0]
	var b := sk.find_bone(bone)
	var ids: Array = []
	for f in who:
		if is_instance_valid(f) and f.has_method("apply_status") and not f.is_dead():
			f.apply_status("bind", frames / FPS + 0.05)
			if float(f.height) < s.height * 0.7 and float(f.height) < 4.0:
				ids.append(f.get_instance_id())
	create_tween().tween_method(func(_x: float):
		if s.dead or busy == "":
			return
		var p: Vector3 = sk.global_transform * (sk.get_bone_global_pose(b) * tip)
		for id in ids:
			var f = instance_from_id(id)
			if f != null and not f.is_dead():
				f.velocity = Vector3.ZERO
				f.global_position = Vector3(p.x, maxf(p.y - float(f.height) * 0.5, Game.jutsu_floor_at(p).y), p.z), 0.0, 1.0, frames / FPS)


## Isırıp tutma: 13. karede dişler kapanır, 18-44 arası silkeler, 46'da bırakır
func _bite(far: float, r: float, dmg: float, lift: String) -> void:
	var at := func() -> Vector3: return _org() + s.face_dir() * far * _k + Vector3.UP * minf(1.0, r * _k)
	var ev := [[1, func(): _slide(far * _k, 12.0)], [13, func():
		_fx("isir")
		var c: Array = Combat.hit_sphere(s, at.call(), maxf(0.7, r * _k), _info(dmg * 0.6, {"knock": 0.0, "bleed": 2.0, "hitstop": 0.05}))
		if lift != "":
			_grip(c, lift, Vector3.ZERO, 33.0)
		else:
			for f in c:
				if is_instance_valid(f) and f.has_method("apply_status"):
					f.apply_status("bind", 33.0 / FPS)
		Sfx.play("bite", s.global_position, 0.6 if s.height > 4.0 else 1.3)]]
	for q in [22, 30, 38]:
		ev.append([q, func(): Combat.hit_sphere(s, at.call() + (Vector3.UP * 2.5 * _k if lift != "" else Vector3.ZERO), maxf(0.9, r * _k), _info(dmg * 0.25, {"knock": 0.0, "kind": "light"}))])
	_play("sk_isir", ev)


## Doton: Tsuiga no Jutsu: toprağa dalar, hedefin dibinden ısırarak fırlar ve dişlerini bırakmaz. Sürü hedefin çevresine dağılır
func _burrow(clip: String, f: String, far: float, dmg: float) -> void:
	var at := func() -> Vector3: return _org() + s.face_dir() * far * _k + Vector3.UP * minf(1.0, s.height * 0.5)
	var r := maxf(0.9, s.height * 0.45)
	var ev := [[4, func():
		_fx(f + "_dalis")
		Sfx.play("earth", s.global_position, 0.6 if s.height > 4.0 else 1.2, 0.7)], [22, func(): _set_under(true)], [27, func(): _under_ring(far * _k)], [36, func(): _fx(f)], [38, func(): _set_under(false)], [40, func():
		for e in Combat.hit_sphere(s, at.call(), r, _info(dmg * 0.8, {"knock": 0.0, "element": "doton", "bleed": 2.0, "hitstop": 0.06})):
			if is_instance_valid(e) and e.has_method("apply_status"):
				e.apply_status("bind", 36.0 / FPS)
		Sfx.play("bite", s.global_position, 0.6 if s.height > 4.0 else 1.2)
		if s.height > 4.0:
			_shake(1.0)]]
	for q in [58, 66, 74]:
		ev.append([q, func(): Combat.hit_sphere(s, at.call(), r, _info(dmg * 0.2, {"knock": 0.0, "kind": "light"}))])
	_play(clip, ev)


func _under_ring(far: float) -> void:
	if s.tgt == null or not is_instance_valid(s.tgt) or s.tgt.is_dead():
		return
	var t: Vector3 = s.tgt.global_position
	var v: Vector3 = (t - s.global_position) * Vector3(1, 0, 1)
	if v.length() > 60.0:
		return
	var a: float = atan2(-v.x, -v.z) if _who < 0 else _who * TAU / 6.0
	s.facing = a
	var to: Vector3 = t - s.face_dir() * (far + float(s.tgt.radius if "radius" in s.tgt else 0.3) * 0.5)
	to.y = Game.jutsu_floor_at(to).y
	s.global_position = to
	s.velocity = Vector3.ZERO


## Kedama Bunshin: tüylerinden altı kopya; hedefe koşup ısırır, bir darbelik ömürleri var
func _pug_copies(dmg: float) -> void:
	var t = s.tgt
	var id: int = t.get_instance_id() if t != null and is_instance_valid(t) else 0
	for i in 6:
		var q: Vector2 = [Vector2(0.85, -0.45), Vector2(-0.85, -0.45), Vector2(1.15, 0.45), Vector2(-1.15, 0.45), Vector2(0.45, -1.15), Vector2(-0.45, -1.15)][i]
		var b: Dictionary = LazyFx.g("SummonModels").build("dog_small", s.height, 1.0)
		var n: Node3D = b["root"]
		var pl: AnimationPlayer = b["bl_ap"]
		get_tree().current_scene.add_child(n)
		n.global_transform = Transform3D(Basis(Vector3.UP, s.facing), s.global_position + Basis(Vector3.UP, s.facing) * Vector3(q.x, 0, q.y) * _k)
		var from: Vector3 = n.global_position
		var sid := s.get_instance_id()
		pl.play("run")
		pl.speed_scale = 3.0
		var tw := n.create_tween()
		tw.tween_method(func(x: float):
			var g = instance_from_id(id) if id != 0 else null
			if g == null:
				return
			var to: Vector3 = g.global_position + Vector3(cos(i * TAU / 6.0), 0, sin(i * TAU / 6.0)) * 0.75
			n.global_position = from.lerp(to, x)
			n.global_position.y = Game.jutsu_floor_at(n.global_position).y
			var d: Vector3 = g.global_position - n.global_position
			n.rotation.y = atan2(-d.x, -d.z), 0.0, 1.0, 0.55 + i * 0.06)
		tw.tween_callback(func():
			pl.speed_scale = 1.0
			pl.play("sk_isir", 0.1))
		tw.tween_interval(13.0 / FPS)
		tw.tween_callback(func():
			var me = instance_from_id(sid)
			if me != null and not me.dead:
				for f in Combat.hit_sphere(me, n.global_position + Vector3.UP * 0.4, 1.0, {"dmg": dmg * 0.3, "kind": "light", "knock": 0.0, "dir": -n.global_basis.z, "bleed": 1.0}):
					if is_instance_valid(f) and f.has_method("apply_status"):
						f.apply_status("slow", 1.5)
				Sfx.play("bite", n.global_position, 1.5, 0.5))
		tw.tween_interval(1.0)
		tw.tween_callback(func():
			Sfx.play("poof", n.global_position, 1.4, 0.5)
			n.queue_free())


## Darbe çarpanı: kabuğuna kapanan kaplumbağa az hasar alır
var guard := 1.0


## Ağızdan çıkan efekt: kökü ağız kemiğinin o karedeki yerindedir
func _fx_mouth(f: String) -> Node3D:
	var fx := _fx(f)
	if fx != null:
		var sk: Skeleton3D = (s.parts["root"] as Node).find_children("*", "Skeleton3D", true, false)[0]
		fx.global_position = sk.global_transform * sk.get_bone_global_pose(sk.find_bone("mouth")).origin
	return fx


## Yerde duran gölet: ilk değişte hasar, içinde kaldıkça durum verir (kare: efektin kendi kareleri)
func _puddle(fx: Node3D, far: float, r: float, from: float, to: float, dmg: float, st: String) -> void:
	var at := _fx_at(fx, far)
	var hit: Array = []
	for i in 6:
		get_tree().create_timer(lerpf(from, to, i / 5.0) / FPS).timeout.connect(func():
			if s.dead:
				return
			if i == 0:
				hit.append_array(Combat.hit_sphere(s, at, r * maxf(1.0, _u), _info(dmg, {"knock": 0.0, "kind": "light"})))
			for f in get_tree().get_nodes_in_group("fighters"):
				if Combat.hostile(s, f) and not f.is_dead() and f.has_method("apply_status") and float(f.height) < 4.0 and absf(f.global_position.y - at.y) < 2.0 \
						and Vector2(f.global_position.x - at.x, f.global_position.z - at.z).length() < r * maxf(1.0, _u):
					f.apply_status("slow", 1.0)
					if st == "oil" or not f in hit or i == 0:
						f.apply_status(st, 6.0 if st == "oil" else 1.2)
						hit.append(f))


func _spin(dmg: float) -> void:
	_fx_follow("donus", 42.0)
	Sfx.play("whoosh", s.global_position, 0.8)
	var last := [0.0, 0.0]
	create_tween().tween_method(func(x: float):
		var dt: float = (x - float(last[0])) * 38.0 / FPS
		last[0] = x
		if s.dead:
			return
		if s.tgt != null and is_instance_valid(s.tgt):
			var v: Vector3 = s.tgt.global_position - s.global_position
			s.facing = rotate_toward(s.facing, atan2(-v.x, -v.z), dt * 2.5)
		var p: Vector3 = s.global_position + s.face_dir() * 11.0 * dt
		p.y = Game.jutsu_floor_at(p).y
		s.global_position = p
		last[1] = float(last[1]) + dt
		if float(last[1]) >= 0.22:
			last[1] = 0.0
			Combat.hit_sphere(s, p + Vector3.UP * 0.5, 1.3 * _k, _info(dmg * 0.45, {"knock": 7.0, "launch": 2.0})), 0.0, 1.0, 38.0 / FPS)


func _front_of_owner() -> void:
	var o: Node3D = s.owner_f
	if not is_instance_valid(o):
		return
	var e = Combat.nearest_enemy(o, 14.0)
	var d: Vector3 = (e.global_position - o.global_position) * Vector3(1, 0, 1) if e != null else o.face_dir()
	d = d.normalized()
	var from: Vector3 = s.global_position
	var to: Vector3 = o.global_position + d * 1.5 * _k
	to.y = Game.jutsu_floor_at(to).y
	create_tween().tween_method(func(x: float):
		if not s.dead:
			s.facing = lerp_angle(s.facing, atan2(-d.x, -d.z), 0.3)
			s.global_position = from.lerp(to, x), 0.0, 1.0, 13.0 / FPS)


func _mud(fx, dmg: float, knock: float) -> void:
	var at := _fx_at(fx if is_instance_valid(fx) else null, 18.5)
	for f in Combat.hit_sphere(s, at, 5.0 * _k, _info(dmg, {"knock": knock, "element": "doton", "kind": "heavy" if knock > 0.0 else "light"})):
		if is_instance_valid(f) and f.has_method("apply_status"):
			f.apply_status("slow", 2.5)
	if knock > 0.0:
		Sfx.play("earth", at, 0.6)
		_shake(0.6)


## Baku'nun nefesi: koninin içindekiler ağza sürüklenir, yaklaştıkça hızlanır; dev gövdeler ağırdır
func _inhale(frames: float) -> void:
	var last := [0.0]
	create_tween().tween_method(func(x: float):
		var dt: float = (x - float(last[0])) * frames / FPS
		last[0] = x
		if s.dead:
			return
		var d: Vector3 = s.face_dir()
		var m: Vector3 = s.global_position + d * 7.0 * _k
		for f in get_tree().get_nodes_in_group("fighters"):
			if not Combat.hostile(s, f) or f.is_dead():
				continue
			var v: Vector3 = (f.global_position - m) * Vector3(1, 0, 1)
			var l := v.length()
			if l > 30.0 * _k or l < 1.5 or absf(f.global_position.y - s.global_position.y) > s.height or (v.dot(d) < l * 0.9 and l > 5.0 * _k):
				continue
			var p: Vector3 = f.global_position - v / l * minf(l - 1.0, lerpf(17.0, 6.0, l / (30.0 * _k)) * (0.35 if float(f.height) > s.height * 0.7 else 1.0) * dt)
			p.y = maxf(p.y, Game.jutsu_floor_at(p).y)
			f.global_position = p, 0.0, 1.0, frames / FPS)


func _swarm_on(t: Node3D, dmg: float) -> void:
	var fx := _fx("suru")
	if fx == null:
		return
	if t.has_method("apply_status"):
		t.apply_status("stun", 2.2)
	Sfx.play("genjutsu", t.global_position, 1.1)
	var id := t.get_instance_id()
	var big := maxf(1.0, float(t.height) / 1.8)
	fx.scale = Vector3.ONE * big
	fx.create_tween().tween_method(func(_x: float):
		var g = instance_from_id(id)
		if g == null or g.is_dead():
			fx.visible = false
		else:
			fx.global_position = g.global_position, 0.0, 1.0, 48.0 / FPS)
	for i in 3:
		get_tree().create_timer(0.4 + i * 0.45).timeout.connect(func():
			var g = instance_from_id(id)
			if g != null and not s.dead and not g.is_dead():
				g.take_hit(_info(dmg * 0.5, {"knock": 0.0, "kind": "light", "attacker": s})))


## Küçük kuş hedefin yüzüne uçar (önünde, baş hizasında asılı kalır)
func _to_face(frames: float) -> void:
	var from: Vector3 = s.global_position
	create_tween().tween_method(func(x: float):
		if s.dead or s.tgt == null or not is_instance_valid(s.tgt):
			return
		var v: Vector3 = s.tgt.global_position - from
		v.y = 0.0
		if v.length() > 0.3:
			s.facing = atan2(-v.x, -v.z)
		s.global_position = from.lerp(s.tgt.global_position - s.face_dir() * 0.7 + Vector3.UP * maxf(0.6, float(s.tgt.height) - 0.5), x), 0.0, 1.0, frames / FPS)


## Hedefin üstünde duran şahin gözü: hedefle gider, hep bakana dönüktür
func _eye_over(f: Node3D) -> void:
	var n := _fx("isaret")
	if n == null:
		return
	_hold(n, 40.0, 3.0)
	var up: float = float(f.height) + 1.5   # adının ve okun üstünde
	var id := f.get_instance_id()   # hedef silinirse yakalanmış nesne hatası basmasın
	n.create_tween().tween_method(func(_x: float):
		var c := n.get_viewport().get_camera_3d()
		var g = instance_from_id(id)
		if g == null or g.is_dead():
			n.visible = false
		elif c != null:
			var at: Vector3 = g.global_position + Vector3.UP * up
			var b := Basis.looking_at(at - c.global_position, Vector3.UP)
			n.global_transform = Transform3D(b, at - b.y * 2.2), 0.0, 1.0, 84.0 / FPS + 3.0)


var _web: Node3D


## Efektin "far" metre önündeki yeri (efekt hedefe göre uzatılmış / döndürülmüş olabilir)
func _fx_at(fx: Node3D, far: float) -> Vector3:
	var at: Vector3 = fx.global_transform * Vector3(0.0, 0.0, -far) if fx != null and is_instance_valid(fx) else s.global_position + s.face_dir() * far * _k
	at.y = Game.jutsu_floor_at(at).y + 1.0
	return at


## Ağın altında kalanlar: hasar + yapışma. Dev hedefi ağ tutamaz
func _caught(fx: Node3D, far: float, r: float, dmg: float, hold: float) -> bool:
	var any := false
	for f in Combat.hit_sphere(s, _fx_at(fx, far), r * _k, _info(dmg, {"knock": 0.0, "kind": "light"})):
		if is_instance_valid(f) and f.has_method("apply_status") and float(f.height) < 4.5 * _k:
			f.apply_status("bind", hold)
			any = true
	return any


## Efekti bir karede dondurur (tutulan sürece durur), sonra kaldığı yerden biter
func _hold(fx: Node3D, frame: float, sec: float) -> void:
	if fx == null:
		return
	var fa: AnimationPlayer = fx.find_children("*", "AnimationPlayer", true, false)[0]
	fx.get_tree().create_timer(maxf(0.0, frame / FPS - fa.current_animation_position)).timeout.connect(func():
		if not is_instance_valid(fa):
			return
		fa.pause()
		fa.get_tree().create_timer(sec).timeout.connect(func():
			if is_instance_valid(fa):
				fa.play()))


func _brood(fx: Node3D, dmg: float) -> void:
	for f in Combat.hit_sphere(s, _fx_at(fx, 9.0), 5.0 * _k, _info(dmg, {"knock": 0.0, "kind": "light", "poison": 2.0})):
		if is_instance_valid(f) and f.has_method("apply_status"):
			f.apply_status("slow", 1.5)


func _cocoon(dmg: float) -> void:
	var v = null
	for f in Combat.hit_sphere(s, s.global_position + s.face_dir() * 5.2 * _k + Vector3.UP, 1.8 * _k, _info(dmg * 0.3, {"knock": 0.0, "kind": "light"})):
		if v == null and is_instance_valid(f) and f.has_method("apply_status") and float(f.height) < 2.6 * _k and not f.is_dead():
			v = f
	if v == null:
		return   # kaçtı: boşa ip sarmaz
	v.apply_status("bind", 72.0 / FPS)
	var fx := _fx("koza")
	if fx != null:
		fx.global_position += (v.global_position - fx.global_transform * Vector3(0.0, 0.0, -5.2)) * Vector3(1, 0, 1)
	Sfx.play("whoosh", s.global_position, 1.4)
	get_tree().create_timer(48.0 / FPS).timeout.connect(func():   # koza kapanınca sıkar
		if not s.dead and is_instance_valid(v) and not v.is_dead():
			v.take_hit(_info(dmg * 1.1, {"knock": 0.0, "poison": 3.0, "attacker": s})))


## Yenilince ipe dönüşüp dağılır (kanon: Kyodaigumo); dağılma hareketi olmayan hayvan duman olur
func burst_out() -> bool:
	if not _d["fx"].has("olum_ag"):
		return false
	_fx("olum_ag")
	return true


var _shed_hp := INF


## Teknik uzaklığına süzülür: hazırlık boyunca hedefi izler (üstüne koşan düşman boşa düşürmesin), sonra yeri sabitlenir: o andan
## sonra kaçılabilir. Hız sınırlı; dönüş de yavaş.
func _slide(want: float, frames: float) -> void:
	var tw := create_tween()
	var last := [0.0]
	tw.tween_method(func(x: float):
		var dt: float = (x - float(last[0])) * frames / FPS
		last[0] = x
		if s.dead or s.tgt == null or not is_instance_valid(s.tgt):
			return
		var v: Vector3 = s.tgt.global_position - s.global_position
		v.y = 0.0
		if v.length() < 1.0:
			return
		s.facing = rotate_toward(s.facing, atan2(-v.x, -v.z), dt * 1.8)
		var sk := maxf(_u, 0.35)
		var p: Vector3 = s.global_position + s.face_dir() * clampf(v.length() - want, -24.0 * dt * sk, 18.0 * dt * sk)
		p.y = Game.jutsu_floor_at(p).y if not s.def.get("fly", false) else move_toward(p.y, Game.jutsu_floor_at(p).y, dt * 8.0)
		s.global_position = p, 0.0, 1.0, frames / FPS)


func _coil(dmg: float, grab: bool, far := 16.0, r := 6.0) -> void:
	var at: Vector3 = s.global_position + s.face_dir() * far * _u
	at.y = Game.jutsu_floor_at(at).y + minf(2.0, r * _u * 0.8)
	for f in Combat.hit_sphere(s, at, r * _u, _info(dmg, {"knock": 0.0, "kind": "light" if grab else "heavy"})):
		if grab and is_instance_valid(f) and f.has_method("apply_status"):
			f.apply_status("bind", 1.2)   # 72. karede çözülür
	if not grab:
		Sfx.play("earth", at, 0.5)
		_shake(0.7)


func _burst(dmg: float) -> void:
	Combat.hit_zone(s, s.global_position, Vector3.ZERO, 11.0 * _u, 180.0, s.height, _info(dmg, {"knock": 9.0, "launch": 15.0, "element": "doton", "stun": 0.5}))
	Sfx.play("boom", s.global_position, 0.5)
	_shake(1.2)


## Efekti hedefe çevirir, uzaklığa göre uzatır / kısaltır (len: efektin kendi menzili)
func _aim(fx: Node3D, len: float, lo: float, hi: float) -> Node3D:
	if fx == null or s.tgt == null or not is_instance_valid(s.tgt):
		return fx
	var l: Vector3 = fx.global_transform.affine_inverse() * (s.tgt.global_position as Vector3)
	if l.z > -len * 0.1:
		return fx   # hedef arkada kaldı: baktığı yöne atar
	var a := clampf(Vector2(0, -1).angle_to(Vector2(l.x, l.z)), -0.6, 0.6)
	fx.global_transform.basis = fx.global_transform.basis.rotated(Vector3.UP, -a) * Basis.from_scale(Vector3(1.0, 1.0, clampf(Vector2(l.x, l.z).length() / len, lo, hi)))
	return fx


var _teppo_fx: Node3D


func _teppo(dmg: float) -> void:
	if _teppo_fx == null or not is_instance_valid(_teppo_fx):
		return
	var xf := _teppo_fx.global_transform
	var dir := -xf.basis.z.normalized()
	Sfx.play("water", s.global_position, 0.7)
	var hit: Array = []   # aynı top aynı kişiye bir kez
	for i in 5:
		var at: Vector3 = xf * Vector3(0.0, 0.0, -10.0 - 8.0 * i)
		get_tree().create_timer((1.0 + 7.0 * i / 4.0) / FPS).timeout.connect(func():
			if s.dead:
				return
			var last: bool = i == 4
			at.y = Game.jutsu_floor_at(at).y + (1.5 if last else lerpf(8.0, 3.0, i / 4.0) * _k)
			hit.append_array(Combat.hit_sphere(s, at, (6.0 if last else 3.5) * _k, _info(dmg * 0.45, {"knock": 13.0, "launch": 4.0, "element": "suiton", "dir": dir}), hit))
			if last:
				Sfx.play("water", at, 0.5)
				_shake(0.5))


func _oil(at: Vector3, dmg: float) -> void:
	at.y = Game.jutsu_floor_at(at).y
	for i in 10:   # göl ~2.6 sn yerde: ilk değişte hasar, içinde kaldıkça yağ ve yavaşlama
		get_tree().create_timer((8.0 + 7.0 * i) / FPS).timeout.connect(func():
			if s.dead:
				return
			if i == 0:
				Combat.hit_sphere(s, at + Vector3.UP, 11.0 * _k, _info(dmg * 0.5, {"knock": 5.0}))
			for f in get_tree().get_nodes_in_group("fighters"):
				if Combat.hostile(s, f) and not f.is_dead() and f.has_method("apply_status") and absf(f.global_position.y - at.y) < 3.0 and Vector2(f.global_position.x - at.x, f.global_position.z - at.z).length() < 11.0 * _k:
					f.apply_status("slow", 1.5)
					f.apply_status("oil", 8.0))


## Sıçrayış: havadayken hedefin durduğu yere süzülür (yer sıçradığı anda seçilir: inişe ~1 sn var, kaçılabilir)
func _leap() -> void:
	if s.tgt == null or not is_instance_valid(s.tgt) or s.tgt.is_dead():
		return
	var v: Vector3 = s.tgt.global_position - s.global_position
	v.y = 0.0
	var from := s.global_position
	var to := from + v.limit_length(60.0 * _k)
	to.y = Game.jutsu_floor_at(to).y
	var tw := create_tween()
	tw.tween_method(func(x: float):
		if not s.dead:
			s.global_position = from.lerp(to, x), 0.0, 1.0, 32.0 / FPS)


func _drum(dmg: float, stun: float, knock: float) -> void:
	Combat.hit_zone(s, s.global_position, s.face_dir(), 40.0 * _k, 55.0, s.height, _info(dmg, {"knock": knock, "launch": 5.0 if knock > 10.0 else 0.0, "stun": stun}))
	Sfx.play("boom", s.global_position, 0.45)
	_shake(0.6 if knock < 10.0 else 1.1)


func _rain(dmg: float) -> void:
	var fx := _fx("tas_yagmuru")
	if fx == null:
		return
	Sfx.play("earth", s.global_position, 0.7)
	# nişan: hedefe en yakın düşecek levha tam hedefin durduğu yere gelsin (demet biraz döner / açılır); taş havadayken kaçılabilir
	if s.tgt != null and is_instance_valid(s.tgt):
		var l: Vector3 = fx.global_transform.affine_inverse() * (s.tgt.global_position as Vector3)
		var t2 := Vector2(l.x, l.z)
		var best := INF
		var bs := Vector2.ZERO
		for st in STONES:
			var q := Vector2(st[1], st[2])
			if q.distance_to(t2) < best:
				best = q.distance_to(t2)
				bs = q
		if best < 14.0:
			var sc := clampf(t2.length() / bs.length(), 0.8, 1.25)
			fx.global_transform.basis = fx.global_transform.basis.rotated(Vector3.UP, -bs.angle_to(t2)).scaled(Vector3(sc, 1.0, sc))
	var xf := fx.global_transform
	var last := {}   # aynı hedefe üst üste düşen taşlar tek seferde eritmesin: kişi başına en çok 3 taş
	for st in STONES:
		var at: Vector3 = xf * Vector3(st[1], 0.0, st[2])
		get_tree().create_timer(float(st[0]) / FPS).timeout.connect(func():
			if s.dead:
				return
			at.y = Game.jutsu_floor_at(at).y
			var full: Array = last.keys().filter(func(x): return int(last[x]) >= 3)
			for h in Combat.hit_sphere(s, at + Vector3.UP, 3.6 * _k, _info(dmg * 0.45, {"knock": 5.0, "launch": 3.0, "element": "doton", "stun": 0.3}), full):
				last[h] = int(last.get(h, 0)) + 1
			Sfx.play("earth", at, randf_range(0.8, 1.2), 0.6))


## Toprağın altındayken hedefin altına gelir; son 0.4 sn yeri sabittir (yer çatlarken kaçılabilir)
func _under_target() -> void:
	if s.tgt == null or not is_instance_valid(s.tgt) or s.tgt.is_dead():
		return
	var to: Vector3 = s.tgt.global_position
	var v := to - s.global_position
	v.y = 0.0
	to = s.global_position + v.limit_length(60.0 * _k)
	to.y = Game.jutsu_floor_at(to).y
	s.global_position = to
	s.velocity = Vector3.ZERO
	Sfx.play("earth", to, 0.8)
	_shake(0.4)


func _set_under(on: bool) -> void:
	if under == on:
		return
	under = on
	s.collision_layer = 0 if on else 4
	for e in s._solids:
		if is_instance_valid(e[1]):
			(e[1] as CollisionObject3D).collision_layer = 0 if on else 1


## Tekniğin kendi modeli (glb): hayvanın ayak ucunda, baktığı yöne oynar, bitince silinir
func _fx(f: String, from := 0.0) -> Node3D:
	var ps := load(_fx_path(f)) as PackedScene
	if ps == null:
		return null
	var n: Node3D = ps.instantiate()
	get_tree().current_scene.add_child(n)
	n.global_transform = Transform3D(Basis(Vector3.UP, s.facing).scaled(Vector3.ONE * (_u if _d.has("fxd") else _k)), s.global_position + Vector3.UP * 0.05)
	var fa: AnimationPlayer = n.find_children("*", "AnimationPlayer", true, false)[0]
	fa.play(f)
	if from > 0.0:
		fa.seek(from / FPS, true)
	if FADE.has(f):
		_fade(n, float(FADE[f][0]), float(FADE[f][1]))
	fa.animation_finished.connect(func(_a): n.queue_free())
	return n


func _shake(a: float) -> void:
	if Game.world != null and Game.player != null and s.global_position.distance_to(Game.player.global_position) < 70.0:
		Game.world.env.add_shake(a)


## Zehir sisi bitince efekt dosyasında silikleşme yok (glb saydamlığı canlandıramaz): [başlangıç, bitiş] karesi
const FADE := {"dokugiri": [78, 108], "pusu": [88, 109]}


static func _fade(n: Node3D, a: float, b: float) -> void:
	n.get_tree().create_timer(a / FPS).timeout.connect(func():
		if not is_instance_valid(n):
			return
		var ms: Array = []
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			for i in (mi as MeshInstance3D).mesh.get_surface_count():
				var m = mi.get_active_material(i)
				if m is BaseMaterial3D:
					m = m.duplicate()
					if m.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
						m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
					mi.set_surface_override_material(i, m)
					ms.append([m, m.albedo_color.a])
		n.create_tween().tween_method(func(x: float):
			for e in ms:
				e[0].albedo_color.a = float(e[1]) * x, 1.0, 0.0, (b - a) / FPS))


func solid() -> bool:
	return bool(_d.get("solid", true))


## Vuruşun yere göre başlangıcı: uçan hayvan havada dururken de yerdekine vurur
func _org() -> Vector3:
	var p: Vector3 = s.global_position
	if s.def.get("fly", false):
		p.y = Game.jutsu_floor_at(p).y
	return p


func _friends(r: float, at: Vector3) -> Array:
	return get_tree().get_nodes_in_group("fighters").filter(func(f):
		return is_instance_valid(f) and f != s and not f.is_dead() and "team" in f and f.team == s.team and "max_hp" in f and not Combat.hostile(s, f) \
			and not (f is Summon and String(f.def.get("model", "")) == "slug_frag") and f.global_position.distance_to(at) < r)


func _hurt_friends(r: float, at: Vector3, under_frac := 0.85) -> Array:
	var l := _friends(r, at).filter(func(f): return float(f.hp) < float(f.max_hp) * under_frac)
	l.sort_custom(func(a, b): return float(a.hp) / float(a.max_hp) < float(b.hp) / float(b.max_hp))
	return l


## Katsuyu: kime ne gerekiyor? Boş: yaralı yok (saldırı tekniğine geçer)
func care() -> String:
	if not _d.has("care"):
		return ""
	var o = s.owner_f
	var c0 := String(_d["care"][0])
	if c0 in ["ning_kalkan", "gen_siper", "karga_dagil"]:
		if not is_instance_valid(o):
			return ""
		var low: bool = float(o.hp) < float(o.max_hp) * (0.6 if c0 == "ning_kalkan" else 0.4)
		if c0 == "karga_dagil":
			return c0 if low and Time.get_ticks_msec() > int(o.get_meta("karga_kac", 0)) and Combat.nearest_enemy(o, 6.0) != null else ""
		if low and _art != c0 and o.global_position.distance_to(s.global_position) < (12.0 if c0 == "ning_kalkan" else 18.0 * _k) and Combat.nearest_enemy(o, 9.0 if c0 == "ning_kalkan" else 20.0) != null:
			return c0
		return "ning_siper" if c0 == "ning_kalkan" and _art != "ning_siper" and s.hp < s.max_hp * 0.5 and Combat.nearest_enemy(s, 4.0) != null else ""
	if "aoda_koru" in _d["care"]:
		return "aoda_koru" if not s.mounted and _art != "aoda_koru" and is_instance_valid(o) and float(o.hp) < float(o.max_hp) * 0.5 \
			and o.global_position.distance_to(s.global_position) < 40.0 and Combat.nearest_enemy(o, 11.0) != null else ""
	if "koruma" in _d["care"] and not s.mounted and _art != "koruma" and is_instance_valid(o) and float(o.hp) < float(o.max_hp) * 0.5 \
			and o.global_position.distance_to(s.global_position) < 30.0 and Combat.nearest_enemy(o, 9.0) != null:
		return "koruma"
	var near: int = _hurt_friends(11.0 * _u + 1.0, s.global_position).size()
	var far: int = _hurt_friends(60.0, s.global_position, 0.75).size()
	if "bolunme" in _d["care"] and not s.mounted and far > near:
		return "bolunme"
	if near > 0:
		return "sifa"
	return ""


func _give(f: Node3D, frac: float) -> void:
	f.hp = minf(float(f.max_hp), float(f.hp) + float(f.max_hp) * frac)


func _net() -> void:
	for f in _hurt_friends(11.0 * _u + 1.0, s.global_position, 1.0):
		_give(f, 0.04)


## Çağıran, kapanan gövdenin altında kalsın diye hazırlık boyunca ona göre yerini alır
func _cover_move(far := 6.5, frames := 22.0) -> void:
	var o: Node3D = s.owner_f
	if not is_instance_valid(o):
		return
	create_tween().tween_method(func(x: float):
		if s.dead or not is_instance_valid(o):
			return
		var v: Vector3 = o.global_position - s.global_position
		v.y = 0.0
		if v.length() > 0.3:
			s.facing = lerp_angle(s.facing, atan2(-v.x, -v.z), 0.25)
		var to: Vector3 = o.global_position - s.face_dir() * far * _u
		to.y = Game.jutsu_floor_at(to).y
		s.global_position = s.global_position.move_toward(to, 0.6 + 0.9 * x), 0.0, 1.0, frames / FPS)


func _ward(f: Node3D, dur: float, ad := "Katsuyu Kabai", ne := "Katsuyu üstüne kapandı: darbeler ona iner", arm := 0.0) -> void:
	if f is Player:
		Buffs.add("katsuyu_koruma", dur, {"armor": arm, "_name": ad, "_desc": ne})
	elif f.has_method("add_buff"):
		f.add_buff("katsuyu_koruma", dur, {"armor": arm})


func _acid_pool(at: Vector3, dmg: float) -> void:
	at.y = Game.jutsu_floor_at(at).y
	for i in 5:   # kol 9. karede iner, göl 60'a dek kalır
		get_tree().create_timer((9.0 + 12.0 * i) / FPS).timeout.connect(func():
			if s.dead:
				return
			for f in Combat.hit_sphere(s, at + Vector3.UP * 0.6, maxf(1.6, 6.0 * _u), _info(dmg * (1.0 if i == 0 else 0.25), {"knock": 3.0 if i == 0 else 0.0, "kind": "heavy" if i == 0 else "light", "poison": 1.0, "element": "suiton"})):
				if is_instance_valid(f) and f.has_method("apply_status"):
					f.apply_status("slow", 2.5)
			if i == 0:
				Sfx.play("water", at, 0.5))


## Daibunretsu: dökülen parçalardan biri her yaralı dostun yanında belirip üstüne yapışır (en çok 5 kişi; konuşan yalnız ana gövde)
func _send_parts() -> void:
	if not is_instance_valid(s.owner_f):
		return
	for f in _hurt_friends(60.0, s.global_position, 0.95).slice(0, 5):
		var q := Summon.new()
		q.contract = s.contract
		q.tier = 0
		q.def = Contracts.DEFS["sümüklü"]["tiers"][0]
		q.owner_f = s.owner_f
		q.team = s.team
		get_tree().current_scene.add_child(q)
		q.life = 12.0
		var p: Vector3 = f.global_position + (s.global_position - f.global_position).normalized() * 1.6
		p.y = Game.jutsu_floor_at(p).y
		q.global_position = p
		q.bl.cling(f)


var _cling0 := Vector3.ZERO


## Parça yaralıya sıçrar, omzuna yapışır ve iyileştirir (saniyede canın %2,5'i)
func cling(f: Node3D) -> void:
	_host = f
	busy = ""
	_cling0 = s.global_position
	var v: Vector3 = f.global_position - s.global_position
	s.facing = atan2(-v.x, -v.z)
	s.collision_layer = 0
	ap.speed_scale = 1.0
	_play("sk_yapisma", [[30, func():
		var fx := _fx("yapisma")
		if fx != null:
			fx.reparent(s)
			fx.position = Vector3.ZERO
			fx.scale = Vector3.ONE * _k * 0.45]])


## Tek başına çağrılan parça önce çağırana yapışır; o iyiyse 12 m içindeki yaralıya geçer
func seek_host() -> void:
	if busy == "" and _host == null and is_instance_valid(s.owner_f):
		cling(s.owner_f)


func ride_host() -> bool:
	if _host == null:
		return false
	if not is_instance_valid(_host) or _host.is_dead():
		_host = null
		s.collision_layer = 4
		(s.parts["root"] as Node3D).scale = Vector3.ONE
		return false
	var fr: float = ap.current_animation_position * FPS if busy == "sk_yapisma" else 1e6
	var d: Vector3 = _host.face_dir() if _host.has_method("face_dir") else Vector3.FORWARD
	var at: Vector3 = _host.global_position + Vector3.UP * float(_host.height) * 0.8 + d.cross(Vector3.UP) * 0.2 - d * 0.1
	var x := clampf((fr - 14.0) / 16.0, 0.0, 1.0)
	s.global_position = _cling0.lerp(at, x) + Vector3.UP * sin(x * PI) * 0.5
	(s.parts["root"] as Node3D).scale = Vector3.ONE * lerpf(1.0, 0.45, x)   # omza sığacak boya büzülür
	s.velocity = Vector3.ZERO
	if x >= 1.0:
		s.facing = atan2(-d.x, -d.z)
		_give(_host, 0.025 * get_physics_process_delta_time())
		if _host == s.owner_f and busy == "" and float(_host.hp) >= float(_host.max_hp):
			var l := _hurt_friends(12.0, s.global_position)
			if not l.is_empty():
				cling(l[0])
	return true


## Hedefi ağzına alır: küçük olan içeride kalır (görünmez, hareketsiz, sindirilir), sonra tükürülür. Dev / boss yutulmaz, ısırılır.
func _swallow(at: Vector3, r: float, dmg: float, hold: float) -> void:
	at.y = Game.jutsu_floor_at(at).y + minf(1.5, r * 0.6)
	for f in Combat.hit_sphere(s, at, maxf(1.5, r), _info(dmg * 0.5, {"knock": 0.0})):
		if not is_instance_valid(f) or f.is_dead() or not f.has_method("apply_status"):
			continue
		if float(f.height) > s.height * 0.75 or (f.get("arch") is Dictionary and bool((f.arch as Dictionary).get("boss", false))):
			f.take_hit(_info(dmg * 0.5, {"knock": 10.0, "attacker": s, "bleed": 2.0}))
			continue
		f.apply_status("bind", hold / FPS)
		f.visible = false
		s.tree_exiting.connect(func():
			if is_instance_valid(f):
				f.visible = true)
		get_tree().create_timer(hold / FPS).timeout.connect(func():
			if is_instance_valid(f) and not f.visible:
				f.visible = true
				if is_instance_valid(s) and not s.dead and not f.is_dead():
					f.take_hit(_info(dmg * 0.6, {"knock": 12.0, "launch": 6.0, "poison": 2.0, "attacker": s})))


func _mouth_at() -> Vector3:
	return s.global_position + s.face_dir() * 8.0 * _k


func _mist(at: Vector3, dir: Vector3, r: float, deg: float, dmg: float) -> void:
	for f in Combat.hit_zone(s, at, dir, r, deg, s.height * 1.4, _info(dmg, {"knock": 0.0, "kind": "light", "poison": 2.0})):
		if is_instance_valid(f) and f.has_method("apply_status"):
			f.apply_status("slow", 2.0)


## Püskürtme bittikten sonra bulut olduğu yerde ~1.5 sn daha zehirler
func _late_mist(dmg: float) -> void:
	get_tree().create_timer(31.0 / FPS).timeout.connect(func():
		if s.dead:
			return
		var at := _mouth_at()
		var d: Vector3 = s.face_dir()
		for i in 2:
			get_tree().create_timer((70.0 + 15.0 * i) / FPS).timeout.connect(func():
				if not s.dead:
					_mist(at, d, 24.0 * _k, 25.0, dmg * 0.3)))


## Atılan taş: 24 karede menziline varır
func _throw(xf: Transform3D, dmg: float) -> void:
	var hit: Array = []
	for i in 6:
		get_tree().create_timer(24.0 * (i + 1) / 6.0 / FPS).timeout.connect(func():
			if s.dead or not hit.is_empty():
				return
			var at: Vector3 = xf * Vector3(0, 0, -9.0 * (i + 1) / 6.0)
			at.y = Game.jutsu_floor_at(at).y + 1.0
			hit.append_array(Combat.hit_sphere(s, at, 0.9, _info(dmg * 1.1, {"knock": 6.0, "stun": 0.4, "element": "doton"}))))


## Havadan hedefe: kökü hedefin "back" metre önüne taşır (yer, sıçradığı anda seçilir)
## Aoda'nın hücumu: baktığı yöne düz akar (başta hedefe döner), yolundaki herkese bir kez vurur; efekt gövdeyle gider
func _charge(dmg: float, frames: float) -> void:
	if not s.mounted and s.tgt != null and is_instance_valid(s.tgt):
		var v: Vector3 = s.tgt.global_position - s.global_position
		s.facing = atan2(-v.x, -v.z)
	_fx_follow("hucum", frames)
	Sfx.play("earth", s.global_position, 0.8)
	var hit: Array = []
	var last := [0.0]
	create_tween().tween_method(func(x: float):
		var dt: float = (x - float(last[0])) * frames / FPS
		last[0] = x
		if s.dead:
			return
		var p: Vector3 = s.global_position + s.face_dir() * 30.0 * _k * dt
		p.y = Game.jutsu_floor_at(p).y
		s.global_position = p
		var at: Vector3 = p + s.face_dir() * 7.0 * _k + Vector3.UP * 1.5
		hit.append_array(Combat.hit_sphere(s, at, 4.2 * _k, _info(dmg, {"knock": 18.0, "launch": 6.0, "hitstop": 0.05}), hit)), 0.0, 1.0, frames / FPS)


## Aoda'nın sıçrayışı: kafasının yere değeceği yeri döndürür. Klipte kafa 38. karede iner (ölçüldü); o an kök yolun 0.331'inde, ağız kökün 34 m önünde
func _spring() -> Vector3:
	var from: Vector3 = s.global_position
	var d: float = 52.0 * _k
	if s.tgt != null and is_instance_valid(s.tgt):
		var v: Vector3 = s.tgt.global_position - from
		v.y = 0.0
		if not s.mounted:
			s.facing = atan2(-v.x, -v.z)
		d = v.length()
	var go: float = clampf((d - 34.0 * _k) / 0.331, 4.0 * _k, 64.0 * _k)
	var to: Vector3 = from + s.face_dir() * go
	to.y = Game.jutsu_floor_at(to).y
	create_tween().tween_method(func(x: float):
		if not s.dead:
			s.global_position = from.lerp(to, x * x * (3.0 - 2.0 * x)), 0.0, 1.0, 52.0 / FPS)
	var at: Vector3 = from + s.face_dir() * (go * 0.331 + 34.0 * _k)
	at.y = Game.jutsu_floor_at(at).y
	return at


func _leap_to(back: float, frames: float) -> void:
	var from: Vector3 = s.global_position
	var v: Vector3 = s.face_dir() * 18.0 * _k
	if s.tgt != null and is_instance_valid(s.tgt):
		v = s.tgt.global_position - from
	v.y = 0.0
	if v.length() > 0.5 and not s.mounted:
		s.facing = atan2(-v.x, -v.z)
	var to: Vector3 = from + v.limit_length(60.0 * _k) - v.normalized() * back * _k
	to.y = Game.jutsu_floor_at(to).y
	create_tween().tween_method(func(x: float):
		if not s.dead:
			s.global_position = from.lerp(to, x), 0.0, 1.0, frames / FPS)


## Hayvanla birlikte giden efekt (dalışın kanat izleri); yere vurunca orada kalır
func _fx_follow(f: String, frames: float) -> void:
	var fx := _fx(f)
	if fx == null:
		return
	create_tween().tween_method(func(_x: float):
		if is_instance_valid(fx) and not s.dead:
			fx.global_transform = Transform3D(Basis(Vector3.UP, s.facing).scaled(Vector3.ONE * _k), s.global_position + Vector3.UP * 0.05), 0.0, 1.0, frames / FPS)


var _catch_cd := 0


## Garuda (kanon: köprüden düşen Sasuke'yi sırtıyla yakalar): yüksekten düşen çağıranın altına süzülüp onu sırtına alır
func catch_owner() -> bool:
	var o = s.owner_f
	if busy != "" or s.mounted or not (o is Player) or not _d["fx"].has("kurtar") or Time.get_ticks_msec() < _catch_cd:
		return false
	if o.velocity.y > -20.0 or o.is_on_floor() or o.global_position.distance_to(s.global_position) > 150.0 or o.global_position.y - Game.jutsu_floor_at(o.global_position).y < 14.0:
		return false
	_catch_cd = Time.get_ticks_msec() + 8000
	Combat.popup_text(o.global_position + Vector3.UP * 2.0, ("Garuda" if s.height > 6.0 else "Kazamaru") + "!", Color(1.0, 0.9, 0.7))
	var from: Vector3 = s.global_position
	ap.speed_scale = 1.0
	_play("sk_kurtar", [[34, func():
		if is_instance_valid(o) and not s.mounted and not s.dead:
			s._mount(o)]])
	ap.seek(8.0 / FPS, true)
	_fx_follow("kurtar", 26.0)
	create_tween().tween_method(func(x: float):
		if s.dead or s.mounted or not is_instance_valid(o):
			return
		var to: Vector3 = o.global_position - Vector3.UP * float(_d.get("back", 6.5)) * _k
		to.y = maxf(to.y, Game.jutsu_floor_at(to).y + 1.0)
		var v: Vector3 = to - s.global_position
		v.y = 0.0
		if v.length() > 2.0:
			s.facing = atan2(-v.x, -v.z)
		s.global_position = from.lerp(to, x * x * (3.0 - 2.0 * x)), 0.0, 1.0, 26.0 / FPS)
	return true


## Enma sopaya dönüşür (kanon): gövde 17-24. karelerde sopaya toplanır
func to_staff() -> void:
	ap.speed_scale = 1.0
	_play("sk_donusum", [[14, func(): _fx("donusum")]])


## Çağrı nesnesi olmadan (bir jutsunun içinde) aynı efekti oynatır
static func spawn_fx(pj, dir: String, f: String, xf: Transform3D) -> Node3D:
	var n: Node3D = (load(DIR + dir + "/fx_" + f + ".glb") as PackedScene).instantiate()
	pj.scene_add(n, xf.origin)
	n.global_transform = xf.translated(Vector3.UP * 0.05)
	var fa: AnimationPlayer = n.find_children("*", "AnimationPlayer", true, false)[0]
	fa.play(f)
	if FADE.has(f):
		_fade(n, float(FADE[f][0]), float(FADE[f][1]))
	fa.animation_finished.connect(func(_a): n.queue_free())
	return n
