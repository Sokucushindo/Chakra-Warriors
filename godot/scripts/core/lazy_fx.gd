class_name LazyFx
extends RefCounted
## Efekt betikleri (scripts/combat/fx) açılışta ana blokla derlenmez, ilk kullanımda yüklenir.
## Neden: hepsi birlikte derlenince ayrıştırma belleği ~2 GB tepe yapıyordu; Android bellek ayırıcısı bunu
## kaldıramayıp oyunu açılışta çökertiyordu. Efekt dışındaki betikler bu sınıflara yalnız LazyFx.g("Ad") ile erişir
## (_tmp/memt/lazify.py yeni efekt sınıflarını buraya ekler ve doğrudan başvuruları çevirir).

const PATHS := {
	"AcademyFX": "res://scripts/combat/fx/academy_fx.gd",
	"AcademyGrounds": "res://scripts/world/academy_grounds.gd",
	"AkijugoFXA": "res://scripts/combat/fx/akijugo_fx_a.gd",
	"AnimeTree": "res://scripts/world/anime_tree.gd",
	"ArcaneFX": "res://scripts/combat/fx/arcane_fx.gd",
	"Awareness": "res://scripts/combat/awareness.gd",
	"Limbs": "res://scripts/combat/limbs.gd",
	"BijuuArtsB": "res://scripts/combat/bijuu_arts_b.gd",
	"StyleArts": "res://scripts/combat/style_arts.gd",
	"AssetLib": "res://scripts/world/asset_lib.gd",
	"BackItemsExt": "res://scripts/actors/back_items_ext.gd",
	"BakutonFXA": "res://scripts/combat/fx/bakuton_fx_a.gd",
	"BakutonFXB": "res://scripts/combat/fx/bakuton_fx_b.gd",
	"BakutonLib": "res://scripts/combat/fx/lib/bakuton_lib.gd",
	"BeastChomei": "res://scripts/actors/beast_chomei.gd",
	"BeastFX": "res://scripts/combat/fx/beast_fx.gd",
	"BeastGyuki": "res://scripts/actors/beast_gyuki.gd",
	"BeastIsobu": "res://scripts/actors/beast_isobu.gd",
	"BeastJubi": "res://scripts/actors/beast_jubi.gd",
	"BeastKokuo": "res://scripts/actors/beast_kokuo.gd",
	"BeastKurama": "res://scripts/actors/beast_kurama.gd",
	"BeastMatatabi": "res://scripts/actors/beast_matatabi.gd",
	"BeastModels": "res://scripts/actors/beast_models.gd",
	"BeastSaiken": "res://scripts/actors/beast_saiken.gd",
	"BeastShukaku": "res://scripts/actors/beast_shukaku.gd",
	"BeastSonGoku": "res://scripts/actors/beast_son_goku.gd",
	"BeastSurf": "res://scripts/actors/beast_surf.gd",
	"BeastSus": "res://scripts/combat/beast_susanoo.gd",
	"KongoFX": "res://scripts/combat/fx/kongo_fx.gd",
	"HealChannel": "res://scripts/combat/heal_channel.gd",
	"ModeEruptFX": "res://scripts/combat/fx/mode_erupt_fx.gd",
	"BijuChomeiFX": "res://scripts/combat/fx/biju_chomei_fx.gd",
	"BijuGyukiFX": "res://scripts/combat/fx/biju_gyuki_fx.gd",
	"BijuIsobuFX": "res://scripts/combat/fx/biju_isobu_fx.gd",
	"BijuJubiFX": "res://scripts/combat/fx/biju_jubi_fx.gd",
	"BijuKokuoFX": "res://scripts/combat/fx/biju_kokuo_fx.gd",
	"BijuKuramaFX": "res://scripts/combat/fx/biju_kurama_fx.gd",
	"BijuMatatabiFX": "res://scripts/combat/fx/biju_matatabi_fx.gd",
	"BijuSaikenFX": "res://scripts/combat/fx/biju_saiken_fx.gd",
	"BijuShukakuFX": "res://scripts/combat/fx/biju_shukaku_fx.gd",
	"BijuSonGokuFX": "res://scripts/combat/fx/biju_songoku_fx.gd",
	"BijudamaFX": "res://scripts/combat/bijudama_fx.gd",
	"BijuuArts": "res://scripts/combat/bijuu_arts.gd",
	"BossStyles": "res://scripts/actors/boss_styles.gd",
	"BuildFeatures": "res://scripts/world/build_features.gd",
	"BuildKonoha": "res://scripts/world/build_konoha.gd",
	"BuildVillageStory": "res://scripts/world/build_village_story.gd",
	"CampKit": "res://scripts/world/camp_kit.gd",
	"Canal": "res://scripts/world/canal.gd",
	"CanonRules": "res://scripts/combat/canon_rules.gd",
	"CatNPC": "res://scripts/actors/cat.gd",
	"CityDecor": "res://scripts/world/city_decor.gd",
	"CityInfill": "res://scripts/world/city_infill.gd",
	"CityLandscape": "res://scripts/world/city_landscape.gd",
	"Clan3FXA": "res://scripts/combat/fx/clan3_fx_a.gd",
	"Clan4FXA": "res://scripts/combat/fx/clan4_fx_a.gd",
	"Clan5FXA": "res://scripts/combat/fx/clan5_fx_a.gd",
	"ClanFX": "res://scripts/combat/fx/clan_fx.gd",
	"ClanJutsu": "res://scripts/combat/clan_jutsu.gd",
	"ClanMech": "res://scripts/core/clan_mech.gd",
	"ClayArt": "res://scripts/combat/clay_art.gd",
	"ContractRealms": "res://scripts/world/contract_realms.gd",
	"Contracts": "res://scripts/core/contracts.gd",
	"Crime": "res://scripts/core/crime.gd",
	"DarkFX": "res://scripts/combat/fx/dark_fx.gd",
	"DojutsuFXA": "res://scripts/combat/fx/dojutsu_fx_a.gd",
	"DojutsuFXB": "res://scripts/combat/fx/dojutsu_fx_b.gd",
	"DojutsuFXC": "res://scripts/combat/fx/dojutsu_fx_c.gd",
	"DojutsuFXD": "res://scripts/combat/fx/dojutsu_fx_d.gd",
	"DojutsuLib": "res://scripts/combat/fx/lib/dojutsu_lib.gd",
	"Doki": "res://scripts/actors/doki.gd",
	"DoorKit": "res://scripts/world/door_kit.gd",
	"DotonFXA": "res://scripts/combat/fx/doton_fx_a.gd",
	"DotonFXB": "res://scripts/combat/fx/doton_fx_b.gd",
	"DotonFXC": "res://scripts/combat/fx/doton_fx_c.gd",
	"DotonFXD": "res://scripts/combat/fx/doton_fx_d.gd",
	"DotonLib": "res://scripts/combat/fx/lib/doton_lib.gd",
	"EatAnim": "res://scripts/actors/eat_anim.gd",
	"EdoWarrior": "res://scripts/actors/edo_warrior.gd",
	"ElementFX": "res://scripts/combat/fx/element_fx.gd",
	"Elements": "res://scripts/combat/elements.gd",
	"EnemyArts": "res://scripts/actors/enemy_arts.gd",
	"EnemyJin": "res://scripts/actors/enemy_jin.gd",
	"ExamUI": "res://scripts/ui/exam_ui.gd",
	"FaceItemsExt": "res://scripts/actors/face_items_ext.gd",
	"FightingStyles": "res://scripts/combat/fighting_styles.gd",
	"FinalFX0": "res://scripts/combat/fx/final_fx_0.gd",
	"FinalFX1": "res://scripts/combat/fx/final_fx_1.gd",
	"FinalFX2": "res://scripts/combat/fx/final_fx_2.gd",
	"FinalFX3": "res://scripts/combat/fx/final_fx_3.gd",
	"FireArt": "res://scripts/combat/fire_art.gd",
	"FlowFX": "res://scripts/combat/fx/flow_fx.gd",
	"FriendPlots": "res://scripts/core/friend_plots.gd",
	"Friends": "res://scripts/core/friends.gd",
	"FuinjutsuFXA": "res://scripts/combat/fx/fuinjutsu_fx_a.gd",
	"FuinjutsuFXB": "res://scripts/combat/fx/fuinjutsu_fx_b.gd",
	"FutonFXA": "res://scripts/combat/fx/futon_fx_a.gd",
	"FutonFXB": "res://scripts/combat/fx/futon_fx_b.gd",
	"FutonFXC": "res://scripts/combat/fx/futon_fx_c.gd",
	"FutonFXD": "res://scripts/combat/fx/futon_fx_d.gd",
	"FutonFXE": "res://scripts/combat/fx/futon_fx_e.gd",
	"FutonLib": "res://scripts/combat/fx/lib/futon_lib.gd",
	"FuttonFXA": "res://scripts/combat/fx/futton_fx_a.gd",
	"FuttonLib": "res://scripts/combat/fx/lib/futton_lib.gd",
	"GamaMise": "res://scripts/actors/gama_mise.gd",
	"Gear": "res://scripts/core/gear.gd",
	"GedoWalker": "res://scripts/actors/gedo_walker.gd",
	"GeninSquad": "res://scripts/core/squad.gd",
	"GenjutsuFXA": "res://scripts/combat/fx/genjutsu_fx_a.gd",
	"GiantSteps": "res://scripts/world/giant_steps.gd",
	"Graveyard": "res://scripts/world/graveyard.gd",
	"GroundFX": "res://scripts/combat/ground_fx.gd",
	"GroundMarks": "res://scripts/world/ground_marks.gd",
	"GunbaiAnim": "res://scripts/combat/gunbai_anim.gd",
	"HidenFXA": "res://scripts/combat/fx/hiden_fx_a.gd",
	"HokageMonument": "res://scripts/world/hokage_monument.gd",
	"HyotonFXA": "res://scripts/combat/fx/hyoton_fx_a.gd",
	"HyotonLib": "res://scripts/combat/fx/lib/hyoton_lib.gd",
	"IceArt": "res://scripts/combat/ice_art.gd",
	"Icons": "res://scripts/ui/icons.gd",
	"InuzukaModels": "res://scripts/actors/inuzuka_models.gd",
	"JitonFXA": "res://scripts/combat/fx/jiton_fx_a.gd",
	"JitonFXS": "res://scripts/combat/fx/jiton_fx_s.gd",
	"JitonLib": "res://scripts/combat/fx/lib/jiton_lib.gd",
	"Journal": "res://scripts/core/journal.gd",
	"JournalUI": "res://scripts/ui/journal_ui.gd",
	"JuinForms": "res://scripts/combat/juin_forms.gd",
	"JutsuEngine": "res://scripts/combat/jutsu_engine.gd",
	"KageArts": "res://scripts/actors/kage_arts.gd",
	"KageAttire": "res://scripts/actors/kage_attire.gd",
	"KageDesk": "res://scripts/ui/kage_desk.gd",
	"KageHall": "res://scripts/world/kage_hall.gd",
	"KakuzuArt": "res://scripts/combat/kakuzu_art.gd",
	"KamishiroFXA": "res://scripts/combat/fx/kamishiro_fx_a.gd",
	"Kanzeon": "res://scripts/actors/kanzeon.gd",
	"KatonFXA": "res://scripts/combat/fx/katon_fx_a.gd",
	"KatonFXOni": "res://scripts/combat/fx/katon_fx_oni.gd",
	"KatonFXB": "res://scripts/combat/fx/katon_fx_b.gd",
	"KatonFXC": "res://scripts/combat/fx/katon_fx_c.gd",
	"KatonFXF": "res://scripts/combat/fx/katon_fx_f.gd",
	"KatonLib": "res://scripts/combat/fx/lib/katon_lib.gd",
	"KekkeiFXA": "res://scripts/combat/fx/kekkei_fx_a.gd",
	"KensumFXA": "res://scripts/combat/fx/kensum_fx_a.gd",
	"KetsuryuFX": "res://scripts/combat/fx/chinoike_fx_b.gd",
	"KgPaths": "res://scripts/core/kg_paths.gd",
	"KidLife": "res://scripts/core/kid_life.gd",
	"Kin": "res://scripts/core/kin.gd",
	"MealInvite": "res://scripts/core/meal_invite.gd",
	"KinDrama": "res://scripts/core/kin_drama.gd",
	"KinScene": "res://scripts/core/kin_scene.gd",
	"KinTalk": "res://scripts/core/kin_talk.gd",
	"KinginFX": "res://scripts/combat/fx/kingin_fx.gd",
	"KinjutsuFXA": "res://scripts/combat/fx/kinjutsu_fx_a.gd",
	"KokutoFX": "res://scripts/combat/fx/kokuto_fx.gd",
	"KunaiAnim": "res://scripts/combat/kunai_anim.gd",
	"KurabuFXA": "res://scripts/combat/fx/kurabu_fx_a.gd",
	"Lang": "res://scripts/core/lang.gd",
	"NotifyLog": "res://scripts/ui/notify_log.gd",
	"Legacy": "res://scripts/core/legacy.gd",
	"LightRibbon": "res://scripts/combat/light_ribbon.gd",
	"LightningFX": "res://scripts/combat/fx/lightning_fx.gd",
	"Lineage": "res://scripts/core/lineage.gd",
	"LoadingScreen": "res://scripts/ui/loading_screen.gd",
	"Loft": "res://scripts/actors/loft.gd",
	"Mastery": "res://scripts/core/mastery.gd",
	"Mindscape": "res://scripts/world/mindscape.gd",
	"MindBeast": "res://scripts/world/mind_beast.gd",
	"MissionGen": "res://scripts/core/mission_gen.gd",
	"MissionLocal": "res://scripts/core/mission_local.gd",
	"MistSwords": "res://scripts/actors/mist_swords.gd",
	"Mokujin": "res://scripts/actors/mokujin.gd",
	"Mokuryu": "res://scripts/actors/mokuryu.gd",
	"MokutonFXA": "res://scripts/combat/fx/mokuton_fx_a.gd",
	"MokutonFXB": "res://scripts/combat/fx/mokuton_fx_b.gd",
	"MokutonLib": "res://scripts/combat/fx/lib/mokuton_lib.gd",
	"MsArts": "res://scripts/combat/ms_arts.gd",
	"MudFX": "res://scripts/combat/fx/mud_fx.gd",
	"NakaFalls": "res://scripts/world/naka_falls.gd",
	"NanatoFX": "res://scripts/combat/fx/nanato_fx.gd",
	"NinjutsuFXA": "res://scripts/combat/fx/ninjutsu_fx_a.gd",
	"NinjutsuFXB": "res://scripts/combat/fx/ninjutsu_fx_b.gd",
	"NinjutsuFXC": "res://scripts/combat/fx/ninjutsu_fx_c.gd",
	"NinjutsuFXD": "res://scripts/combat/fx/ninjutsu_fx_d.gd",
	"NinjutsuFXE": "res://scripts/combat/fx/ninjutsu_fx_e.gd",
	"NinjutsuFXF": "res://scripts/combat/fx/ninjutsu_fx_f.gd",
	"NinjutsuFXG": "res://scripts/combat/fx/ninjutsu_fx_g.gd",
	"Ninken": "res://scripts/actors/ninken.gd",
	"NpcNav": "res://scripts/actors/npc_nav.gd",
	"OutfitParts": "res://scripts/actors/outfit_parts.gd",
	"Outfits": "res://scripts/actors/outfits.gd",
	"PathJutsu": "res://scripts/combat/path_jutsu.gd",
	"PathLairs": "res://scripts/world/path_lairs.gd",
	"FamilyTab": "res://scripts/ui/family_tab.gd",
	"Modes": "res://scripts/combat/modes.gd",
	"CloakLook": "res://scripts/combat/cloak_look.gd",
	"ModesTab": "res://scripts/ui/modes_tab.gd",
	"Adoption": "res://scripts/core/adoption.gd",
	"PathsTab": "res://scripts/ui/paths_tab.gd",
	"PoiBuilder": "res://scripts/world/poi_builder.gd",
	"Prof": "res://scripts/core/prof.gd",
	"Props": "res://scripts/world/props.gd",
	"RaijinAnim": "res://scripts/combat/raijin_anim.gd",
	"RaitonFXA": "res://scripts/combat/fx/raiton_fx_a.gd",
	"RaitonFXB": "res://scripts/combat/fx/raiton_fx_b.gd",
	"RaitonFXC": "res://scripts/combat/fx/raiton_fx_c.gd",
	"RaitonFXD": "res://scripts/combat/fx/raiton_fx_d.gd",
	"RaitonFXE": "res://scripts/combat/fx/raiton_fx_e.gd",
	"RaitonFXF": "res://scripts/combat/fx/raiton_fx_f.gd",
	"RaitonLib": "res://scripts/combat/fx/lib/raiton_lib.gd",
	"RanjinFXA": "res://scripts/combat/fx/ranjin_fx_a.gd",
	"RantonArt": "res://scripts/combat/ranton_art.gd",
	"RogueBonds": "res://scripts/core/rogue_bonds.gd",
	"RogueHut": "res://scripts/core/rogue_hut.gd",
	"RogueJobs": "res://scripts/core/rogue_jobs.gd",
	"RogueKin": "res://scripts/core/rogue_kin.gd",
	"SFBeastAnim": "res://scripts/actors/sf_beast_anim.gd",
	"SFModels": "res://scripts/actors/sf_models.gd",
	"SFProps": "res://scripts/actors/sf_props.gd",
	"SabakuFXA": "res://scripts/combat/fx/sabaku_fx_a.gd",
	"SandCoat": "res://scripts/combat/sand_coat.gd",
	"SchoolVisit": "res://scripts/core/school_visit.gd",
	"SecretUnits": "res://scripts/world/secret_units.gd",
	"SenjutsuFXA": "res://scripts/combat/fx/senjutsu_fx_a.gd",
	"SensorFX": "res://scripts/combat/fx/sensor_fx.gd",
	"ShakutonFXA": "res://scripts/combat/fx/shakuton_fx_a.gd",
	"ShakutonLib": "res://scripts/combat/fx/lib/shakuton_lib.gd",
	"SharkArt": "res://scripts/combat/shark_art.gd",
	"ShibukiAnim": "res://scripts/combat/shibuki_anim.gd",
	"ShinSusenju": "res://scripts/actors/shin_susenju.gd",
	"Shinigami": "res://scripts/actors/shinigami.gd",
	"ShinjuTree": "res://scripts/world/shinju_tree.gd",
	"ShotonFXA": "res://scripts/combat/fx/shoton_fx_a.gd",
	"ShotonLib": "res://scripts/combat/fx/lib/shoton_lib.gd",
	"SixPaths": "res://scripts/core/six_paths.gd",
	"EdoTensei": "res://scripts/core/edo_tensei.gd",
	"SkillTree": "res://scripts/ui/skill_tree.gd",
	"SleeveSnake": "res://scripts/combat/sleeve_snake.gd",
	"SnakeAnim": "res://scripts/actors/snake_anim.gd",
	"SpacetimeFXA": "res://scripts/combat/fx/spacetime_fx_a.gd",
	"SpecialBuildings": "res://scripts/world/special_buildings.gd",
	"SpecialSlots": "res://scripts/combat/special_slots.gd",
	"Stadium": "res://scripts/world/stadium.gd",
	"Stats": "res://scripts/core/stats.gd",
	"SteelFX": "res://scripts/combat/fx/steel_fx.gd",
	"StrikeFX": "res://scripts/combat/fx/strike_fx.gd",
	"SuitonFXA": "res://scripts/combat/fx/suiton_fx_a.gd",
	"SuitonFXB": "res://scripts/combat/fx/suiton_fx_b.gd",
	"SuitonFXC": "res://scripts/combat/fx/suiton_fx_c.gd",
	"SuitonFXD": "res://scripts/combat/fx/suiton_fx_d.gd",
	"SuitonFXE": "res://scripts/combat/fx/suiton_fx_e.gd",
	"SuitonFXF": "res://scripts/combat/fx/suiton_fx_f.gd",
	"SuitonLib": "res://scripts/combat/fx/lib/suiton_lib.gd",
	"SummonModels": "res://scripts/actors/summon_models.gd",
	"SwiftFX": "res://scripts/combat/fx/swift_fx.gd",
	"SwordTrail": "res://scripts/combat/sword_trail.gd",
	"Swordsmen": "res://scripts/core/swordsmen.gd",
	"TaijutsuFXA": "res://scripts/combat/fx/taijutsu_fx_a.gd",
	"TaijutsuFXB": "res://scripts/combat/fx/taijutsu_fx_b.gd",
	"Talk": "res://scripts/core/talk.gd",
	"TalkCam": "res://scripts/ui/talk_cam.gd",
	"TengaiFX": "res://scripts/combat/fx/tengai_fx.gd",
	"Thumbs": "res://scripts/ui/thumbs.gd",
	"TirpanAnim": "res://scripts/combat/tirpan_anim.gd",
	"TownAnimals": "res://scripts/actors/town_animals.gd",
	"VillageCamp": "res://scripts/core/village_camp.gd",
	"TrainingDummy": "res://scripts/actors/dummy.gd",
	"TsuriMaruta": "res://scripts/actors/tsuri_maruta.gd",
	"TyphoonFX": "res://scripts/combat/fx/typhoon_fx.gd",
	"UI": "res://scripts/ui/ui.gd",
	"UchihaLife": "res://scripts/core/uchiha_life.gd",
	"Updater": "res://scripts/core/updater.gd",
	"VfxSerpent": "res://scripts/combat/vfx_serpent.gd",
	"VillageBake": "res://scripts/world/village_bake.gd",
	"VillageRuin": "res://scripts/world/village_ruin.gd",
	"VillageFall": "res://scripts/core/village_fall.gd",
	"VillageRise": "res://scripts/core/village_rise.gd",
	"AkaExtract": "res://scripts/core/aka_extract.gd",
	"Furni": "res://scripts/world/furni.gd",
	"VillageSpots": "res://scripts/world/village_spots.gd",
	"VillageStyles": "res://scripts/world/village_styles.gd",
	"WaterArt": "res://scripts/combat/water_art.gd",
	"WeaponFX": "res://scripts/combat/fx/weapon_fx.gd",
	"WeaponHolders": "res://scripts/core/weapon_holders.gd",
	"WindFX": "res://scripts/combat/wind_fx.gd",
	"WorldAmbition": "res://scripts/core/world_ambition.gd",
	"WorldAssault": "res://scripts/core/world_assault.gd",
	"WorldFolk": "res://scripts/core/world_folk.gd",
	"WorldJubi": "res://scripts/core/world_jubi.gd",
	"ClanPolitics": "res://scripts/core/clan_politics.gd",
	"ClanFolk": "res://scripts/core/clan_folk.gd",
	"ClanIssues": "res://scripts/core/clan_issues.gd",
	"ClanCouncil": "res://scripts/core/clan_council.gd",
	"KageSummit": "res://scripts/core/kage_summit.gd",
	"GambleHouse": "res://scripts/world/gamble_house.gd",
	"Gamble": "res://scripts/core/gamble.gd",
	"KageGuard": "res://scripts/core/kage_guard.gd",
	"ClanTopics": "res://scripts/core/clan_topics.gd",
	"KageOffice": "res://scripts/core/kage_office.gd",
	"KageInvest": "res://scripts/core/kage_invest.gd",
	"ClanScene": "res://scripts/core/clan_scene.gd",
	"Epithet": "res://scripts/core/epithet.gd",
	"Kidnap": "res://scripts/core/kidnap.gd",
	"BijuModes": "res://scripts/combat/biju_modes.gd",
	"AkatsukiPanel": "res://scripts/ui/akatsuki_panel.gd",
	"AkaRecruit": "res://scripts/core/aka_recruit.gd",
	"KageOrders": "res://scripts/core/kage_orders.gd",
	"WarHome": "res://scripts/core/war_home.gd",
	"WarFront": "res://scripts/core/war_front.gd",
	"Capture": "res://scripts/core/capture.gd",
	"HozukiCastle": "res://scripts/world/hozuki_castle.gd",
	"TenroFX": "res://scripts/combat/fx/tenro_fx.gd",
	"TenroClanFX": "res://scripts/combat/fx/tenro_clan_fx.gd",
	"SuienFX": "res://scripts/combat/fx/suien_fx.gd",
	"OrgPanel": "res://scripts/ui/org_panel.gd",
	"BeastTransfer": "res://scripts/core/beast_transfer.gd",
	"PlayerOrg": "res://scripts/core/player_org.gd",
	"OrphanPath": "res://scripts/core/orphan_path.gd",
	"Renown": "res://scripts/core/renown.gd",
	"WorldKin": "res://scripts/core/world_kin.gd",
	"WorldNews": "res://scripts/core/world_news.gd",
	"WorldRelations": "res://scripts/core/world_relations.gd",
	"YotonFXA": "res://scripts/combat/fx/yoton_fx_a.gd",
	"YotonLib": "res://scripts/combat/fx/lib/yoton_lib.gd",
}
static var _c := {}
static var _main_id := OS.get_main_thread_id()

## Her karede çalışan / ilk dakikada kesin kullanılan sistemler: ana menüde arka çekirdeklerde HEP BİRLİKTE derlenir (2026-12-02
## ölçüm: oyun sırasında ilk çağrıda her biri 100-400 ms donduruyordu — Kage zirvesi 340, hapis 407, Akatsuki paneli 302...)
const CORE := ["ClanPolitics", "ClanFolk", "KageSummit", "KageGuard", "KageInvest", "ClanScene", "Epithet", "Kidnap", "AkatsukiPanel",
	"Capture", "AkaRecruit", "PlayerOrg", "Renown", "WorldKin", "WorldNews", "WorldAmbition", "WorldRelations", "VillageRise", "Furni",
	"KageOffice", "SecretUnits", "KageAttire", "VillageFall", "Outfits", "Props", "Loft", "AkaExtract", "BeastTransfer", "OrgPanel",
	"ClanCouncil", "ClanIssues", "ClanTopics", "WarFront", "CatNPC", "SchoolVisit", "RogueBonds", "Kin", "MealInvite", "RogueKin", "WorldFolk",
	"GiantSteps", "Adoption"]   # Adoption: her kare çağrılır, ilk karede 140 ms derleniyordu (2026-12-17 ölçüm); dev çağrı / bijū ilk adımında 80-110 ms derleniyordu
static var _core_req := false
static func warm_core() -> void:
	if _core_req or OS.has_feature("mobile") or OS.has_feature("android"):
		return
	_core_req = true
	for n in CORE:
		if PATHS.has(n) and not _c.has(n):
			ResourceLoader.load_threaded_request(PATHS[n], "", true)


static func g(n: String):
	var s = _c.get(n)
	if s == null:
		var t0 := Time.get_ticks_usec()
		var branch := "sync"
		if _core_req and ResourceLoader.load_threaded_get_status(PATHS[n]) in [ResourceLoader.THREAD_LOAD_IN_PROGRESS, ResourceLoader.THREAD_LOAD_LOADED]:
			branch = "thread_get"
			s = ResourceLoader.load_threaded_get(PATHS[n])   # arka çekirdekte derleniyor / derlendi: bitmesini bekle, yeniden derleme
		else:
			s = load(PATHS[n])
		if OS.has_environment("LZPROF") and Time.get_ticks_usec() - t0 > 5000:   # GEÇİCİ ölçüm: iki kol da
			print("LZ kare=%d %.0f ms %s %s" % [Engine.get_process_frames(), (Time.get_ticks_usec() - t0) / 1000.0, branch, n])
		if OS.get_thread_caller_id() == _main_id:   # model iş parçacıklarından ortak sözlüğe yazılmaz (motor kendi önbelleğinden verir)
			_c[n] = s
	return s

## yükleme ekranında hepsini tek tek derler (her biri ayrı: tepe küçük kalır, ilk kullanımda takılma olmaz)
static func warm(budget_ms := 8) -> bool:
	var t0 := Time.get_ticks_msec()
	for n in PATHS:
		if not _c.has(n):
			g(n)
			if Time.get_ticks_msec() - t0 > budget_ms:
				return false
	return true


## Oyun akarken arka planda derleme (yalnız PC): teknik betikleri sırayla, ayrı iş parçacığında yüklenir; savaşta bir tekniğin
## ilk kullanımındaki 0,2-0,4 sn'lik takılma kalkar. Android'de KAPALI (bellek: orada betikler yalnız gerekince yüklenir).
static var _bg_i := 0
static var _bg_cur := ""
static var _bg_keys: Array = []
static func warm_bg() -> void:
	if _bg_i < 0:
		return
	if _bg_keys.is_empty():
		if OS.has_feature("mobile") or OS.has_feature("android"):
			_bg_i = -1
			return
		_bg_keys = PATHS.keys()
	if _bg_cur != "":
		var st := ResourceLoader.load_threaded_get_status(PATHS[_bg_cur])
		if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
		if st == ResourceLoader.THREAD_LOAD_LOADED and not _c.has(_bg_cur):
			_c[_bg_cur] = ResourceLoader.load_threaded_get(PATHS[_bg_cur])
		_bg_cur = ""
	while _bg_i < _bg_keys.size() and _c.has(_bg_keys[_bg_i]):
		_bg_i += 1
	if _bg_i >= _bg_keys.size():
		_bg_i = -1
		return
	_bg_cur = _bg_keys[_bg_i]
	_bg_i += 1
	if ResourceLoader.load_threaded_request(PATHS[_bg_cur]) != OK:
		_bg_cur = ""
