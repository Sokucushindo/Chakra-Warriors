extends RefCounted
## Elle modellenmiş kıyafetler: her parça (astar, kol, pantolon, üst giysi, kuşak) o kıyafete özel kurulur.
## Beden kıyafetin altında çizilmez (iç içe geçme olmaz); ağırlıklar doğrudan kemiklere yazılır (parça kopmaz).
## +Z ön, +X karakterin solu, ölçüler bedenin gerçek ölçüsünden.
const A = preload("res://scripts/actors/set_v2_a.gd")
const SETS := ["set_shugonin"]
## Parti dosyaları: her biri DONE listesi + recipe(k, sid). Listeye giren set eski yapımın yerine geçer.
const PART_FILES := ["res://scripts/actors/set_el_a.gd", "res://scripts/actors/set_el_b.gd", "res://scripts/actors/set_el_c.gd", "res://scripts/actors/set_el_d.gd", "res://scripts/actors/set_el_e.gd", "res://scripts/actors/set_el_f.gd", "res://scripts/actors/set_el_g.gd", "res://scripts/actors/set_el_h.gd", "res://scripts/actors/set_el_i.gd", "res://scripts/actors/set_el_j.gd", "res://scripts/actors/set_el_k.gd", "res://scripts/actors/set_el_l.gd", "res://scripts/actors/set_el_m.gd", "res://scripts/actors/set_el_n.gd", "res://scripts/actors/set_el_o.gd", "res://scripts/actors/set_el_p.gd", "res://scripts/actors/set_el_q.gd", "res://scripts/actors/set_el_r.gd", "res://scripts/actors/set_el_s.gd", "res://scripts/actors/set_el_t.gd", "res://scripts/actors/set_el_u.gd", "res://scripts/actors/set_el_v.gd", "res://scripts/actors/set_el_w.gd", "res://scripts/actors/set_el_x.gd", "res://scripts/actors/set_el_y.gd", "res://scripts/actors/set_el_z.gd", "res://scripts/actors/set_el_aa.gd", "res://scripts/actors/set_el_ab.gd", "res://scripts/actors/set_el_ac.gd", "res://scripts/actors/set_el_ad.gd", "res://scripts/actors/set_el_ae.gd", "res://scripts/actors/set_el_af.gd", "res://scripts/actors/set_el_ag.gd", "res://scripts/actors/set_el_ah.gd", "res://scripts/actors/set_el_ai.gd", "res://scripts/actors/set_el_aj.gd", "res://scripts/actors/set_el_ak.gd", "res://scripts/actors/set_el_al.gd", "res://scripts/actors/set_el_am.gd", "res://scripts/actors/set_el_an.gd", "res://scripts/actors/set_el_ao.gd", "res://scripts/actors/set_el_ap.gd", "res://scripts/actors/set_el_aq.gd", "res://scripts/actors/set_el_ar.gd", "res://scripts/actors/set_el_as.gd", "res://scripts/actors/set_el_at.gd", "res://scripts/actors/set_el_au.gd", "res://scripts/actors/set_el_av.gd", "res://scripts/actors/set_el_aw.gd", "res://scripts/actors/set_el_ax.gd", "res://scripts/actors/set_el_ay.gd", "res://scripts/actors/set_el_bd.gd", "res://scripts/actors/set_el_be.gd", "res://scripts/actors/set_el_bf.gd", "res://scripts/actors/set_el_bg.gd", "res://scripts/actors/set_el_bh.gd", "res://scripts/actors/set_el_bi.gd", "res://scripts/actors/set_el_bj.gd", "res://scripts/actors/set_el_bk.gd", "res://scripts/actors/set_el_bl.gd", "res://scripts/actors/set_el_bm.gd"]
## Biten set -> parti dosyası (_tmp/kiyafet/el_sync.py yazar): oyunda parti betikleri yalnız gerekince yüklenir
const MAP := {"set_aburame": "set_el_a.gd", "set_akatsuki": "set_el_k.gd", "set_ame": "set_el_m.gd", "set_ame_jonin": "set_el_ax.gd", "set_ame_osa": "set_el_ax.gd", "set_anbu": "set_el_i.gd", "set_anbu_ame": "set_el_az.gd", "set_anbu_ame_2": "set_el_az.gd", "set_anbu_ame_3": "set_el_az.gd", "set_anbu_byakue": "set_el_t.gd", "set_anbu_iwa": "set_el_az.gd", "set_anbu_iwa_2": "set_el_az.gd", "set_anbu_iwa_3": "set_el_az.gd", "set_anbu_kaptan": "set_el_o.gd", "set_anbu_kasumi": "set_el_p.gd", "set_anbu_kiri": "set_el_az.gd", "set_anbu_kiri_2": "set_el_az.gd", "set_anbu_kiri_3": "set_el_az.gd", "set_anbu_konoha": "set_el_o.gd", "set_anbu_kumo": "set_el_az.gd", "set_anbu_kumo_2": "set_el_az.gd", "set_anbu_kumo_3": "set_el_az.gd", "set_anbu_kusa": "set_el_az.gd", "set_anbu_kusa_2": "set_el_az.gd", "set_anbu_kusa_3": "set_el_az.gd", "set_anbu_oto": "set_el_az.gd", "set_anbu_oto_2": "set_el_az.gd", "set_anbu_oto_3": "set_el_az.gd", "set_anbu_shimo": "set_el_az.gd", "set_anbu_shimo_2": "set_el_az.gd", "set_anbu_shimo_3": "set_el_az.gd", "set_anbu_suna": "set_el_az.gd", "set_anbu_suna_2": "set_el_az.gd", "set_anbu_suna_3": "set_el_az.gd", "set_anbu_taki": "set_el_az.gd", "set_anbu_taki_2": "set_el_az.gd", "set_anbu_taki_3": "set_el_az.gd", "set_anbu_tani": "set_el_az.gd", "set_anbu_tani_2": "set_el_az.gd", "set_anbu_tani_3": "set_el_az.gd", "set_anbu_wakate": "set_el_p.gd", "set_anbu_yami": "set_el_o.gd", "set_anbu_yu": "set_el_az.gd", "set_anbu_yu_2": "set_el_az.gd", "set_anbu_yu_3": "set_el_az.gd", "set_aogiri": "set_el_e.gd", "set_awa": "set_el_h.gd", "set_chinoike": "set_el_c.gd", "set_chunin": "set_el_i.gd", "set_funato": "set_el_c.gd", "set_genin": "set_el_i.gd", "set_genso": "set_el_h.gd", "set_goken": "set_el_n.gd", "set_hagoromo": "set_el_d.gd", "set_heimin_f": "set_el_ay.gd", "set_heimin_m": "set_el_ay.gd", "set_hokage": "set_el_n.gd", "set_hyakusho": "set_el_ay.gd", "set_iburi": "set_el_c.gd", "set_iryonin": "set_el_k.gd", "set_iwa_chunin": "set_el_k.gd", "set_iwa_eski": "set_el_d.gd", "set_iwa_jonin": "set_el_k.gd", "set_iwa_kunoichi": "set_el_e.gd", "set_jinmon": "set_el_b.gd", "set_joki": "set_el_l.gd", "set_jonin": "set_el_j.gd", "set_kage": "set_el_n.gd", "set_kage_no": "set_el_l.gd", "set_kaguya": "set_el_a.gd", "set_kazekage": "set_el_n.gd", "set_kazekiri": "set_el_g.gd", "set_keimu": "set_el_a.gd", "set_kenpo": "set_el_l.gd", "set_kenshi": "set_el_l.gd", "set_kiri_atki": "set_el_g.gd", "set_kiri_chunin": "set_el_j.gd", "set_kiri_jonin": "set_el_j.gd", "set_kiri_kenshi": "set_el_g.gd", "set_kiri_kunoichi": "set_el_g.gd", "set_kizoku": "set_el_ay.gd", "set_kodomo": "set_el_ay.gd", "set_konoha_eski": "set_el_d.gd", "set_kumo_chunin": "set_el_j.gd", "set_kumo_jonin": "set_el_k.gd", "set_kumo_kenshi": "set_el_e.gd", "set_kumo_kunoichi": "set_el_e.gd", "set_kumo_kyodai": "set_el_f.gd", "set_kumo_uta": "set_el_d.gd", "set_kurama": "set_el_c.gd", "set_kurenai_kenpo": "set_el_n.gd", "set_kuro_iryo": "set_el_e.gd", "set_kurosuki": "set_el_g.gd", "set_kusa": "set_el_b.gd", "set_kusa_jonin": "set_el_ax.gd", "set_kusa_osa": "set_el_ax.gd", "set_matsuri": "set_el_m.gd", "set_mizukage": "set_el_o.gd", "set_nanao": "set_el_h.gd", "set_ne": "set_el_m.gd", "set_nekomata": "set_el_h.gd", "set_nidaime_koromo": "set_el_f.gd", "set_oinin": "set_el_d.gd", "set_oto": "set_el_a.gd", "set_oto_jonin": "set_el_ax.gd", "set_oto_osa": "set_el_ax.gd", "set_oto_yonin": "set_el_a.gd", "set_raikage": "set_el_o.gd", "set_rengo": "set_el_a.gd", "set_rodosha": "set_el_ay.gd", "set_rojin": "set_el_ay.gd", "set_ronin": "set_el_m.gd", "set_samurai": "set_el_l.gd", "set_sansho": "set_el_d.gd", "set_sengoku": "set_el_l.gd", "set_sennin_shugyo": "set_el_n.gd", "set_shakunetsu": "set_el_h.gd", "set_shimo": "set_el_b.gd", "set_shimo_jonin": "set_el_ax.gd", "set_shimo_osa": "set_el_ax.gd", "set_shinobi": "set_el_i.gd", "set_shonin": "set_el_ay.gd", "set_soryo": "set_el_m.gd", "set_suna": "set_el_i.gd", "set_suna_chunin": "set_el_j.gd", "set_suna_jonin": "set_el_j.gd", "set_suna_rojo": "set_el_g.gd", "set_tabibito": "set_el_k.gd", "set_taka_kenshi": "set_el_f.gd", "set_taka_kunoichi": "set_el_f.gd", "set_taki": "set_el_b.gd", "set_taki_jonin": "set_el_ax.gd", "set_taki_osa": "set_el_ax.gd", "set_tani": "set_el_c.gd", "set_tani_jonin": "set_el_ax.gd", "set_tani_osa": "set_el_ax.gd", "set_tetsu_sho": "set_el_f.gd", "set_tsuchikage": "set_el_o.gd", "set_uchiha": "set_el_i.gd", "set_uzumaki_haha": "set_el_e.gd", "set_uzushio": "set_el_b.gd", "set_uzushio_hime": "set_el_f.gd", "set_yamanaka": "set_el_c.gd", "set_yogan": "set_el_h.gd", "set_yu": "set_el_b.gd", "set_yu_jonin": "set_el_ax.gd", "set_yu_osa": "set_el_ax.gd", "set_yuki_tabi": "set_el_m.gd", "ss_acik_ceket": "set_el_y.gd", "ss_akaeri_jaji": "set_el_bb.gd", "ss_algi": "set_el_ad.gd", "ss_alti_yol": "set_el_q.gd", "ss_altinci": "set_el_ag.gd", "ss_anbu_kapuson": "set_el_q.gd", "ss_antrenman": "set_el_at.gd", "ss_antrenman_geishun": "set_el_au.gd", "ss_ates_pelerin": "set_el_z.gd", "ss_ay_cubbe": "set_el_at.gd", "ss_bes_kalp": "set_el_ac.gd", "ss_bilge_palto": "set_el_ak.gd", "ss_bosha_koromo": "set_el_bd.gd", "ss_kegawa_koto": "set_el_be.gd", "ss_shoku_haori": "set_el_be.gd", "ss_takaeri_koto": "set_el_be.gd", "ss_momo_tofuku": "set_el_be.gd", "ss_hai_paka": "set_el_be.gd", "ss_kuro_kugutsu_ko": "set_el_be.gd", "ss_kon_kosode": "set_el_bf.gd", "ss_kanazuchi_maedare": "set_el_bf.gd", "ss_shima_haori": "set_el_bf.gd", "ss_kuro_sodenashi": "set_el_bf.gd", "ss_shiro_daikoto": "set_el_bf.gd", "ss_midori_hanten": "set_el_bg.gd", "ss_akanawa_munaate": "set_el_bg.gd", "ss_fuji_zukin": "set_el_bg.gd", "ss_naname_munaate": "set_el_bg.gd", "ss_uzu_haori": "set_el_bg.gd", "ss_kuro_akamaki": "set_el_bh.gd", "ss_kochu_paka": "set_el_bh.gd", "ss_hai_jaketto": "set_el_bh.gd", "ss_fuji_hansode": "set_el_bh.gd", "ss_sumire_koshimaki": "set_el_bh.gd", "ss_aburame_naga": "set_el_bh.gd", "ss_murasaki_tare": "set_el_bi.gd", "ss_kon_hakama": "set_el_bi.gd", "ss_ao_choshan": "set_el_bj.gd", "ss_kon_osode": "set_el_bj.gd", "ss_murasaki_kaji": "set_el_bj.gd", "ss_fuji_obi": "set_el_bj.gd", "ss_hai_kunoichi": "set_el_bj.gd", "ss_sumire_seifuku": "set_el_bk.gd", "ss_lila_kapusonlu": "set_el_bk.gd", "ss_kiiro_kegawa": "set_el_bk.gd", "ss_midori_dogubukuro": "set_el_bk.gd", "ss_kuro_udewa": "set_el_bk.gd", "ss_uchiha_tabibito": "set_el_bk.gd", "ss_cha_kunoichi": "set_el_bk.gd", "ss_midori_hirosode": "set_el_bk.gd", "ss_aka_kappa": "set_el_bk.gd", "ss_taka_kosode": "set_el_bl.gd", "ss_buhar_zirh": "set_el_w.gd", "ss_bulut_striker": "set_el_s.gd", "ss_bulut_striker_toprak": "set_el_t.gd", "ss_bulut_striker_yildiz": "set_el_t.gd", "ss_buz_kimono": "set_el_w.gd", "ss_buz_kimono2": "set_el_w.gd", "ss_delta": "set_el_u.gd", "ss_demir_dovme": "set_el_ad.gd", "ss_demir_kum": "set_el_aq.gd", "ss_denki": "set_el_u.gd", "ss_esofman": "set_el_r.gd", "ss_esofman2": "set_el_s.gd", "ss_esofman_turuncu2": "set_el_aj.gd", "ss_esofman_yirtik": "set_el_s.gd", "ss_flut": "set_el_as.gd", "ss_gelinlik": "set_el_ae.gd", "ss_genc_canavar": "set_el_af.gd", "ss_genclik": "set_el_av.gd", "ss_genclik_ayi": "set_el_av.gd", "ss_genclik_kedi": "set_el_av.gd", "ss_genclik_ruh": "set_el_av.gd", "ss_genis_yaka": "set_el_q.gd", "ss_genjutsu_sargi": "set_el_ae.gd", "ss_gezegen": "set_el_u.gd", "ss_gezgin_palto": "set_el_ap.gd", "ss_goksel_beyaz": "set_el_aa.gd", "ss_golge_genc": "set_el_ap.gd", "ss_golge_jonin": "set_el_aq.gd", "ss_gosterisli": "set_el_ar.gd", "ss_gosterisli_bahar": "set_el_ar.gd", "ss_gosterisli_hava": "set_el_ar.gd", "ss_gozluk_genc": "set_el_al.gd", "ss_gunebakan": "set_el_y.gd", "ss_gunesi": "set_el_p.gd", "ss_harika": "set_el_au.gd", "ss_harika_yildiz": "set_el_av.gd", "ss_hime_hakama": "set_el_w.gd", "ss_hyuga_maedare": "set_el_bd.gd", "ss_iblis": "set_el_aw.gd", "ss_ic_giysi": "set_el_ac.gd", "ss_indra_koromo": "set_el_bd.gd", "ss_inuzuka_ceket": "set_el_aw.gd", "ss_iryo_hemsire": "set_el_p.gd", "ss_iryo_hemsire_bahar": "set_el_p.gd", "ss_iryo_maekake": "set_el_bd.gd", "ss_iwa_genin": "set_el_x.gd", "ss_kabuk_cocuk": "set_el_ad.gd", "ss_kabuk_cubbe": "set_el_aa.gd", "ss_kabuk_okul": "set_el_ad.gd", "ss_kabuk_yirtik": "set_el_ad.gd", "ss_kader_genc": "set_el_ak.gd", "ss_kage_hoi": "set_el_bb.gd", "ss_kagit_melek": "set_el_ae.gd", "ss_kaplumbaga": "set_el_av.gd", "ss_kara_palto": "set_el_ah.gd", "ss_karga_cubbe": "set_el_aa.gd", "ss_karga_tunik": "set_el_aa.gd", "ss_kaya_paltosu": "set_el_aa.gd", "ss_kaya_striker": "set_el_al.gd", "ss_kaya_striker_kurtarici": "set_el_am.gd", "ss_kaya_striker_postaci": "set_el_am.gd", "ss_kedi": "set_el_au.gd", "ss_kedi_alev": "set_el_aw.gd", "ss_kimono_etek": "set_el_s.gd", "ss_kinrin_yoroi": "set_el_bd.gd", "ss_kiri_genin": "set_el_x.gd", "ss_kiri_seta": "set_el_bd.gd", "ss_kizil_elbise": "set_el_an.gd", "ss_kizil_fermuar": "set_el_an.gd", "ss_kizil_kayis": "set_el_ae.gd", "ss_kizil_palto": "set_el_v.gd", "ss_kizil_palto2": "set_el_v.gd", "ss_kizil_takim": "set_el_aj.gd", "ss_kizil_zirh": "set_el_ab.gd", "ss_kod": "set_el_t.gd", "ss_kok_reisi": "set_el_u.gd", "ss_konoha_genin": "set_el_x.gd", "ss_kopuk": "set_el_au.gd", "ss_kukla": "set_el_ad.gd", "ss_kukla_genc": "set_el_an.gd", "ss_kum_cocuk": "set_el_v.gd", "ss_kum_striker": "set_el_aw.gd", "ss_kum_striker_balon": "set_el_aw.gd", "ss_kum_striker_kabile": "set_el_aw.gd", "ss_kumarbaz": "set_el_au.gd", "ss_kumo_genin": "set_el_x.gd", "ss_kurbaga": "set_el_u.gd", "ss_kurbaga_bilge": "set_el_ab.gd", "ss_kurbaga_bilge2": "set_el_ab.gd", "ss_kurucu_genc": "set_el_ai.gd", "ss_kurucu_palto": "set_el_ai.gd", "ss_kutlama": "set_el_s.gd", "ss_kuyruklu_beyaz": "set_el_as.gd", "ss_lav_zirh": "set_el_am.gd", "ss_lavanta_ceket": "set_el_y.gd", "ss_makimono_tsukai": "set_el_bb.gd", "ss_maske_pelerin": "set_el_al.gd", "ss_maskeli_gaiden": "set_el_ac.gd", "ss_maskeli_genc": "set_el_ac.gd", "ss_maskeli_jonin": "set_el_ac.gd", "ss_metal_canavar": "set_el_ah.gd", "ss_mevsim": "set_el_ap.gd", "ss_midori_furisode": "set_el_bc.gd", "ss_mikoshi": "set_el_ao.gd", "ss_mor_etek": "set_el_z.gd", "ss_mor_genc": "set_el_z.gd", "ss_mor_genin": "set_el_aq.gd", "ss_mor_kemer": "set_el_y.gd", "ss_mor_uzun": "set_el_z.gd", "ss_muhoko_hotai": "set_el_bd.gd", "ss_murekkep": "set_el_z.gd", "ss_murekkep_ceket": "set_el_am.gd", "ss_naginata": "set_el_au.gd", "ss_ne_nagagi": "set_el_bd.gd", "ss_ninja_yolu_tisort": "set_el_ak.gd", "ss_okul_mor": "set_el_aq.gd", "ss_on_kuyruk": "set_el_al.gd", "ss_onluk": "set_el_af.gd", "ss_orman_zirh": "set_el_w.gd", "ss_orman_zirh_genc": "set_el_w.gd", "ss_pembe_ceket": "set_el_y.gd", "ss_pembe_genc": "set_el_am.gd", "ss_pembe_kazak": "set_el_y.gd", "ss_pembe_kunoichi": "set_el_am.gd", "ss_pembe_kunoichi2": "set_el_an.gd", "ss_pijama": "set_el_ak.gd", "ss_raiko_ei": "set_el_bd.gd", "ss_ruzgar_elbise": "set_el_as.gd", "ss_ruzgar_elbise2": "set_el_as.gd", "ss_ruzgar_genc": "set_el_at.gd", "ss_ruzgar_kimono": "set_el_as.gd", "ss_ruzgar_zirh": "set_el_as.gd", "ss_sahil": "set_el_r.gd", "ss_sahil_denizci": "set_el_r.gd", "ss_sahil_flamingo": "set_el_r.gd", "ss_sahil_gok": "set_el_r.gd", "ss_sahil_hibiskus": "set_el_r.gd", "ss_sakaci": "set_el_ak.gd", "ss_samuray_kuro": "set_el_t.gd", "ss_sango_haori": "set_el_bd.gd", "ss_sari_simsek": "set_el_ah.gd", "ss_sari_simsek_genc": "set_el_ah.gd", "ss_savas_reisi": "set_el_ag.gd", "ss_savas_reisi2": "set_el_ag.gd", "ss_savas_reisi3": "set_el_ag.gd", "ss_savas_reisi_genc": "set_el_ag.gd", "ss_seytan": "set_el_u.gd", "ss_shion_nagagi": "set_el_bc.gd", "ss_shiro_zukin": "set_el_bc.gd", "ss_sigara_jonin": "set_el_q.gd", "ss_silah_ustasi": "set_el_at.gd", "ss_simsek_kiyafet": "set_el_af.gd", "ss_sis_striker": "set_el_ah.gd", "ss_sis_striker_beyaz": "set_el_ah.gd", "ss_sis_striker_siyah": "set_el_ai.gd", "ss_siyah_ceket": "set_el_aj.gd", "ss_siyah_tulum": "set_el_t.gd", "ss_sokak": "set_el_ao.gd", "ss_son_savas": "set_el_an.gd", "ss_soylu_pelerin": "set_el_aa.gd", "ss_su_elbise": "set_el_ag.gd", "ss_su_zirh": "set_el_at.gd", "ss_suna_genin": "set_el_x.gd", "ss_tabi_manto": "set_el_bb.gd", "ss_tas_yasli": "set_el_al.gd", "ss_tatli": "set_el_ar.gd", "ss_tatli_baklava": "set_el_ar.gd", "ss_tatli_kultur": "set_el_ar.gd", "ss_tavsan_tanri": "set_el_ab.gd", "ss_tavsan_tanri2": "set_el_ab.gd", "ss_tehlike_ceket": "set_el_q.gd", "ss_tenbin_ko": "set_el_bd.gd", "ss_tsuchi_kunoichi": "set_el_bc.gd", "ss_turuncu_ceket": "set_el_aj.gd", "ss_turuncu_esofman": "set_el_ai.gd", "ss_turuncu_genc": "set_el_ak.gd", "ss_turuncu_maske": "set_el_at.gd", "ss_yaprak_striker": "set_el_af.gd", "ss_yaprak_striker_kovboy": "set_el_af.gd", "ss_yaprak_striker_matador": "set_el_af.gd", "ss_yaz": "set_el_aj.gd", "ss_yedi_kanat": "set_el_v.gd", "ss_yelpaze": "set_el_an.gd", "ss_yelpaze_b": "set_el_ao.gd", "ss_yelpaze_cocuk": "set_el_ap.gd", "ss_yelpaze_genc": "set_el_ap.gd", "ss_yelpaze_genc2": "set_el_ao.gd", "ss_yelpaze_kilic": "set_el_aq.gd", "ss_yelpaze_kolsuz": "set_el_ao.gd", "ss_yelpaze_takim": "set_el_ao.gd", "ss_yelpaze_yirtik": "set_el_ap.gd", "ss_yelpaze_zirh": "set_el_aq.gd", "ss_yemek": "set_el_s.gd", "ss_yeni_nesil": "set_el_ae.gd", "ss_yeni_nesil2": "set_el_ae.gd", "ss_yesil_canavar": "set_el_v.gd", "ss_yesil_canavar2": "set_el_v.gd", "ss_yilan_cubbe": "set_el_ab.gd", "ss_yilan_kimono": "set_el_ai.gd", "ss_yilan_sanin": "set_el_al.gd", "ss_yilan_zirh": "set_el_ai.gd", "ss_yirminci": "set_el_q.gd", "ss_yirtik_esofman": "set_el_aj.gd"}
static var _cache := {}
static var _parts := []
static var tag_disk := ""   # yeni model: kıyafetin disk kaydı (proto_body verir)
static var tag := ""   # deneme gövdesi: kıyafet o bedenden ayrı kurulur (önbellek / disk / paket kullanılmaz)


static func _pl() -> Array:
	if _parts.is_empty():
		for f in PART_FILES:
			var s = load(f)
			if s != null and s.can_instantiate():   # yarım kalan parti dosyası diğerlerini bozmasın
				_parts.append(s)
	return _parts


class El:
	var m
	var c: Dictionary
	var sk: Dictionary
	var per: int
	var N: float
	var C: float
	var H: float
	var K: float
	var F: float
	var UA: float
	var UAy: float
	var LS: float

	func _init(mm, cc: Dictionary) -> void:
		m = mm
		c = cc
		sk = m._sk
		per = int(sk["per"])
		N = m._bp("Neck").y
		C = m._bp("UpperChest").y
		H = m._bp("Hips").y
		K = m._bp("LeftLowerLeg").y
		F = m._bp("LeftFoot").y
		UA = absf(m._bp("LeftUpperArm").x)
		UAy = m._bp("LeftUpperArm").y
		LS = signf(m._bp("LeftUpperArm").x)
		_body_index()
		# boyun dibi (2026-12-12): tarifler N + 2 cm'de boynun kendi kesitini bekler (yaka oraya oturur). Yeni bedende boyun kemiği
		# omuz eğiminin 4 cm içinde: o yükseklikte kesit omuz genişliğinde çıkıyor, yakalar boynun çevresinde geniş düz tabla oluyordu
		# ("göğüste boşluk"). N, kesitin gerçekten boyuna daraldığı yüksekliğe göre düzeltilir; eski bedende değişmez.
		if c.has("rows") and c.has("V") and OS.get_environment("EL_NOLIFT") == "":
			for i in range(2, 12):
				var wy: float = M(N + i * 0.01, 0.2).x
				if wy > 0.005 and wy < 0.07:
					N += maxf(0.0, i * 0.01 - 0.02)
					break

	# ---- bedenden ağırlık aktarma (omuz / boyun / üst kol): kıyafetin bedene yakın noktası, altındaki derinin kemik ağırlığını alır.
	# Çıplak beden kol inince omuzda düzgün kıvrılıyor; yapışık kumaş da öyle kıvrılır (elle tahmin edilen ağırlıklar kol inince
	# omuzda tümsek, boyunda kalınlık, kol kökünde açılan aralık yapıyordu). Bedenden uzak bol kumaş (kimono kolu, pelerin) eski kuralla kalır.
	const BT_CELL := 0.04
	var _bt := {}          # 3B hücre -> beden köşe indisleri (yalnız omuz bölgesi)
	var _bnames := {}      # beden bağlama indisi -> kemik adı
	var _bt_y0 := 0.0
	var _bt_y1 := 0.0
	var _bt_x := 0.0
	static var NOBT := OS.get_environment("OUTFIT_BT") == ""   # DENEYSEL, varsayılan KAPALI (OUTFIT_BT=1 açar): ilk denemede belirgin iyileşme yok, kenpo yakasını yırtık gösterdi

	func _body_index() -> void:
		var V: PackedVector3Array = c["V"]
		_bt_y0 = UAy - 0.2
		_bt_y1 = N + 0.06
		_bt_x = UA + 0.2
		for i in V.size():
			var q: Vector3 = V[i]
			if q.y < _bt_y0 - 0.12 or q.y > _bt_y1 + 0.12 or absf(q.x) > _bt_x + 0.12:
				continue
			var key := Vector3i(floori(q.x / BT_CELL), floori(q.y / BT_CELL), floori(q.z / BT_CELL))
			if not _bt.has(key):
				_bt[key] = []
			_bt[key].append(i)
		var sk_r: Skin = m.body_mesh.skin if m.body_mesh else null
		if sk_r:
			for i in sk_r.get_bind_count():
				var nm := String(sk_r.get_bind_name(i))
				if nm == "":
					var bb := sk_r.get_bind_bone(i)
					nm = String(m.skel.get_bone_name(bb)) if bb >= 0 else ""
				_bnames[i] = nm

	func body_blend(list: Array, p: Vector3) -> Array:
		if NOBT or _bt.is_empty():
			return list
		# bölge: üst kolun altından boynun üstüne, omuz ekleminin biraz dışına kadar (yumuşak geçiş)
		var ry := smoothstep(_bt_y0, _bt_y0 + 0.08, p.y) * (1.0 - smoothstep(_bt_y1 - 0.04, _bt_y1, p.y))
		var rx := 1.0 - smoothstep(_bt_x - 0.08, _bt_x, absf(p.x))
		if ry * rx < 0.01:
			return list
		for e in list:
			var bn := String(e[0])
			if bn.contains("Hand") or bn.contains("Leg") or bn.contains("Foot") or bn == "Head":
				return list
		var V: PackedVector3Array = c["V"]
		var ck := Vector3i(floori(p.x / BT_CELL), floori(p.y / BT_CELL), floori(p.z / BT_CELL))
		var best := -1
		var bd := 1e9
		for dx in range(-3, 4):
			for dy in range(-3, 4):
				for dz in range(-3, 4):
					var l = _bt.get(ck + Vector3i(dx, dy, dz))
					if l == null:
						continue
					for i in l:
						var d2 := p.distance_squared_to(V[i])
						if d2 < bd:
							bd = d2
							best = i
		if best < 0:
			return list
		var t := ry * rx * (1.0 - smoothstep(0.035, 0.11, sqrt(bd)))
		if t < 0.01:
			return list
		var B: Array = sk["b"]
		var W: Array = sk["w"]
		var bw := {}
		var bb = B[best]
		var ww = W[best]
		for k in mini(per, (bb as Array).size() if bb is Array else bb.size()):
			var wv := float(ww[k])
			if wv <= 0.0:
				continue
			var nm := String(_bnames.get(int(bb[k]), ""))
			if nm != "":
				bw[nm] = float(bw.get(nm, 0.0)) + wv
		if bw.is_empty():
			return list
		var t0 := 0.0
		for e in list:
			t0 += float(e[1])
		t0 = maxf(t0, 1e-6)
		var bt := 0.0
		for nm in bw:
			bt += float(bw[nm])
		var out := []
		for e in list:
			out.append([e[0], float(e[1]) / t0 * (1.0 - t)])
		for nm in bw:
			out.append([nm, float(bw[nm]) / bt * t])
		return out

	## Bedenin o yükseklikteki ölçüsü: yarı genişlik, ön z, arka z
	func M(y: float, xl: float) -> Vector3:
		var V: PackedVector3Array = c["V"]
		var rows: Dictionary = c["rows"]
		var ry := floori(y / A.ROW)
		var w := 0.0
		var f := -9.0
		var b := 9.0
		for k in [ry - 1, ry, ry + 1]:
			var l = rows.get(k)
			if l == null:
				continue
			for i in l:
				var q: Vector3 = V[i]
				if absf(q.y - y) < 0.018 and absf(q.x) < xl:
					w = maxf(w, absf(q.x))
					f = maxf(f, q.z)
					b = minf(b, q.z)
		return Vector3(w, f, b) if w > 0.0 else Vector3(xl * 0.8, 0.1, -0.1)

	func skin(list: Array) -> void:
		# kumaş hem bacağa hem kola bağlanmaz (2026-12-11: kollar aşağıda bağlı yeni modelde kalça kumaşı kola da bağlanıp koşarken bileğe gerildi): az olan taraf atılır
		var sa := 0.0
		var sl := 0.0
		for e in list:
			var bn0 := String(e[0])
			if bn0.contains("Arm") or bn0.contains("Hand"):
				sa += float(e[1])
			elif bn0.contains("Leg") or bn0.contains("Foot"):
				sl += float(e[1])
		if sa > 0.0 and sl > 0.0:
			var drop_arm := sa < sl
			var l2 := []
			for e in list:
				var bn1 := String(e[0])
				var isa := bn1.contains("Arm") or bn1.contains("Hand")
				var isl := bn1.contains("Leg") or bn1.contains("Foot")
				if (drop_arm and isa) or (not drop_arm and isl):
					continue
				l2.append(e)
			if not l2.is_empty():
				list = l2
		var bo := PackedInt32Array()
		var we := PackedFloat32Array()
		bo.resize(per)
		we.resize(per)
		# aynı kemik birleşir, en ağır `per` kemik tutulur, toplam yalnız tutulanlardan: fazla kemik atılınca toplam 1in altında kalıp nokta yere çekiliyordu
		var acc := {}
		for e in list:
			if float(e[1]) > 0.0:
				acc[String(e[0])] = float(acc.get(String(e[0]), 0.0)) + float(e[1])
		var ks: Array = acc.keys()
		ks.sort_custom(func(a, b): return float(acc[a]) > float(acc[b]))
		if ks.size() > per:
			ks.resize(per)
		var tot := 0.0
		for bn in ks:
			tot += float(acc[bn])
		var k := 0
		for bn in ks:
			bo[k] = m._bind_index(String(bn))
			we[k] = float(acc[bn]) / maxf(tot, 1e-6)
			k += 1
		sk["ob"].append_array(bo)
		sk["ow"].append_array(we)

	## Test: OUTFIT_DBGW=1 iken her nokta bağlı olduğu kemiğe göre boyanır (yeşil gövde, kırmızı kol, sarı karışık, mavi bacak)
	static var DBGW := OS.get_environment("OUTFIT_DBGW") != ""
	static var NOARM := OS.get_environment("OUTFIT_NOARM") != ""   # test: omuz kuralları kapalı (karşılaştırma)
	static func _dbg_col(sl: Array) -> Color:
		var a := 0.0
		var l := 0.0
		var t := 0.0
		for e in sl:
			var bn := String(e[0])
			if bn.contains("Shoulder"):
				return Color(1, 1, 1)
			if bn.contains("Arm") or bn.contains("Hand"):
				a += float(e[1])
			elif bn.contains("Leg") or bn.contains("Foot"):
				l += float(e[1])
			else:
				t += float(e[1])
		var s := maxf(a + l + t, 1e-4)
		return Color(a / s, t / s, l / s)

	## Omuz köşesi kolla iner: yalnız gövdeye bağlı nokta omuz hizasında ve omuz ekleminin dışındaysa üst kola da bağlanır
	## (T duruşunda modellenen kabuğun omuz köşesi kol aşağı inince yana sivri uç / havada omuz olarak kalıyordu)
	func arm_blend(list: Array, p: Vector3) -> Array:
		var arm_i := -1
		var low_n := 0
		for i in list.size():
			var bn := String(list[i][0])
			if bn.contains("Hand") or bn.contains("Leg") or bn.contains("Foot") or bn.contains("Shoulder"):
				return list
			if bn.contains("UpperArm"):
				arm_i = i
			elif bn.contains("LowerArm"):
				low_n += 1
		if arm_i >= 0 and list.size() == 1 + low_n:   # yalnız kola bağlı kol kumaşı omuz ekleminin içine uzanıyorsa göğse de bağlanır: kol inince üst kenarı omzun üstüne kanat gibi savrulmaz
			var g := 0.75 * (1.0 - smoothstep(UA - 0.005, UA + 0.05 + 0.9 * maxf(0.0, p.y - UAy), absf(p.x))) * smoothstep(UAy - 0.06, UAy + 0.0, p.y)   # eklemin üstü ne kadar yüksekse o kadar dışarıya kadar
			if g < 0.01:
				return list
			var out1 := []
			for e in list:
				out1.append([e[0], float(e[1]) * (1.0 - g)])
			var t1 := 0.0
			for e in list:
				t1 += float(e[1])
			out1.append(["UpperChest", g * maxf(t1, 1e-4)])
			return out1
		if arm_i >= 0:   # kol kökü (göğüs + üst kol karışık): eklemin üstündeki noktalar göğse daha çok bağlanır, kol inince kumaş yukarı kanat gibi dikilmez
			var f := 0.65 * smoothstep(UAy - 0.005, UAy + 0.045, p.y) * (1.0 - smoothstep(UA - 0.005, UA + 0.05 + 0.9 * maxf(0.0, p.y - UAy), absf(p.x)))
			if f < 0.01:
				return list
			var tot0 := 0.0
			for e in list:
				tot0 += float(e[1])
			tot0 = maxf(tot0, 1e-4)
			var aw := float(list[arm_i][1]) / tot0
			var other := 0.0
			for e in list:
				if not String(e[0]).contains("Arm"):
					other += float(e[1]) / tot0
			var mv := aw * f   # kola bağlı paydan göğüs tarafına kayan miktar
			var out0 := []
			for i in list.size():
				var wv := float(list[i][1]) / tot0
				if i == arm_i:
					out0.append([list[i][0], wv - mv])
				elif other > 0.05 and not String(list[i][0]).contains("Arm"):
					out0.append([list[i][0], wv + mv * wv / other])   # diğer kemiklere kendi paylarıyla dağıtılır (küçük payı şişirmez)
				else:
					out0.append([list[i][0], wv])
			if other <= 0.05:
				out0.append(["UpperChest", mv])
			return out0
		return list

	func torso_skin(y: float) -> Array:
		var ks := [["Hips", H], ["Spine", m._bp("Spine").y], ["Chest", m._bp("Chest").y], ["UpperChest", C], ["Neck", N]]
		if y <= H:
			return [["Hips", 1.0]]
		for i in ks.size() - 1:
			if y <= float(ks[i + 1][1]):
				var t := inverse_lerp(float(ks[i][1]), float(ks[i + 1][1]), y)
				return [[ks[i][0], 1.0 - t], [ks[i + 1][0], t]]
		return [["Neck", 1.0]]

	## Etek / uzun giysi ağırlığı: belden aşağı giderek iki bacağı izler (diz ve baldır kumaşı delmez, kumaş bacakla açılır)
	func cloth_skin(p: Vector3, hem: float, leg := 0.58) -> Array:
		if p.y >= H:
			return torso_skin(p.y)
		var t := clampf((H - p.y) / maxf(0.05, H - hem), 0.0, 1.0)
		var s := smoothstep(-0.075, 0.075, p.x)
		var w := t * leg
		return [["Hips", 1.0 - w], ["LeftUpperLeg", w * s], ["RightUpperLeg", w * (1.0 - s)]]

	## Halka satırlarından yüzey. rows[j][i] = nokta; colf(i, j, nokta) -> renk; skinf(i, j, nokta) -> kemik listesi
	func grid(rows: Array, closed: bool, colf: Callable, skinf: Callable) -> void:
		var nj := rows.size()
		var ni: int = (rows[0] as Array).size()
		var base: int = (sk["ov"] as PackedVector3Array).size()
		var nr := []
		nr.resize(nj * ni)
		nr.fill(Vector3.ZERO)
		var at = func(i: int, j: int) -> Vector3: return rows[j][i % ni]
		var nq: int = ni if closed else ni - 1
		for j in nj - 1:
			for i in nq:
				var a: Vector3 = at.call(i, j)
				var fn: Vector3 = -(at.call(i + 1, j) - a).cross(at.call(i + 1, j + 1) - a)
				if fn.length_squared() < 1e-12:
					fn = -(at.call(i + 1, j + 1) - a).cross(at.call(i, j + 1) - a)
				for v in [[i, j], [(i + 1) % ni, j], [(i + 1) % ni, j + 1], [i, j + 1]]:
					nr[v[1] * ni + v[0]] += fn
		for j in nj:
			for i in ni:
				var p: Vector3 = rows[j][i]
				var sl: Array = skinf.call(i, j, p) if NOARM else arm_blend(skinf.call(i, j, p), p)
				sl = body_blend(sl, p)
				sk["ov"].append(p)
				var n0: Vector3 = nr[j * ni + i]
				sk["on"].append(n0.normalized() if n0.length_squared() > 0.0 else Vector3.UP)
				sk["oc"].append(_dbg_col(sl) if DBGW else colf.call(i, j, p))
				skin(sl)
		for j in nj - 1:
			for i in nq:
				var i2 := (i + 1) % ni
				var q0 := base + j * ni + i
				var q1 := base + j * ni + i2
				var q2 := base + (j + 1) * ni + i2
				var q3 := base + (j + 1) * ni + i
				sk["oi"].append_array(PackedInt32Array([q0, q1, q2, q0, q2, q3]))

	## Kuvvetli elips kesit noktası
	static func sup(a: float, w: float, zf: float, zb: float, n := 2.5) -> Vector2:
		var s := sin(a)
		var co := cos(a)
		var e := 2.0 / n
		var x := signf(s) * pow(absf(s), e) * w
		var z := signf(co) * pow(absf(co), e) * (zf if co > 0.0 else -zb)
		return Vector2(x, z)

	## keys: [[y, w, zf, zb], ...] yukarıdan aşağı; y'de yumuşak ara değer
	static func key_at(keys: Array, y: float) -> Array:
		var pts := keys
		if y >= float(pts[0][0]):
			return pts[0]
		for i in pts.size() - 1:
			var a: Array = pts[i]
			var b: Array = pts[i + 1]
			if y >= float(b[0]):
				var t := smoothstep(0.0, 1.0, inverse_lerp(float(a[0]), float(b[0]), y))
				return [y, lerpf(a[1], b[1], t), lerpf(a[2], b[2], t), lerpf(a[3], b[3], t)]
		return pts[pts.size() - 1]

	## Kol / bacak tüpü. path: noktalar; bones: path parçası başına kemik; prof: [[t, r], ...]; n: halka
	func tube(path: Array, bones: Array, prof: Array, col: Callable, rings := 22, seg := 14, lip := true, rf := Callable()) -> void:
		var L := 0.0
		var cum := [0.0]
		for i in path.size() - 1:
			L += (path[i + 1] - path[i]).length()
			cum.append(L)
		var rr := func(t: float) -> float:
			for i in prof.size() - 1:
				if t <= float(prof[i + 1][0]):
					return lerpf(prof[i][1], prof[i + 1][1], smoothstep(0.0, 1.0, inverse_lerp(float(prof[i][0]), float(prof[i + 1][0]), t)))
			return float(prof[prof.size() - 1][1])
		var rows := []
		var info := []
		var nr := rings + 1
		for j in nr + (2 if lip else 0):
			var t := minf(1.0, float(j) / rings)
			var s := t * L
			var k := 0
			while k < path.size() - 2 and s > float(cum[k + 1]):
				k += 1
			var seg_l := maxf(0.0001, float(cum[k + 1]) - float(cum[k]))
			var u := clampf((s - float(cum[k])) / seg_l, 0.0, 1.0)
			var ctr: Vector3 = (path[k] as Vector3).lerp(path[k + 1], u)
			var d0: Vector3 = (path[k + 1] - path[k]).normalized()
			var d1: Vector3 = d0
			if u > 0.75 and k < path.size() - 2:
				d1 = d0.lerp((path[k + 2] - path[k + 1]).normalized(), (u - 0.75) * 2.0).normalized()
			var up := -d1
			var fw: Vector3 = (Vector3.BACK - up * up.dot(Vector3.BACK)).normalized()
			var ri := up.cross(fw).normalized()
			var r: float = rr.call(t)
			if j == nr:
				r *= 0.93
			elif j == nr + 1:
				r *= 0.78
				ctr -= d1 * 0.012
			var ro := []
			for i in seg:
				var a := TAU * i / seg - PI
				var r2: float = r * (1.0 + (float(rf.call(t, a)) if rf.is_valid() else 0.0))
				ro.append(ctr + ri * sin(a) * r2 + fw * cos(a) * r2)
			rows.append(ro)
			var bl := [[bones[k], 1.0]]
			if u > 0.72 and k + 1 < bones.size():
				var b2 := smoothstep(0.72, 1.0, u) * 0.5
				bl = [[bones[k], 1.0 - b2], [bones[k + 1], b2]]
			elif u < 0.28 and k > 0:
				var b2 := (1.0 - smoothstep(0.0, 0.28, u)) * 0.5
				bl = [[bones[k], 1.0 - b2], [bones[k - 1], b2]]
			info.append(bl)
		grid(rows, true, func(i, j, _p): return col.call(float(mini(j, rings)) / rings, TAU * i / seg - PI, j > rings), func(_i, j, _p): return info[j])

	## Yüzeye kabartma şerit (kendi kemik ağırlığıyla: altındaki kumaştan ayrılmaz). skinf(nokta) -> kemik listesi
	func strip(pts: Array, outs: Array, hw: float, d: float, col: Color, closed := false, skinf := Callable()) -> void:
		var n := pts.size()
		var rows := []
		for i in n:
			var a: Vector3 = pts[(i - 1 + n) % n] if closed or i > 0 else pts[i]
			var b: Vector3 = pts[(i + 1) % n] if closed or i < n - 1 else pts[i]
			var o: Vector3 = outs[i]
			var w: Vector3 = (b - a).normalized().cross(o).normalized() * hw
			var p: Vector3 = pts[i]
			rows.append([p + w - o * 0.002, p + w * 0.86 + o * d, p - w * 0.86 + o * d, p - w - o * 0.002])
		if closed:
			rows.append(rows[0])
		var t0: Vector3 = rows[0][1]
		var fn: Vector3 = -(rows[0][2] - t0).cross(rows[1][2] - t0)
		if fn.dot(outs[0]) < 0.0:
			for ro in rows:
				ro.reverse()
		var sf: Callable = skinf if skinf.is_valid() else func(p: Vector3) -> Array: return torso_skin(p.y)
		grid(rows, false, func(_i, _j, _p): return col, func(_i, _j, p): return sf.call(p))

	## Uzvu saran sargı turu: eğik halka, ortası kabarık
	func wrap_turn(ctr: Vector3, d: Vector3, r: float, hw: float, tilt: float, col: Color, bones: Array) -> void:
		var up := -d.normalized()
		var fw: Vector3 = (Vector3.BACK - up * up.dot(Vector3.BACK)).normalized()
		var ri := up.cross(fw).normalized()
		var rows := []
		for j in 4:
			var v := float(j) / 3.0
			var off := lerpf(hw, -hw, v)
			var rr := r + 0.0055 * sin(v * PI) - 0.007 * (1.0 - sin(v * PI))   # kenarlar uzva gömülür: boşlukta halka gibi durmaz
			var ro := []
			for i in 16:
				var a := TAU * i / 16.0 - PI
				ro.append(ctr + up * (off + sin(a + 0.6) * tilt) + (ri * sin(a) + fw * cos(a)) * rr)
			rows.append(ro)
		grid(rows, true, func(_i, j, _p): return col.darkened(0.1) if j in [0, 3] else col, func(_i, _j, _p): return bones)

	## El ölçüsü (bütün eldivenlerin ortak tabanı): el modelinin kesiti el kemiğinin ekseninde DEĞİL (bedende ~2-3 cm başparmak
	## yanına kayık); eldiven kemik eksenine kurulunca bir yanda elden taşıyor, öbür yanda eli açık bırakıyordu (2026-12-07).
	## Her dilimde elin KENDİ köşelerinden merkez + açıya göre yarıçap ölçülür (başparmak köşeleri hariç: başparmak eldiveni kutuya
	## çeviriyordu). hs: el kemiğinden parmağa doğru uzaklıklar; dönüş {rows, ctr (dilim merkezleri), rad, d, w, t, hd, kn (parmak kökü)}
	## Parmak ölçüsü (tam eldiven parmak kılıfı): parmak kemiği parmak modelinin ortasından geçmiyor; kılıf kemik çizgisine
	## kurulunca parmak ucu ve bir yanı açıkta kalıyordu. Her boğumda o kemiğe bağlı beden köşelerinden merkez kayması + yarıçap,
	## uç noktası parmağın gerçek ucundan. Dönüş {pts (4 nokta), bones (3), rs (3 yarıçap)} ya da boş
	func finger_fit(sd: String, f: String) -> Dictionary:
		var segs: Array = ["Metacarpal", "Proximal", "Distal"] if f == "Thumb" else ["Proximal", "Intermediate", "Distal"]
		var pts := []
		var bones := []
		for sn in segs:
			var bn: String = sd + f + String(sn)
			if m.skel.find_bone(bn) < 0:
				return {}
			pts.append(m._bp(bn))
			bones.append(bn)
		var V: PackedVector3Array = c["V"]
		var nbody: int = int(c.get("nbody", V.size()))
		var B: Array = sk["b"]
		var W: Array = sk["w"]
		var by := []   # boğum başına köşeler
		for _i in 3:
			by.append([])
		var hd: Vector3 = m._bp(sd + "Hand")
		for i in nbody:
			if V[i].distance_squared_to(hd) > 0.04:
				continue
			var bb = B[i]
			var ww = W[i]
			var bw := 0.0
			var bn := ""
			for q in mini(per, bb.size()):
				if float(ww[q]) > bw:
					bw = float(ww[q])
					bn = String(_bnames.get(int(bb[q]), ""))
			var si := bones.find(bn)
			if si >= 0:
				by[si].append(V[i])
		var dl: Vector3 = (pts[2] as Vector3) - (pts[1] as Vector3)
		var tip: Vector3 = (pts[2] as Vector3) + dl.normalized() * clampf(dl.length() * 0.95, 0.014, 0.026)
		if (by[2] as Array).size() > 3:   # gerçek uç: uç boğumunun en uzak köşesi
			var far := 0.0
			for q: Vector3 in by[2]:
				far = maxf(far, (q - (pts[2] as Vector3)).dot(dl.normalized()))
			tip = (pts[2] as Vector3) + dl.normalized() * maxf(0.008, far + 0.0065)
		pts.append(tip)
		var offs := []
		var rs := []
		for si in 3:
			var a3: Vector3 = pts[si]
			var ab: Vector3 = (pts[si + 1] as Vector3) - a3
			var L2 := maxf(1e-6, ab.length_squared())
			var perp := []
			for q: Vector3 in by[si]:
				var tt := (q - a3).dot(ab) / L2
				if tt < 0.1 or tt > 0.9:
					continue
				perp.append(q - a3 - ab * tt)
			if perp.size() < 4:
				offs.append(Vector3.ZERO)
				rs.append(0.008)
				continue
			var mn := Vector3(9, 9, 9)
			var mx := -mn
			for p in perp:
				mn = mn.min(p)
				mx = mx.max(p)
			var oc := (mn + mx) * 0.5
			oc -= ab * (oc.dot(ab) / L2)
			var ds := []
			for p in perp:
				ds.append(((p as Vector3) - oc).length())
			ds.sort()
			offs.append(oc)
			rs.append(clampf(float(ds[ds.size() - 1]), 0.004, 0.012))
		# eklem noktaları iki komşu boğumun kaymasının ortalamasıyla kayar
		var np := []
		for i in 4:
			var o: Vector3
			if i == 0:
				o = offs[0]
			elif i == 3:
				o = offs[2]
			else:
				o = ((offs[i - 1] as Vector3) + (offs[i] as Vector3)) * 0.5
			np.append((pts[i] as Vector3) + o)
		return {"pts": np, "bones": bones, "rs": rs}

	## Parmaksız eldiven avuç kılıfı + başparmak ağzı (bilek ağzı olmadan; her eldiven yardımcısı bunu kullanır)
	func fingerless(sd: String, col: Color) -> Dictionary:
		var kn: float = knuckle_h(sd)
		var hs := [-0.014, 0.004, kn * 0.3, kn * 0.52, kn * 0.72, kn - 0.013]   # ağız eklem çıkıntısının gerisinde (üstüne denk gelince parmak bükülürken eklem derisi delip çıkıyordu)
		var hsh: Dictionary = hand_shell(sd, hs, 18, 0.0042, 0.0035)
		if hsh.is_empty():
			return {}
		grid(hsh["rows"], true, func(_i, j, _p): return col.darkened(0.3) if j >= 5 else col.lightened(0.04 * float(j == 2)), hsh["skin"])
		glove_thumb(sd, col)
		hsh["hs"] = hs
		return hsh

	## Parmaksız eldivenin başparmak ağzı: başparmak kökünü ilk boğumun yarısına kadar saran kısa kılıf (avuç kılıfıyla başparmak
	## arasındaki çentikten ten görünüyordu)
	func glove_thumb(sd: String, col: Color, upto := 0.45, extra := 0.0) -> void:
		var ff: Dictionary = finger_fit(sd, "Thumb")
		if ff.is_empty():
			return
		var pts: Array = ff["pts"]
		var a: Vector3 = pts[0]
		var b: Vector3 = pts[1]
		var c2: Vector3 = (pts[1] as Vector3).lerp(pts[2], upto)
		var r0: float = ff["rs"][0]
		var r1: float = ff["rs"][1]
		tube([a, b, c2], [String(ff["bones"][0]), String(ff["bones"][1])], [[0.0, r0 + 0.0065 + extra], [0.5, r1 + 0.0042 + extra * 0.6], [1.0, r1 + 0.003 + extra * 0.3]], func(_t, _a, ins): return col.darkened(0.3) if ins else col, 8, 10, true)

	## Parmak kökü: el kemiğinden dört parmağın ilk eklemine ortalama uzaklık (eldiven ağzı / parmak kılıfı başlangıcı)
	func knuckle_h(sd: String) -> float:
		var hd: Vector3 = m._bp(sd + "Hand")
		var d: Vector3 = (hd - m._bp(sd + "LowerArm")).normalized()
		var kc := 0
		var ksum := 0.0
		for f in ["Index", "Middle", "Ring", "Little"]:
			if m.skel.find_bone(sd + f + "Proximal") >= 0:
				ksum += (m._bp(sd + f + "Proximal") - hd).dot(d)
				kc += 1
		return ksum / kc if kc > 0 else 0.075

	func hand_shell(sd: String, hs: Array, nb := 18, pad := 0.003, end_pad := -1.0, side_pad := 0.0) -> Dictionary:
		var hd: Vector3 = m._bp(sd + "Hand")
		var el: Vector3 = m._bp(sd + "LowerArm")
		var d: Vector3 = (hd - el).normalized()
		var w := (Vector3.BACK - d * d.dot(Vector3.BACK)).normalized()
		var t := d.cross(w).normalized()
		var kn := knuckle_h(sd)
		var V: PackedVector3Array = c["V"]
		var nbody: int = int(c.get("nbody", V.size()))
		var B: Array = sk["b"]
		var W: Array = sk["w"]
		var h_lo: float = float(hs[0]) - 0.012
		var h_hi: float = float(hs[hs.size() - 1]) + 0.012
		var pts := []   # [h, x, y]
		var cand := PackedInt32Array()   # ağırlık kaynağı: eldivenin altındaki deri (başparmak dahil)
		for i in nbody:
			var rel: Vector3 = V[i] - hd
			var h := rel.dot(d)
			if h < h_lo - 0.03 or h > h_hi + 0.02:
				continue
			var x := rel.dot(w)
			var y := rel.dot(t)
			if x * x + y * y > 0.0081:
				continue
			# yalnız elin / kolun kendi derisi: kollar aşağıda bağlı yeni modelde el uyluğa değiyor, uyluk noktaları eldivene girip
			# bacağa bağlanıyor ve koşarken kalçadan bileğe şerit geriliyordu (2026-12-11)
			var bw0 := 0.0
			var bb0 = B[i]
			var ww0 = W[i]
			for q in mini(per, bb0.size()):
				var bn0 := String(_bnames.get(int(bb0[q]), ""))
				if bn0.contains("Leg") or bn0.contains("Hips") or bn0.contains("Spine") or bn0.contains("Chest") or bn0.contains("Foot"):
					bw0 += float(ww0[q])
			if bw0 > 0.5:
				continue
			cand.append(i)
			if h < h_lo or h > h_hi:
				continue
			var tw := 0.0
			var bb = B[i]
			var ww = W[i]
			for q in mini(per, bb.size()):
				var tn := String(_bnames.get(int(bb[q]), ""))
				if tn.contains("ThumbDistal"):   # başparmak kökü + avuç eti (tenar, çoğu ThumbProximal'a bağlı) avuca dahil: dışarıda kalınca ten görünüyordu
					tw += float(ww[q])
			if tw > 0.5:
				continue
			pts.append([h, x, y])
		var ctr := []
		var rad := []
		if OS.get_environment("DBG_HS") != "":
			print("HSDBG sd=%s pts=%d nbody=%d kn=%.3f hs=%s" % [sd, pts.size(), nbody, kn, hs])
		for j in hs.size():
			var hj: float = hs[j]
			var mn := Vector2(9, 9)
			var mx := Vector2(-9, -9)
			var sl := []
			for p in pts:
				if absf(float(p[0]) - hj) < 0.01:
					var v2 := Vector2(float(p[1]), float(p[2]))
					mn = mn.min(v2)
					mx = mx.max(v2)
					sl.append(v2)
			if sl.size() < 6:
				ctr.append(ctr[j - 1] if j > 0 else Vector2.ZERO)
				rad.append((rad[j - 1] as Array).duplicate() if j > 0 else [])
				continue
			var cc := (mn + mx) * 0.5
			var ro := []
			ro.resize(nb)
			ro.fill(0.0)
			for v2: Vector2 in sl:
				var q := v2 - cc
				var bi: int = posmod(int(round((atan2(q.y, q.x) + PI) / TAU * nb)), nb)
				ro[bi] = maxf(float(ro[bi]), q.length())
			# boş açı: komşu dolu açılardan ara değer
			for i in nb:
				if float(ro[i]) > 0.0:
					continue
				var a0 := 0.0
				var a1 := 0.0
				for s in range(1, nb):
					if float(ro[(i - s + nb) % nb]) > 0.0:
						a0 = float(ro[(i - s + nb) % nb])
						break
				for s in range(1, nb):
					if float(ro[(i + s) % nb]) > 0.0:
						a1 = float(ro[(i + s) % nb])
						break
				ro[i] = -(a0 + a1) * 0.5   # eksi: sonradan doldurulan (komşu taramasını bozmaz)
			for i in nb:
				ro[i] = absf(float(ro[i]))
			# tek köşe çıkıntısı yuvarlanır
			var sm := []
			for i in nb:
				sm.append(clampf(float(ro[i]) * 0.5 + (float(ro[(i + 1) % nb]) + float(ro[(i + nb - 1) % nb])) * 0.25, 0.006, 0.055))
			ctr.append(cc)
			rad.append(sm)
		# ilk dilimler boşsa ilk dolu dilimden
		var first := -1
		for j in hs.size():
			if not (rad[j] as Array).is_empty():
				first = j
				break
		if first < 0:
			return {}
		for j in first:
			ctr[j] = ctr[first]
			rad[j] = (rad[first] as Array).duplicate()
		var rows := []
		for j in hs.size():
			var pj: float = pad if (end_pad < -0.5 or j < hs.size() - 1) else end_pad
			var cj: Vector2 = ctr[j]
			var ro := []
			for i in nb:
				var a := TAU * i / nb - PI
				var rr: float = float(rad[j][i]) + pj + side_pad * absf(cos(a))   # yan kenarlar (işaret / serçe yanı) parmak bükülünce daha çok şişer
				ro.append(hd + d * float(hs[j]) + w * (cj.x + cos(a) * rr) + t * (cj.y + sin(a) * rr))
			ro.reverse()   # w->t dönüşü d ekseninde saat yönü tersi: ters sırayla yüzler dışa bakar (eskiden içe bakıyordu, eldiven dışarıdan hiç çizilmiyordu)
			rows.append(ro)
		if OS.get_environment("DBG_HS") != "":
			for j in hs.size():
				var hj: float = hs[j]
				var out_n := 0
				var tot := 0
				var worst := 0.0
				var wa := 0.0
				for p in pts:
					if absf(float(p[0]) - hj) < 0.006:
						tot += 1
						var q := Vector2(float(p[1]), float(p[2])) - (ctr[j] as Vector2)
						var a := atan2(q.y, q.x)
						var fi := (a + PI) / TAU * nb
						var i0 := int(floor(fi)) % nb
						var i1 := (i0 + 1) % nb
						var rr: float = lerpf(float(rad[j][i0]), float(rad[j][i1]), fi - floor(fi)) + pad
						if q.length() > rr:
							out_n += 1
							if q.length() - rr > worst:
								worst = q.length() - rr
								wa = rad_to_deg(a)
				print("HSDBG j=%d h=%.3f n=%d out=%d worst=%.4f at=%.0f ctr=%s" % [j, hj, tot, out_n, worst, wa, ctr[j]])
		# eldiven noktası en yakın derinin kemik ağırlığını alır: el parmaklarla bükülünce (parmak kökü, başparmak kökü)
		# eldiven de aynı bükülür; yalnız el kemiğine bağlıyken bükülen deri eldivenden dışarı taşıyordu
		var skf := func(_i, _j, p: Vector3) -> Array:
			# en yakın 4 deri noktası, uzaklığın tersiyle karışık (kaba el ağında tek nokta başparmak arasında delik bırakıyordu)
			var best := [[-1, 1e9], [-1, 1e9], [-1, 1e9], [-1, 1e9]]
			for ci in cand:
				var d2 := p.distance_squared_to(V[ci])
				if d2 < float(best[3][1]):
					best[3] = [ci, d2]
					best.sort_custom(func(x, y): return float(x[1]) < float(y[1]))
			var acc := {}
			for e in best:
				var bi: int = e[0]
				if bi < 0:
					continue
				var iw := 1.0 / (sqrt(float(e[1])) + 0.003)
				var bb = B[bi]
				var ww = W[bi]
				for q in mini(per, bb.size()):
					if float(ww[q]) > 0.0:
						var nm := String(_bnames.get(int(bb[q]), ""))
						if nm != "":
							acc[nm] = float(acc.get(nm, 0.0)) + float(ww[q]) * iw
			if acc.is_empty():
				return [[sd + "Hand", 1.0]]
			var out := []
			for nm in acc:
				out.append([nm, acc[nm]])
			return out
		return {"skin": skf, "rows": rows, "ctr": ctr, "rad": rad, "d": d, "w": w, "t": t, "hd": hd, "kn": kn}


## Disk önbelleği yalnız yayın sürümünde (geliştirmede kod değişir); dosya adı sürüme bağlı
static var _el_dir_c := ""


## Yükleme ekranında: NPC'lerin giydiği elle yapılmış setlerden (Outfits.TYPE_WEAR) ve oyuncunun setinden diskte olmayanları
## gizli bir modelde kurup diske yazar. Oyun sırasında ilk kez görülen setin kurulması her yerde donma yapıyordu;
## bu iş artık yalnız güncellemeden sonraki ilk açılışta, yükleme ekranında olur.
static func prewarm_missing(parent: Node, progress: Callable = Callable()) -> void:
	if _disk_path("x", "m") == "":
		return
	var jobs := []
	var sids := []
	for e in LazyFx.g("Outfits").TYPE_WEAR:
		sids.append(String(e["set"]))
	var ps = Game.profile.get("equip", {}).get("set") if Game.profile.get("equip") is Dictionary else null
	if ps is Dictionary and ps.has("id"):
		sids.append(String(ps["id"]))
	for sid in sids:
		if not has(sid):
			continue
		for g in ["m", "f"]:
			if LazyFx.g("Outfits")._fits(sid, g == "f") and not FileAccess.file_exists(_disk_path(sid, g)) and not _cache.has("%s|%s" % [sid, g]):
				jobs.append([sid, g])
	if jobs.is_empty():
		return
	var holder = Node3D.new()
	parent.add_child(holder)
	holder.position = Vector3(0, -900, 0)
	holder.visible = false
	for i in jobs.size():
		var lk = CharacterModel.default_look()
		lk["gender"] = jobs[i][1]
		lk = LazyFx.g("Outfits").wear_set(lk, jobs[i][0])
		var cm = CharacterModel.new()
		holder.add_child(cm)
		cm.setup(lk)
		cm.free()
		if progress.is_valid():
			progress.call(float(i + 1) / jobs.size(), "")
		await parent.get_tree().process_frame
	holder.queue_free()


## Önbellek klasörü: kıyafet kodunun içerik özeti (build.json "el"), yoksa sürüm. İlk çağrıda eski klasörler arka planda silinir.
static func _el_dir() -> String:
	if _el_dir_c != "":
		return _el_dir_c
	var key := "dev"
	var f := FileAccess.open("res://data/build.json", FileAccess.READ)
	if f != null:
		var d = JSON.parse_string(f.get_as_text())
		if d is Dictionary:
			key = str(d.get("el", d.get("version", "dev")))
	_el_dir_c = key
	WorkerThreadPool.add_task(_prune_old.bind(key))
	return key


## Eski sürümlerden kalan kıyafet klasörlerini siler (her biri yüzlerce MB olabiliyordu)
static func _prune_old(keep: String) -> void:
	var root := "user://el_kiyafet"
	var da := DirAccess.open(root)
	if da == null:
		return
	# sabit tenle kurulmuş (t2_) kıyafetler bugünkü kodla aynı: sürüm adlı eski klasörlerden yeni klasöre taşınır, yeniden kurulmaz
	DirAccess.make_dir_recursive_absolute(root + "/" + keep)
	var subs: Array = Array(da.get_directories())
	subs.sort()
	subs.reverse()
	for sub in subs:
		if sub == keep or not "." in sub:
			continue
		var d1 := DirAccess.open(root + "/" + sub)
		if d1 == null:
			continue
		for fn in d1.get_files():
			if fn.begins_with("t9_") and not FileAccess.file_exists(root + "/" + keep + "/" + fn):
				DirAccess.rename_absolute(root + "/" + sub + "/" + fn, root + "/" + keep + "/" + fn)
	for sub in da.get_directories():
		if sub == keep:
			continue
		var p := root + "/" + sub
		var d2 := DirAccess.open(p)
		if d2 == null:
			continue
		for fn in d2.get_files():
			d2.remove(fn)
		DirAccess.remove_absolute(p)


## Omuz üstünde beden zaten çiziliyor (hand_keep): kıyafetin oradaki ten kabuğu fazlalık, kumaş kenarından kanat gibi taşıyordu
## (kullanıcı "kesik"): üç köşesi de o bölgede olan ten renkli üçgenler atılır
## Gövde kumaşı bedene yaklaştırılır (2026-12-09 kullanıcı: "hepsi domuz gibi, animede ince"; ölçüm: gövde kumaşı bedenden
## 5-6 cm uzakta, bel 1.45x). Gövde 2 cm'lik dilimlere, her dilim 48 açıya bölünür; her açıda bedenin dış sınırı (kollar hariç)
## ölçülür. Kumaş noktası o açıdaki sınırdan g uzaktaysa g' = g - 0.6*min(g, 8 cm) (14 cm'ye kadar yumuşak geçiş): katman sırası
## korunur, etek / pelerin kenarı olduğu gibi kalır. Omuz üstü (boşluk dolgusu), kol, boyun üstü, bacak dokunulmaz.
static func _slim_torso(m, c: Dictionary) -> void:
	var V: PackedVector3Array = c["V"]
	var nb: int = int(c.get("nbody", V.size()))
	var ua: Vector3 = m._bp("LeftUpperArm")
	var y_top: float = ua.y - 0.06
	var y_bot: float = m._bp("Hips").y - 0.22
	var xl: float = absf(ua.x) - 0.03
	var y_arm: float = ua.y - 0.12   # bunun altında T-pozda kol yok: belin / kalçanın yanları da daralır
	var RS := 0.02
	var NA := 48
	var r0 := floori(y_bot / RS) - 1
	var nr := floori(y_top / RS) - r0 + 2
	var rad := PackedFloat32Array()
	rad.resize(nr * NA)
	var cz := PackedFloat32Array()
	cz.resize(nr)
	var cn := PackedInt32Array()
	cn.resize(nr)
	for i in nb:
		var q: Vector3 = V[i]
		var ri := floori(q.y / RS) - r0
		if ri < 0 or ri >= nr or (absf(q.x) > xl and q.y > y_arm):
			continue
		cz[ri] += q.z
		cn[ri] += 1
	for ri in nr:
		cz[ri] = cz[ri] / float(cn[ri]) if cn[ri] > 0 else 0.0
	for i in nb:
		var q: Vector3 = V[i]
		var ri := floori(q.y / RS) - r0
		if ri < 0 or ri >= nr or (absf(q.x) > xl and q.y > y_arm):
			continue
		var dz := q.z - cz[ri]
		var ai := posmod(int(round((atan2(dz, q.x) + PI) / TAU * NA)), NA)
		var rr := Vector2(q.x, dz).length()
		if rr > rad[ri * NA + ai]:
			rad[ri * NA + ai] = rr
	for ri in nr:   # boş açılar komşudan
		for _pass in 3:
			for ai in NA:
				if rad[ri * NA + ai] <= 0.0:
					rad[ri * NA + ai] = maxf(rad[ri * NA + posmod(ai - 1, NA)], rad[ri * NA + (ai + 1) % NA])
	var ov: PackedVector3Array = m._sk["ov"]
	for vi in ov.size():
		var p: Vector3 = ov[vi]
		if p.y > y_top or p.y < y_bot or (absf(p.x) > xl and p.y > y_arm) or absf(p.x) > 0.32:
			continue
		var ri := floori(p.y / RS) - r0
		if ri < 0 or ri >= nr or cn[ri] == 0:
			continue
		var dz := p.z - cz[ri]
		var ai := posmod(int(round((atan2(dz, p.x) + PI) / TAU * NA)), NA)
		var rb: float = rad[ri * NA + ai]
		var rr := Vector2(p.x, dz).length()
		var g := rr - rb
		if rb <= 0.0 or g <= 0.0 or rr < 0.001:
			continue
		var w := smoothstep(y_top, y_top - 0.06, p.y) * smoothstep(y_bot, y_bot + 0.06, p.y) * (smoothstep(xl, xl - 0.04, absf(p.x)) if p.y > y_arm - 0.04 else 1.0)
		var sh := 0.6 * minf(g, 0.08) * (1.0 - smoothstep(0.08, 0.14, g)) * w
		var k := (rr - sh) / rr
		ov[vi] = Vector3(p.x * k, p.y, cz[ri] + dz * k)
	m._sk["ov"] = ov

static func _drop_keep_skin(m) -> bool:
	var ov: PackedVector3Array = m._sk["ov"]
	var oc: PackedColorArray = m._sk["oc"]
	var oi: PackedInt32Array = m._sk["oi"]
	var ua: Vector3 = m._bp("LeftUpperArm")
	var y0: float = ua.y - 0.025
	var y1: float = m._bp("Neck").y + 0.06
	var xw: float = absf(ua.x) + 0.08
	# omuz başının ÜSTÜNDE kumaş köşesi azsa omuz açık (kolsuz / askılı): kol derisi bedenden çizilir, setin kol ten kabuğu atılır
	var nc := 0
	var ns := 0
	for i in ov.size():
		var q: Vector3 = ov[i]
		if absf(q.y - ua.y) < 0.07 and absf(q.x) > absf(ua.x) + 0.04 and absf(q.x) < absf(ua.x) + 0.14:   # üst kol (T duruşu): ten mi kumaş mı
			var c0: Color = oc[i]
			if Vector3(c0.r - CANON_SKIN.r, c0.g - CANON_SKIN.g, c0.b - CANON_SKIN.b).length() >= 0.09:
				nc += 1
			else:
				ns += 1
	var bare: bool = ns > nc   # üst kolda ten kumaştan çoksa kolsuz / açık omuz (askı / yaka omuzdan geçse de)
	var ax: float = absf(ua.x) + 0.005
	var ay: float = ua.y - 0.12
	var hx: float = absf(m._bp("LeftHand").x) - 0.03
	var inz := PackedByteArray()
	inz.resize(ov.size())
	for i in ov.size():
		var q: Vector3 = ov[i]
		var c: Color = oc[i]
		var zone: bool = (q.y > y0 and q.y < y1 and absf(q.x) < xw and (q.z < 0.0 or absf(q.x) > absf(ua.x) - 0.03)) or (bare and absf(q.x) > ax and absf(q.x) < hx and q.y > ay)
		inz[i] = 1 if zone and Vector3(c.r - CANON_SKIN.r, c.g - CANON_SKIN.g, c.b - CANON_SKIN.b).length() < 0.09 else 0
	var ni := PackedInt32Array()
	for t in range(0, oi.size(), 3):
		if inz[oi[t]] == 1 and inz[oi[t + 1]] == 1 and inz[oi[t + 2]] == 1:
			continue
		ni.append(oi[t]); ni.append(oi[t + 1]); ni.append(oi[t + 2])
	m._sk["oi"] = ni
	return bare


## Elle kıyafetin malzemesi: toon + ten kabuğu kameradan 1 cm geri itilir (kumaşla üst üste geldiği kenarda kumaş hep önde;
## ten kabuğu kumaşın üstüne kanat / kesik gibi taşıyordu)
static var _set_toon: ShaderMaterial
static func set_toon() -> ShaderMaterial:
	if _set_toon == null:
		_set_toon = LazyFx.g("Props").toon().duplicate()
		_set_toon.set_shader_parameter("skin_push", 0.01)
	return _set_toon


## Omuz üstü dolgu rengi: kıyafetin bel üstünde en çok görülen rengi (boyalıysa boya) koyulaştırılmış = giysinin içi
static var _inside_mat: ShaderMaterial
static var _mask_tex := {}   # set mesh kimliği → omuz örtü ızgarası dokusu
static func _keep_fill(m, mesh: Mesh, mi: MeshInstance3D = null) -> void:
	var col := Color(0.15, 0.15, 0.17)
	var ud: Array = _pal_ud(mesh, mesh.get_meta("skin0", CANON_SKIN))
	if ud.size() > 0 and ud[0] is Color:
		col = ud[0]
	# omuzdaki kumaşın en sık rengi (bel üstü genel renk önlük / yelek olabiliyor: dolgu gri kalıyordu)
	if not mesh.has_meta("keep_c"):
		var kcol = null
		var arr: Array = MeshArr.get_arrays(mesh, 0)
		if arr.size() > Mesh.ARRAY_COLOR and arr[Mesh.ARRAY_COLOR] is PackedColorArray:
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var cs: PackedColorArray = arr[Mesh.ARRAY_COLOR]
			var ua: Vector3 = m._bp("LeftUpperArm")
			var cnt := {}
			for i in vs.size():
				var q: Vector3 = vs[i]
				if q.y > ua.y - 0.03 and q.y < ua.y + 0.1 and absf(q.x) > 0.05 and absf(q.x) < absf(ua.x) + 0.05:
					var c0: Color = cs[i]
					if Vector3(c0.r - CANON_SKIN.r, c0.g - CANON_SKIN.g, c0.b - CANON_SKIN.b).length() < 0.09:
						continue
					var kk := c0.to_html(false).substr(0, 5)
					cnt[kk] = [int(cnt.get(kk, [0])[0]) + 1, c0]
			var best := 0
			for kk in cnt:
				if int(cnt[kk][0]) > best:
					best = int(cnt[kk][0])
					kcol = cnt[kk][1]
		mesh.set_meta("keep_c", kcol if kcol != null else col)
	col = mesh.get_meta("keep_c")
	# omuz üstünde kumaşın gerçekten örttüğü yer (üstten bakış ızgarası, 1 cm, 64 x 32): dolgu rengi yalnız kumaşın altına sürülür.
	# Askılı / boyundan bağlı / tek omuzlu / sırtı açık sette açıkta kalan omuz ve sırt ten kalır (eskiden bütün omuz üstü ve sırt
	# kumaş rengine boyanıyordu: "omuzda gri yama"). Aynı ızgaradan dolgu rengi: omuzda en üstte görünen kumaşın en sık rengi.
	if not mesh.has_meta("keep_grid"):
		var grid := PackedByteArray()
		grid.resize(64 * 32)
		var ua2: Vector3 = m._bp("LeftUpperArm")
		var arr2: Array = MeshArr.get_arrays(mesh, 0)
		if arr2.size() > Mesh.ARRAY_INDEX and arr2[Mesh.ARRAY_COLOR] is PackedColorArray and arr2[Mesh.ARRAY_INDEX] is PackedInt32Array:
			var vs2: PackedVector3Array = arr2[Mesh.ARRAY_VERTEX]
			var cs2: PackedColorArray = arr2[Mesh.ARRAY_COLOR]
			var ix: PackedInt32Array = arr2[Mesh.ARRAY_INDEX]
			var topy := PackedFloat32Array()
			topy.resize(64 * 32)
			var topc := PackedColorArray()
			topc.resize(64 * 32)
			var acc := PackedFloat32Array()   # hücreye düşen kumaş alanı: file / dikiş / ince şerit hücreyi dolduramaz (altı ten kalır)
			acc.resize(64 * 32)
			# setin kendi çıplak ten yüzeyi (kolsuz setin omuzdan başlayan kolu): kumaşın ÜSTÜNDEYSE o hücre açık omuzdur, dolgu sürülmez
			# (2026-12-10 ANBU: çıplak kolun altında kalan iç atlet "kumaş var" sayılıyor, omuz yama yama kararıyordu)
			var sacc := PackedFloat32Array()
			sacc.resize(64 * 32)
			var stop := PackedFloat32Array()
			stop.resize(64 * 32)
			for t in range(0, ix.size(), 3):
				var p0: Vector3 = vs2[ix[t]]
				var p1: Vector3 = vs2[ix[t + 1]]
				var p2: Vector3 = vs2[ix[t + 2]]
				var cen: Vector3 = (p0 + p1 + p2) / 3.0
				if cen.y < ua2.y - 0.045 or cen.y > ua2.y + 0.14 or absf(cen.x) >= 0.32 or absf(cen.z - ua2.z) >= 0.16:
					continue
				var c1: Color = cs2[ix[t]]
				var is_sk := Vector3(c1.r - CANON_SKIN.r, c1.g - CANON_SKIN.g, c1.b - CANON_SKIN.b).length() < 0.09
				var xa := clampi(int((minf(p0.x, minf(p1.x, p2.x)) + 0.32) * 100.0), 0, 63)
				var xb := clampi(int((maxf(p0.x, maxf(p1.x, p2.x)) + 0.32) * 100.0), 0, 63)
				var za := clampi(int((minf(p0.z, minf(p1.z, p2.z)) - ua2.z + 0.16) * 100.0), 0, 31)
				var zb := clampi(int((maxf(p0.z, maxf(p1.z, p2.z)) - ua2.z + 0.16) * 100.0), 0, 31)
				if xb - xa > 6 or zb - za > 6:   # dev üçgen (pelerin levhası): kutusu fazla taşar, atla
					continue
				# üçgen hücrelere gerçek izdüşümüyle dağıtılır (eskiden kutusunun bütün hücrelerine: eğik üçgen kumaşın kenarından
				# birkaç cm dışarı "örtü" taşırıyor, kol oyuğunun dışındaki çıplak omuz kararıyordu)
				var a3 := (p1 - p0).cross(p2 - p0).length() * 0.5
				var a2 := absf((p1.x - p0.x) * (p2.z - p0.z) - (p2.x - p0.x) * (p1.z - p0.z)) * 0.5
				var ar := 0.0001 * clampf(a3 / maxf(a2, 0.000001), 1.0, 3.0)
				var hit := false
				for pass_i in 2:
					if pass_i == 1:
						if hit:
							break
						xa = clampi(int((cen.x + 0.32) * 100.0), 0, 63); xb = xa
						za = clampi(int((cen.z - ua2.z + 0.16) * 100.0), 0, 31); zb = za
						ar = a3
					for gx in range(xa, xb + 1):
						for gz in range(za, zb + 1):
							if pass_i == 0:
								var qx := (float(gx) + 0.5) * 0.01 - 0.32
								var qz := (float(gz) + 0.5) * 0.01 - 0.16 + ua2.z
								var d0 := (p1.x - p0.x) * (qz - p0.z) - (p1.z - p0.z) * (qx - p0.x)
								var d1 := (p2.x - p1.x) * (qz - p1.z) - (p2.z - p1.z) * (qx - p1.x)
								var d2 := (p0.x - p2.x) * (qz - p2.z) - (p0.z - p2.z) * (qx - p2.x)
								if not ((d0 >= 0.0 and d1 >= 0.0 and d2 >= 0.0) or (d0 <= 0.0 and d1 <= 0.0 and d2 <= 0.0)):
									continue
								hit = true
							var gi := gz * 64 + gx
							if is_sk:
								if sacc[gi] == 0.0 or cen.y > stop[gi]:
									stop[gi] = cen.y
								sacc[gi] += ar
								continue
							if acc[gi] == 0.0 or cen.y > topy[gi]:
								topy[gi] = cen.y
								topc[gi] = c1
							acc[gi] += ar
			for gi3 in 64 * 32:
				grid[gi3] = 255 if acc[gi3] >= 0.00006 and not (sacc[gi3] >= 0.00006 and stop[gi3] > topy[gi3] + 0.003) else 0
			var vote := {}
			for gi2 in 64 * 32:
				if grid[gi2] != 0:
					var k2 := topc[gi2].to_html(false).substr(0, 5)
					vote[k2] = [int(vote.get(k2, [0])[0]) + 1, topc[gi2]]
			var bestv := 0
			for k2 in vote:
				if int(vote[k2][0]) > bestv:
					bestv = int(vote[k2][0])
					mesh.set_meta("keep_c2", vote[k2][1])
		mesh.set_meta("keep_grid", grid)
		mesh.set_meta("keep_gz", ua2.z)
	var mkey := mesh.get_instance_id()
	if not _mask_tex.has(mkey):
		var gimg := Image.create_from_data(64, 32, false, Image.FORMAT_R8, mesh.get_meta("keep_grid"))
		_mask_tex[mkey] = ImageTexture.create_from_image(gimg)
	if mesh.has_meta("keep_c2"):
		col = mesh.get_meta("keep_c2")
	var dye: Array = m.look.get("set_dye", [])
	if dye.size() > 0 and String(dye[0]) != "":
		col = Color.html(String(dye[0]))
	col = col.darkened(0.5)   # kumaşın devamı gibi okunsun (koyu dolgu "kesik" görünüyordu)
	var bare_sh: bool = mesh.get_meta("bare_sh2", false)
	var kc := Vector3(-1, -1, -1) if bare_sh else Vector3(col.r, col.g, col.b)
	if OS.get_environment("DBG_COV") != "":
		print("KCOL ", col, " c2=", (mesh.get_meta("keep_c2") if mesh.has_meta("keep_c2") else null), " c=", (mesh.get_meta("keep_c") if mesh.has_meta("keep_c") else null), " dye=", dye, " bare=", bare_sh)
	if OS.get_environment("DBG_KC") != "" and not bare_sh:   # ölçüm: dolgu macenta
		kc = Vector3(1, 0, 1)
	for mt in m.materials:
		mt.set_shader_parameter("keep_col", kc)
		mt.set_shader_parameter("keep_pull", 0.012)
		mt.set_shader_parameter("keep_mask", _mask_tex[mkey])
		mt.set_shader_parameter("keep_mz", float(mesh.get_meta("keep_gz", 0.0)))
		mt.set_shader_parameter("keep_pull2", 0.0 if bare_sh else (float(OS.get_environment("KP2")) if OS.get_environment("KP2") != "" else 0.04))
		var ua: Vector3 = m._bp("LeftUpperArm")
		mt.set_shader_parameter("bare_arm", Vector3(absf(ua.x) + 0.005, ua.y - 0.12, absf(m._bp("LeftHand").x) - 0.03) if bare_sh else Vector3(99.0, 0.0, 0.0))
	# kumaşın iç yüzü (tek yüzlü kumaşın içinden gök görünüyordu: "omuzlar aralıklı")
	if mi != null and OS.get_environment("NOINSIDE") == "":
		if _inside_mat == null:
			_inside_mat = ShaderMaterial.new()
			_inside_mat.shader = load("res://shaders/cloth_inside.gdshader")
		var im := _inside_mat
		if dye.size() > 0 and String(dye[0]) != "":
			im = _inside_mat.duplicate()
			im.set_shader_parameter("in_col", Vector3(col.r, col.g, col.b) * 0.7)
		mi.material_overlay = im


## Tam eldivenli set: gövde derisi eller dahil boyun altında çizilmez (hand_box'un el sınırı kalkar)
## Bacak kumaşının en alt ucu (iki bacağın yükseği): beden derisi bu yüksekliğin altında çizilir. Gizleme sınırı sabit (bilek + 7,5 cm)
## iken bileğin üstünde biten pantolon / tayt / sargı ile sandalet arasında bacak gizli kalıyor, aradan yer görünüyordu (2026-12-10 kullanıcı:
## "bacakla ayak arası boşluk"). Ten renkli kabuk (çıplak baldır) sayılmaz; o zaten kumaş değil.
static func _hem_floor(m) -> float:
	var ov: PackedVector3Array = m._sk["ov"]
	var oc: PackedColorArray = m._sk["oc"]
	var out := -99.0
	for sd in ["Left", "Right"]:
		var kn: Vector3 = m._bp(sd + "LowerLeg")
		var ft: Vector3 = m._bp(sd + "Foot")
		var lo := 99.0
		for i in ov.size():
			var q: Vector3 = ov[i]
			if q.y < ft.y + 0.02 or q.y > kn.y - 0.05 or absf(q.x - ft.x) > 0.11 or absf(q.z - ft.z) > 0.14:
				continue
			var c: Color = oc[i]
			if Vector3(c.r - CANON_SKIN.r, c.g - CANON_SKIN.g, c.b - CANON_SKIN.b).length() < 0.09:
				continue
			lo = minf(lo, q.y)
		if lo < 90.0:
			out = maxf(out, lo + 0.012)
	return out


static func _apply_foot(m, fy: float) -> void:
	var base: float = m._bp("LeftFoot").y + 0.075
	if fy <= base:
		return
	for mt in m.materials:
		var b = mt.get_shader_parameter("hand_box")
		if b is Vector3:
			mt.set_shader_parameter("hand_box", Vector3(b.x, fy, b.z))
	m.set_meta("foot_y", fy)


static func _hide_hands(m) -> void:
	var box := Vector3(m._bp("Neck").y + 0.015, maxf(m._bp("LeftFoot").y + 0.075, float(m.get_meta("foot_y", -99.0))), 9.0)
	for mt in m.materials:
		mt.set_shader_parameter("hand_box", box)


static func _disk_path(sid: String, gender: String) -> String:
	if OS.get_environment("EL_PREBAKE") != "":   # derleme öncesi pişirme (tests/el_prebake.gd): build.py buradan data/el'e kopyalar
		return "user://el_prebake/t9_%s_%s.res" % [sid, gender]
	if not (OS.has_feature("template") or OS.get_environment("EL_CACHE") != ""):
		return ""
	return "user://el_kiyafet/%s/t9_%s_%s.res" % [_el_dir(), sid, gender]   # t2: sabit tenle kurulmuş kayıt (eski kayıtlar ilk kuranın tenini taşır)


static func has(sid) -> bool:
	if sid == null or String(sid) == "":
		return false
	sid = LazyFx.g("Gear").MERGED_SETS.get(String(sid), sid)   # birleştirilen kopya setin eski kimliği (NPC görünüşlerinde kalmış olabilir)
	if LazyFx.g("Gear").REMOVED_SETS.has(String(sid)):   # kaldırılan set: temel setle kurulur
		sid = LazyFx.g("Gear").REMOVED_TO
	if sid in SETS or MAP.has(sid) or String(sid).begins_with("set_v_"):   # köy sivil setleri (set_el_ba + core/village_wear)
		return true
	if OS.has_feature("template") or OS.get_environment("EL_MAP") != "":
		return false
	for p in _pl():   # geliştirme: ajanların yeni bitirdiği setler
		if sid in p.DONE:
			return true
	return false


const MeshArr = preload("res://scripts/core/mesh_arr.gd")
const CANON_SKIN := Color(0.9, 0.72, 0.58)


static func build(m, sid: String, g: Dictionary) -> void:
	sid = String(LazyFx.g("Gear").MERGED_SETS.get(sid, sid))
	if LazyFx.g("Gear").REMOVED_SETS.has(sid):
		sid = LazyFx.g("Gear").REMOVED_TO
	var box := Vector3(m._bp("Neck").y + 0.015, m._bp("LeftFoot").y + 0.075, absf(m._bp("LeftHand").x) - 0.012)
	var ua: Vector3 = m._bp("LeftUpperArm")
	var keep := Vector4(ua.y - 0.025, absf(ua.x) + 0.08, -9.0, 0.0)   # 2026-12-09 omuz üstü tamamen (ön + sırt, omuz başının 2 cm dışına): yaka-omuz arasından yer görünüyordu (kullanıcı "omuzlar aralıklı")   # sırtta boyun arkası genişliği: 0.055 boynun yanlarını kesiyordu, oyun kamerasından boyun saydam görünüyordu   # iki omuz eklemi arası boyun dibi çizilir: yaka ve omuz kenarından yer görünmesin (kollar ve sırt derisi gizli kalır)
	for mt in m.materials:
		mt.set_shader_parameter("hand_box", box)
		mt.set_shader_parameter("hand_keep", keep)
	var key := "%s|%s" % [sid, str(m.look.get("gender", "m"))] + tag
	var disk := tag_disk if tag != "" else _disk_path(sid, str(m.look.get("gender", "m")))
	# pakette pişmiş kıyafet (build.py her derlemede bütün setleri kurup data/el'e koyar): oyunda hiç kurulmaz
	# (2026-12-02: ilk kurulum set başına 200-750 ms donma; kullanıcı "boyut önemli değil, performans")
	var pk := "res://data/el/t9_%s_%s.res" % [sid, str(m.look.get("gender", "m"))]
	if OS.get_environment("EL_FRESH") != "":   # test: kodu değişen seti önbelleksiz kur
		_cache.erase(key)
		disk = ""
	if not _cache.has(key) and tag == "" and OS.get_environment("EL_PREBAKE") == "" and OS.get_environment("EL_FRESH") == "" and ResourceLoader.exists(pk):
		var pm0 = MeshArr.load_lean(pk, ResourceLoader.CACHE_MODE_REUSE)
		if pm0 is ArrayMesh:
			_cache[key] = [pm0, pm0.get_meta("dg", [])]
	if not _cache.has(key) and disk != "" and FileAccess.file_exists(disk):
		var dm = MeshArr.load_lean(disk)
		if dm is ArrayMesh:
			_cache[key] = [dm, dm.get_meta("dg", [])]
	if _cache.has(key):
		var e: Array = _cache[key]
		var mi := MeshInstance3D.new()
		mi.mesh = e[0]
		m.skel.add_child(mi)
		mi.skin = m.body_mesh.skin
		mi.skeleton = mi.get_path_to(m.skel)
		mi.material_override = set_toon()
		_personalize(mi, m)
		_keep_fill(m, e[0], mi)
		_apply_foot(m, float((e[0] as ArrayMesh).get_meta("foot_y", -99.0)))
		if (e[0] as ArrayMesh).has_meta("full_hands"):
			_hide_hands(m)
		A._dangles(m, e[1])
		m.dyn_set_cloth(mi)
		return
	# kıyafet her zaman SABİT tenle kurulur, giyerken bu ten giyenin tenine çevrilir (_personalize): önbellek / disk kaydı
	# kimden gelirse gelsin ten doğru çıkar (eskiden ilk kuranın teni herkese kalıyordu: koyu tenliler beyaz kol)
	var real_skin = m.look.get("skin", CANON_SKIN)
	m.look["skin"] = CANON_SKIN
	var c = A._begin(m)
	if c.is_empty():
		m.look["skin"] = real_skin
		return
	var k := El.new(m, c)
	if tag != "":
		_proto_rows(k)
	if sid == "set_shugonin":
		_shugonin(k)
	else:
		if sid.begins_with("set_v_"):
			load("res://scripts/actors/set_el_ba.gd").recipe(k, sid)
		elif MAP.has(sid):
			load("res://scripts/actors/" + String(MAP[sid])).recipe(k, sid)
		else:
			for p in _pl():
				if sid in p.DONE:
					p.recipe(k, sid)
	_seat_shape(m, k)
	# 2026-12-13 kullanıcı: kıyafete eklenen ayrı göğüs kabartması raf gibi çıkıntı yapıyordu ("bok gibi") -> kapalı; kumaş bedenin kendi şeklini izler
	if false and str(m.look.get("gender", "m")) == "f" and tag == "":
		_fem_bust(m, k)
	if OS.get_environment("SLIM") != "":
		_slim_torso(m, c)
	var bare_sh := _drop_keep_skin(m)
	var foot_y := _hem_floor(m)
	var pal := _palette(m._sk["oc"], CANON_SKIN)
	var made = m._sk_end(g)
	m.look["skin"] = real_skin
	(made.mesh as ArrayMesh).set_meta("pal", pal)
	(made.mesh as ArrayMesh).set_meta("skin0", CANON_SKIN)
	(made.mesh as ArrayMesh).set_meta("bare_sh2", bare_sh)
	(made.mesh as ArrayMesh).set_meta("foot_y", foot_y)
	_apply_foot(m, foot_y)
	made.material_override = set_toon()
	_personalize(made, m)
	_keep_fill(m, made.mesh, made)
	if c.has("fh_Left") and c.has("fh_Right"):   # iki elde tam eldiven: el derisi eldivenin altında kalır, bükülen parmak eldiveni delmesin
		(made.mesh as ArrayMesh).set_meta("full_hands", true)
		_hide_hands(m)
	if c.has("dyn"):   # sallanan kumaş bölgeleri (pelerin): köşe aralıkları, kurulumda kumaş fiziğine bağlanır
		(made.mesh as ArrayMesh).set_meta("dyn", c["dyn"])
	(made.mesh as ArrayMesh).set_meta("n_eff", k.N)   # düzeltilmiş boyun dibi: yeni beden kıyafet altını buna göre gizler
	_cache[key] = [made.mesh, c["dg"]]
	if disk != "":   # bir kez kurulan kıyafet diske: sonraki açılışlarda kurulum takılması olmaz
		(made.mesh as ArrayMesh).set_meta("dg", c["dg"])
		DirAccess.make_dir_recursive_absolute(disk.get_base_dir())
		MeshArr.save_lean(made.mesh, disk)   # kayıpsız sıkıştırma: dosya ~%60 küçük, aynı model
	A._dangles(m, c["dg"])
	m.dyn_set_cloth(made)


## Kıyafetin iki ana rengi (ten hariç, en çok noktası olan iki farklı renk ailesi): boya bu renkleri seçilen renge çevirir
static func _palette(cols: PackedColorArray, skin: Color) -> Array:
	var cnt := {}
	var rep := {}
	var sl := maxf((skin.r + skin.g + skin.b) / 3.0, 0.002)
	var sch := Vector3(skin.r, skin.g, skin.b) / sl
	for c0 in cols:
		var l := maxf((c0.r + c0.g + c0.b) / 3.0, 0.002)
		if (Vector3(c0.r, c0.g, c0.b) / l).distance_to(sch) < 0.08 and l / sl > 0.5 and l / sl < 1.6:
			continue   # ten
		var q := Vector3i(roundi(c0.r * 20.0), roundi(c0.g * 20.0), roundi(c0.b * 20.0))
		cnt[q] = int(cnt.get(q, 0)) + 1
		if not rep.has(q):
			rep[q] = c0
	var keys: Array = cnt.keys()
	keys.sort_custom(func(a, b): return int(cnt[a]) > int(cnt[b]))
	var out := []
	for q in keys:
		var c1: Color = rep[q]
		var ok := true
		for o in out:
			var la := maxf(((o as Color).r + o.g + o.b) / 3.0, 0.002)
			var lb := maxf((c1.r + c1.g + c1.b) / 3.0, 0.002)
			if (Vector3(o.r, o.g, o.b) / la).distance_to(Vector3(c1.r, c1.g, c1.b) / lb) < 0.2 and lb / la > 0.4 and lb / la < 2.5:
				ok = false   # aynı renk ailesi
				break
		if ok:
			out.append(c1)
		if out.size() >= 2:
			break
	return out


## Giyene özel: kurulumdaki ten rengi giyenin tenine, tarifin ana renkleri seçilen boyaya (gölgelendiricide, örnek başına)
## Paletteki hangi renk üstte (bel üstü gövde), hangisi altta (bacak): köşe renklerini palet ailelerine dağıtıp yüksekliğe göre sayar.
## Ağ başına bir kez (meta "pal_ud"); diskten gelen hazır setlerde de çalışır.
static func _pal_ud(mesh: Mesh, skin: Color) -> Array:
	if mesh.has_meta("pal_ud_e"):
		return mesh.get_meta("pal_ud_e")
	var arr: Array = MeshArr.get_arrays(mesh, 0)
	var res := []
	if arr.size() > Mesh.ARRAY_COLOR and arr[Mesh.ARRAY_COLOR] is PackedColorArray and arr[Mesh.ARRAY_VERTEX] is PackedVector3Array:
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var cs: PackedColorArray = arr[Mesh.ARRAY_COLOR]
		var ab: AABB = mesh.get_aabb()
		var sl := maxf((skin.r + skin.g + skin.b) / 3.0, 0.002)
		var sch := Vector3(skin.r, skin.g, skin.b) / sl
		var cnt := [{}, {}]   # bölge -> renk -> kapladığı ALAN (köşe sayısı ayrıntılı yakayı öne çıkarıyordu)
		var rep := {}
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] is PackedInt32Array else PackedInt32Array()
		var ntri := idx.size() / 3 if idx.size() > 0 else vs.size() / 3
		for ti in ntri:
			var i0 := idx[ti * 3] if idx.size() > 0 else ti * 3
			var i1 := idx[ti * 3 + 1] if idx.size() > 0 else ti * 3 + 1
			var i2 := idx[ti * 3 + 2] if idx.size() > 0 else ti * 3 + 2
			var cen := (vs[i0] + vs[i1] + vs[i2]) / 3.0
			var t := (cen.y - ab.position.y) / maxf(ab.size.y, 0.01)   # boy oranı: çocukta da doğru bölge
			var zone := 0 if (t > 0.56 and t < 0.8) else (1 if (t > 0.12 and t < 0.48) else -1)
			if zone < 0:
				continue
			var c0: Color = cs[i0]
			var l := maxf((c0.r + c0.g + c0.b) / 3.0, 0.002)
			if (Vector3(c0.r, c0.g, c0.b) / l).distance_to(sch) < 0.08 and l / sl > 0.5 and l / sl < 1.6:
				continue   # ten
			var area := (vs[i1] - vs[i0]).cross(vs[i2] - vs[i0]).length() * 0.5
			# renk AİLESİ (parlaklıktan bağımsız): kıvrım gölgeleri aynı kumaşı onlarca tona bölüyordu; çok koyu renkler ayrı aile
			var fam := Vector3(c0.r, c0.g, c0.b) / l
			var cv0 := maxf(c0.r, maxf(c0.g, c0.b)) - minf(c0.r, minf(c0.g, c0.b))
			var q := Vector3i(roundi(fam.x * 4.0), roundi(fam.y * 4.0), roundi(fam.z * 4.0)) if (l > 0.16 and not (l <= 0.24 and cv0 < 0.05)) else Vector3i(-1, -1, 0)   # siyah kumaş tek aile (eskiden koyuluk kademelerine bölünüp alanı dağılıyor, siyah pantolon "alt renk" seçilemiyordu)
			cnt[zone][q] = float(cnt[zone].get(q, 0.0)) + area
			var qk := [q, Vector3i(roundi(c0.r * 20.0), roundi(c0.g * 20.0), roundi(c0.b * 20.0))]
			rep[qk] = float(rep.get(qk, 0.0)) + area   # ailenin içinde en çok alan kaplayan gerçek ton
		var bests := [null, null]
		for z in [1, 0]:
			var best = null
			var bn := 0.0
			var tot := 0.0
			for q in cnt[z]:
				tot += float(cnt[z][q])
				if float(cnt[z][q]) > bn:
					bn = float(cnt[z][q])
					best = q
			# üstte en çok alanı kaplayan renk bacaktakiyle aynıysa (içteki tek parça giysi) ve üstte ayrı bir giysi
			# (yelek, ceket) alanın dörtte birini tutuyorsa "üst renk" odur: yoksa üst boyası pantolona gidiyordu
			if z == 0 and best != null and best == bests[1]:
				var alt = null
				var an := 0.0
				for q in cnt[0]:
					if q != best and float(cnt[0][q]) > an:
						an = float(cnt[0][q])
						alt = q
				if alt != null and an >= tot * 0.25:
					best = alt
			bests[z] = best
		for z in 2:
			var best = bests[z]
			var col = null
			if best != null:
				var ba := -1.0
				for qk in rep:
					if qk[0] == best and float(rep[qk]) > ba:
						ba = float(rep[qk])
						var e: Vector3i = qk[1]
						col = Color(e.x / 20.0, e.y / 20.0, e.z / 20.0)
			res.append(col)
	mesh.set_meta("pal_ud_e", res)
	return res


static func _personalize(mi: MeshInstance3D, m) -> void:
	if mi == null or mi.mesh == null:
		return
	# not: örnek başına (instance) değişken KULLANMA — aynı gölgelendirici binlerce dünya nesnesinde: tampon taşıyordu.
	# Çevrilecek renk varsa bu kıyafet kendi malzeme kopyasını alır; yoksa ortak malzemede kalır.
	var sv = m.look.get("skin", Color(0.9, 0.72, 0.58))
	var skin_now: Color = sv if sv is Color else Color(0.9, 0.72, 0.58)
	var params := {}
	if true:
		var s0: Color = mi.mesh.get_meta("skin0", CANON_SKIN)
		if not s0.is_equal_approx(skin_now):
			params["skin_from"] = Vector4(s0.r, s0.g, s0.b, 1.0)
			params["skin_to"] = Vector4(skin_now.r, skin_now.g, skin_now.b, 1.0)
	var dye: Array = m.look.get("set_dye", [])
	var pal: Array = mi.mesh.get_meta("pal", []) if mi.mesh.has_meta("pal") else []
	# "Üst rengi" / "Alt rengi" palet sırasına (kapladığı alan) göre değil KONUMA göre: bel üstünde en çok görülen renk üst,
	# bacakta en çok görülen alt (eskiden üst rengi yakaya / atkıya, alt rengi cekete gidiyordu)
	var any_dye := false
	for dd in dye:
		if String(dd) != "":
			any_dye = true
	var ud: Array = _pal_ud(mi.mesh, mi.mesh.get_meta("skin0", CANON_SKIN)) if any_dye else []
	for i in 2:
		if dye.size() > i and String(dye[i]) != "" and ud.size() > i and ud[i] != null:
			if i == 1 and ud[0] != null and (ud[1] as Color).is_equal_approx(ud[0]):
				continue   # tek parça (tulum): üst rengi zaten uygulandı
			var src: Color = ud[i]
			var dst := Color.html(String(dye[i]))
			var nm := "dye_a" if i == 0 else "dye_b"
			params[nm] = Vector4(src.r, src.g, src.b, 1.0)
			params[nm + "_to"] = Vector4(dst.r, dst.g, dst.b, 1.0)
	if params.is_empty():
		return
	var mt: ShaderMaterial = set_toon().duplicate()
	for pn in params:
		mt.set_shader_parameter(pn, params[pn])
	mi.material_override = mt


# ------------------------------------------------------------------ ortak parçalar
static func arms(k: El, prof: Array, col: Callable, rf := Callable()) -> void:
	for sd in ["Left", "Right"]:
		var m = k.m
		var p0: Vector3 = m._bp(sd + "UpperArm")
		var p1: Vector3 = m._bp(sd + "LowerArm")
		var p2: Vector3 = m._bp(sd + "Hand")
		var ch: Vector3 = m._bp("UpperChest")
		k.tube([p0.lerp(Vector3(0.0, ch.y, ch.z), 0.2), p0, p1, p2.lerp(p1, 0.06)], ["UpperChest", sd + "UpperArm", sd + "LowerArm"], prof, col, 30, 16, true, rf)   # omuz kökü gövdeyle gider: kol savrulunca balon yapmaz


## Bacak kalçadan ayak bileğine TAM yapılır (top_y kısaltmak uyluğu boş bırakır, kullanma)
static func legs(k: El, prof: Array, col: Callable, top_y := 99.0, rf := Callable()) -> void:
	for sd in ["Left", "Right"]:
		var m = k.m
		var p0: Vector3 = m._bp(sd + "UpperLeg")
		var p1: Vector3 = m._bp(sd + "LowerLeg")
		var p2: Vector3 = m._bp(sd + "Foot")
		var st: Vector3 = p0 + Vector3(0, 0.05, 0)
		if top_y < st.y:
			st = st.lerp(p1, inverse_lerp(st.y, p1.y, top_y))
		k.tube([st, p1, p2 + Vector3(0, 0.07, 0)], [sd + "UpperLeg", sd + "LowerLeg"], prof, col, 34, 18, true, rf)


## Uyluk borusu kalçada (2026-12-11, kullanıcı "götler yayvan"): borunun yarıçapı kesitin ortalamasından, uyluk tepesinde kaba et / kasık
## noktaları onu büyütüyor (erkek: ön-arka 9 cm, dış yan 6.5 cm) ve yuvarlak boru dış yanda bedenden 2-2.5 cm, kumaş payıyla 4 cm taşıyordu.
## Uyluğun üst kısmında boru merkezi içeri kayar: dış yüz gerçek dış kenara oturur, ön / arka bolluk aynı kalır. NOLEGFIT=1 kapatır.
static func leg_fit(l: Dictionary, V: PackedVector3Array) -> void:
	if not l.get("leg", false) or l.has("off") or OS.get_environment("NOLEGFIT") != "":
		return
	var rad: Array = l["rad"]
	var nb := rad.size()
	var p0: Vector3 = l["p0"]
	var p1: Vector3 = l["p1"]
	var sx: float = l["sg"]
	var kn: float = l["kn"]
	var ab := p1 - p0
	var dis := []
	dis.resize(nb)
	dis.fill(0.0)
	for q: Vector3 in V:
		if q.x * sx < 0.01:
			continue
		var t := (q - p0).dot(ab) / ab.length_squared()
		if t < 0.0 or t > 1.0:
			continue
		var o: Vector3 = q - p0 - ab * t
		if o.length() > 0.13:
			continue
		var bi := mini(nb - 1, int(t * kn * nb))
		dis[bi] = maxf(float(dis[bi]), o.x * sx)
	var offs := []
	for i in nb:
		var s := (float(i) + 0.5) / nb
		var ex: float = float(rad[i]) - float(dis[i]) - 0.004 if float(dis[i]) > 0.02 else 0.0
		offs.append(Vector3(-sx * clampf(ex, 0.0, 0.035) * (1.0 - smoothstep(0.3, 0.5, s)), 0.0, 0.0))
	var sm := []
	for i in nb:
		sm.append(((offs[i] as Vector3) * 2.0 + (offs[maxi(0, i - 1)] as Vector3) + (offs[mini(nb - 1, i + 1)] as Vector3)) * 0.25)
	l["off"] = sm

## Pantolonlu sette kalça biçimi (2026-12-11, kullanıcı "göt normal insan götü olacak"): kalçayı örten katmanlar arkadan tek düz pano
## gibiydi. Arka yüzdeki kumaş köşeleri (bütün katmanlar aynı miktarda, sıra bozulmaz) öne itilerek orta çizgi, yanakların altındaki
## kıvrım ve yanların yuvarlanması verilir. Etek / uzun giysi (bacak arası kumaşla kapalı) atlanır. NOSEAT=1 kapatır.
static func _seat_shape(m, k: El) -> void:
	if OS.get_environment("NOSEAT") != "" or tag != "":   # yeni model: gövdenin kendi kalça biçimi var, kumaşa ikinci kez yanak koymak koca kalça yapıyordu
		return
	var ov: PackedVector3Array = m._sk["ov"]
	var H: float = k.H
	# arkada bacak arası kumaşla kapalıysa (etek, kaftan) dokunma
	for q in ov:
		if absf(q.y - (H - 0.3)) < 0.015 and absf(q.x) < 0.015 and q.z < -0.07:   # bacak borularının orta kesişimi z ±5 cm; etek arkada ~-10 cm
			return
	var y_top: float = H - 0.04
	var y_fold: float = H - 0.165
	for i in ov.size():
		var q: Vector3 = ov[i]
		if q.z >= -0.02 or q.y > y_top + 0.02 or q.y < H - 0.22 or absf(q.x) > 0.2:
			continue
		var ax := absf(q.x)
		var back: float = smoothstep(-0.02, -0.06, q.z)
		var vin: float = smoothstep(y_top + 0.02, y_top - 0.05, q.y)       # belden aşağı gelir
		var crease: float = 0.024 * exp(-pow(ax / 0.022, 2.0)) * vin * (1.0 - smoothstep(H - 0.17, H - 0.21, q.y))
		var fold: float = 0.012 * exp(-pow((q.y - y_fold) / 0.016, 2.0)) * smoothstep(0.015, 0.04, ax) * (1.0 - smoothstep(0.11, 0.15, ax))
		var side: float = 0.016 * smoothstep(0.09, 0.17, ax) * exp(-pow((q.y - (H - 0.08)) / 0.07, 2.0))
		ov[i] = Vector3(q.x, q.y, q.z + (crease + fold + side) * back)
	m._sk["ov"] = ov

## Deneme gövdesi (kollar aşağıda bağlı): gövde kesiti ölçülürken yana sarkan kol / el köşeleri gövde sayılıyordu, kalçada kemer ve
## etek eller hizasına kadar açılıp tepsi gibi duruyordu (2026-12-11 oyuncu "göte bak"). Satır dizininden kol köşeleri çıkarılır;
## kol / bacak boruları köşe dizisinin tamamını kullandığı için etkilenmez.
static func _proto_rows(k: El) -> void:
	var m = k.m
	var segs := []
	for sd in ["Left", "Right"]:
		var p0: Vector3 = m._bp(sd + "UpperArm")
		var p1: Vector3 = m._bp(sd + "LowerArm")
		var p2: Vector3 = m._bp(sd + "Hand")
		segs.append([p0.lerp(p1, 0.45), p1])   # omuz başı gövde kalır (yelek omzu örtsün)
		segs.append([p1, p2])
		segs.append([p2, p2 + (p2 - p1).normalized() * 0.13])
	var V: PackedVector3Array = k.c["V"]
	var rows: Dictionary = k.c["rows"]
	var out := {}
	for r in rows:
		var l := []
		for i in rows[r]:
			var q: Vector3 = V[i]
			var arm := false
			if absf(q.x) > 0.05:
				for sg in segs:
					var a: Vector3 = sg[0]
					var ab: Vector3 = (sg[1] as Vector3) - a
					var t := clampf((q - a).dot(ab) / maxf(ab.length_squared(), 1e-8), 0.0, 1.0)
					if (q - a - ab * t).length() < 0.058:
						arm = true
						break
			if not arm:
				l.append(i)
		out[r] = l
	k.c["rows"] = out

## Kapalı beden katmanı
static func body_layer(k: El, keys: Array, ny: int, na: int, colf: Callable, foldf := Callable()) -> void:
	var rows := []
	var y0: float = keys[0][0]
	var y1: float = keys[keys.size() - 1][0]
	for j in ny + 1:
		var y := lerpf(y0, y1, float(j) / ny)
		var s: Array = El.key_at(keys, y)
		var ro := []
		for i in na:
			var a := TAU * i / na - PI
			var q: Vector2 = El.sup(a, s[1], s[2], s[3])
			var f := 1.0 + (float(foldf.call(a, y)) if foldf.is_valid() else 0.0)
			ro.append(Vector3(q.x * f, y, q.y * f))
		rows.append(ro)
	k.grid(rows, true, colf, func(_i, _j, p): return k.torso_skin(p.y))


# ------------------------------------------------------------------ Shugonin Jūnishi (ref refs/kiyafet/shugonin): koyu iç giysi, sargılı baldır, sarmal gri kolsuz üst, 火 kuşağı
static func _shugonin(k: El) -> void:
	var dk := Color(0.15, 0.15, 0.18)
	var gr := Color(0.47, 0.47, 0.5)
	var ed := Color(0.72, 0.71, 0.68)
	var wh := Color(0.86, 0.83, 0.74)
	var ink := Color(0.13, 0.11, 0.1)
	var N := k.N
	var H := k.H
	var C := k.C
	var ch := k.M(C - 0.03, k.UA * 1.0)
	var wa := k.M(H + 0.12, k.UA * 1.0)
	var hp := k.M(H - 0.04, 0.3)
	var nk := k.M(N + 0.02, 0.09)
	var pad := 0.012
	# iç giysi + dik yaka
	var inner := [[N + 0.075, nk.x + 0.01, nk.y + 0.012, nk.z - 0.012], [N + 0.02, nk.x + 0.018, nk.y + 0.016, nk.z - 0.016], [N - 0.05, ch.x * 0.82, ch.y * 0.8, ch.z * 0.9],
		[C - 0.03, ch.x + pad, ch.y + pad, ch.z - pad], [H + 0.12, wa.x + pad, wa.y + pad, wa.z - pad], [H - 0.09, hp.x + pad, hp.y + pad, hp.z - pad]]
	body_layer(k, inner, 26, 44, func(_i, j, _p): return dk.lightened(0.06) if j < 3 else dk, Callable())
	arms(k, [[0.0, 0.066], [0.42, 0.055], [0.55, 0.052], [0.88, 0.041], [1.0, 0.043]], func(t, a, inside):
		if inside:
			return dk.darkened(0.4)
		var cr := exp(-pow((t - 0.5) / 0.09, 2.0)) * (0.5 + 0.5 * sin(a * 3.0 + t * 34.0))
		return dk.lightened(0.05).darkened(cr * 0.38), func(t, a):   # dirsekte kırışık, omuz altında bolluk
		return 0.09 * exp(-pow((t - 0.5) / 0.08, 2.0)) * sin(a * 3.0 + t * 34.0) + 0.035 * exp(-pow((t - 0.16) / 0.12, 2.0)) * sin(a * 4.0 + 1.0))
	# pantolon: dizde hafif bol, baldır sargılı
	legs(k, [[0.0, 0.114], [0.26, 0.1], [0.46, 0.078], [0.6, 0.061], [1.0, 0.049]], func(t, a, inside):
		if inside:
			return dk.darkened(0.4)
		if t > 0.6:
			return dk.darkened(0.15)   # sargıların altı: turlar arasında koyu çizgi kalır
		var cr := exp(-pow((t - 0.46) / 0.09, 2.0)) * (0.5 + 0.5 * sin(a * 3.0 + t * 30.0))
		return dk.lightened(0.06).darkened(cr * 0.42), 99.0, func(t, a):   # diz kırışığı, sargının üstünde bolluk
		return 0.07 * exp(-pow((t - 0.45) / 0.075, 2.0)) * sin(a * 3.0 + t * 30.0) * (1.0 - smoothstep(0.5, 0.58, t)))
	# baldır ve bilek sargıları: tur tur
	for sd in ["Left", "Right"]:
		var kn: Vector3 = k.m._bp(sd + "LowerLeg")
		var ft: Vector3 = k.m._bp(sd + "Foot") + Vector3(0, 0.07, 0)
		var dl := ft - kn
		for i in 11:
			var t := float(i) / 10.0
			var tone := wh.darkened(0.05 * float(i % 3))
			k.wrap_turn(kn.lerp(ft, lerpf(0.2, 0.98, t)), dl, lerpf(0.069, 0.053, t), 0.0165, 0.012, tone, [[sd + "LowerLeg", 1.0]])
		var el: Vector3 = k.m._bp(sd + "LowerArm")
		var hd: Vector3 = k.m._bp(sd + "Hand")
		var da := hd - el
		for i in 5:
			var t := float(i) / 4.0
			k.wrap_turn(el.lerp(hd, lerpf(0.68, 0.93, t)), da, lerpf(0.046, 0.042, t), 0.012, 0.008, wh.darkened(0.05 * float(i % 2)), [[sd + "LowerArm", 1.0]])
	# üst giysi: omuzdan uyluğa sarmal kesim, sol kanat sağın üstüne biner
	var hem := H - 0.31
	var keys := [[N + 0.005, nk.x + 0.03, nk.y + 0.03, nk.z - 0.03], [N - 0.06, ch.x * 0.98, ch.y * 0.92, ch.z * 1.02], [C - 0.03, ch.x + 0.026, ch.y + 0.026, ch.z - 0.026],
		[H + 0.12, wa.x + 0.03, wa.y + 0.03, wa.z - 0.03], [H - 0.04, hp.x + 0.035, hp.y + 0.03, hp.z - 0.03], [hem, hp.x + 0.085, hp.y + 0.06, hp.z - 0.06]]
	var ny := 62
	var na := 104
	var rows := []
	var angs := []
	var edge_a := []
	var edge_b := []
	var y_top: float = keys[0][0]
	var open_at = func(y: float) -> float:   # yaka açıklığı: boyunda açık, göğüs altında kapanır
		return lerpf(0.5, -0.42, 1.0 - smoothstep(C - 0.12, N, y))
	var fold = func(a: float, y: float) -> float:
		if y < H:   # kuşak altı büzgü, etek ucuna doğru iri dalgalar
			var t := clampf((H - y) / (H - hem), 0.0, 1.0)
			var gather := pow(1.0 - t, 2.0) * 0.042 * sin(a * 17.0 + 0.4)
			return gather + t * t * (0.062 * sin(a * 7.0 + 0.6) + 0.03 * sin(a * 13.0 + 1.9))
		var s := clampf((y - H) / (N - H), 0.0, 1.0)   # kuşağa inen gerilme kırışıkları, omuzdan süzülen kat
		return (1.0 - s) * (0.024 * sin(a * 9.0 + y * 9.0) + 0.01 * sin(a * 19.0 - y * 21.0)) + s * 0.009 * sin(a * 4.0 - y * 24.0)
	for j in ny + 1:
		var y := lerpf(y_top, hem, float(j) / ny)
		var s: Array = El.key_at(keys, y)
		var e: float = open_at.call(y)
		var ro := []
		var ar := []
		for i in na + 1:
			var u := float(i) / na
			var a := lerpf(e, TAU - e * 0.55, u)   # 0 = ön orta; kanat yayı sarılır
			var q: Vector2 = El.sup(a if a < PI else a - TAU, s[1], s[2], s[3])
			var f: float = 1.0 + fold.call(a, y) + 0.05 * smoothstep(0.72, 1.0, u)
			ro.append(Vector3(q.x * f, y, q.y * f))
			ar.append(a)
		rows.append(ro)
		angs.append(ar)
		edge_a.append(ro[0])
		edge_b.append(ro[na])
	var vest_skin = func(p: Vector3) -> Array: return k.cloth_skin(p, hem)
	k.grid(rows, false, func(i, j, p):
		var v: float = fold.call(angs[j][i], p.y)
		var amp := 0.055 if p.y < H else 0.028
		var c0 := gr.darkened(clampf(-v / amp, 0.0, 1.0) * 0.34).lightened(clampf(v / amp, 0.0, 1.0) * 0.1)
		return c0.darkened(0.3) if j >= ny - 1 else c0, func(_i, _j, p): return vest_skin.call(p))
	# yaka şeridi + etek biyesi (kumaşın üstüne binen gerçek şerit)
	var outs_b := []
	var outs_a := []
	for p in edge_b:
		outs_b.append(Vector3(p.x * 0.6, 0.0, maxf(0.4, p.z * 4.0)).normalized())
	for p in edge_a:
		outs_a.append(Vector3(p.x * 0.6, 0.0, maxf(0.4, p.z * 4.0)).normalized())
	k.strip(edge_b.slice(0, ny - 8), outs_b.slice(0, ny - 8), 0.02, 0.006, ed, false, vest_skin)
	k.strip(edge_a.slice(0, ny - 8), outs_a.slice(0, ny - 8), 0.02, 0.006, ed, false, vest_skin)
	var hm := []
	var ho := []
	for p in rows[ny]:
		hm.append(p + Vector3(0, 0.012, 0))
		ho.append(Vector3(p.x, 0.0, p.z).normalized())
	k.strip(hm, ho, 0.014, 0.005, ed, false, vest_skin)
	# 火 kuşağı: kalın, katlı bez
	var by := H + 0.045
	var skey: Array = El.key_at(keys, by)
	var belt := []
	for j in 7:
		var t := float(j) / 6.0
		var y := by + 0.05 - t * 0.1
		var bulge := 0.012 * sin(t * PI) + 0.004
		var ro := []
		for i in na:
			var a := TAU * i / na - PI
			var q: Vector2 = El.sup(a, float(skey[1]) + bulge + 0.009, float(skey[2]) + bulge + 0.012, float(skey[3]) - bulge - 0.012)
			ro.append(Vector3(q.x, y, q.y))
		belt.append(ro)
	k.grid(belt, true, func(i, j, _p): return wh.darkened(0.16) if j in [2, 4] and (i + j) % 9 > 1 else wh, func(_i, _j, p): return k.torso_skin(p.y))
	var zf := float(skey[2]) + 0.03
	var kx := float(skey[1]) * 0.5
	k.tube([Vector3(kx - 0.036, by + 0.012, zf + 0.008), Vector3(kx + 0.036, by - 0.012, zf + 0.008)], ["Hips"], [[0.0, 0.016], [0.5, 0.027], [1.0, 0.016]], func(_t, a, _i): return wh.darkened(0.12 if sin(a * 3.0) < -0.2 else 0.0), 8, 12, false)   # kuşak düğümü
	for sg in [1.0, -1.0]:
		var o := Vector3(0, 0, sg)
		var z: float = (zf if sg > 0.0 else float(skey[3]) - 0.03)
		for st in [[Vector2(-0.55, 0.42), Vector2(-0.28, 0.08)], [Vector2(0.55, 0.42), Vector2(0.28, 0.08)], [Vector2(0.0, 0.85), Vector2(0.0, 0.18), Vector2(-0.62, -0.85)], [Vector2(0.0, 0.18), Vector2(0.65, -0.85)]]:
			var pts := []
			var ou := []
			for q in st:
				pts.append(Vector3(q.x * 0.036, by + q.y * 0.036, z))
				ou.append(o)
			k.strip(pts, ou, 0.0048, 0.0015, ink)
	# kuşak uçları: eteğin üstüne oturan iki kat (havada sallanmaz, kumaşla açılır)
	for e2 in [[kx + 0.012, 0.018, 0.3, 0.036, wh], [kx - 0.026, -0.012, 0.23, 0.03, wh.darkened(0.08)]]:
		var tp := []
		var to := []
		for i in 13:
			var v := float(i) / 12.0
			var y2: float = by - 0.05 - v * float(e2[2])
			var s2: Array = El.key_at(keys, y2)
			var x2: float = float(e2[0]) + float(e2[1]) * v
			var q2: Vector2 = El.sup(asin(clampf(x2 / maxf(0.05, float(s2[1])), -0.9, 0.9)), s2[1], s2[2], s2[3])
			tp.append(Vector3(x2, y2, q2.y * 1.11 + 0.008))
			to.append(Vector3(0.0, 0.0, 1.0))
		k.strip(tp, to, float(e2[3]), 0.005, e2[4], false, vest_skin)


## Kadın göğsü: vücut ızgarasında göğüs hacmi yok (kıyafet düz gövdeye dikiliyordu, önde ortada sivri sırt kalıyordu; kullanıcı 2026-12-10).
## Kıyafet kurulunca gövdenin önündeki her köşe iki göğüs lobu kadar öne itilir: kumaş iki göğsün arasını köprüler, açık ten (V yaka) arada yarığı korur.
## Bütün katmanlar (kumaş, iç astar, kordon, fular) aynı alanla kayar; normaller eğime göre döner.
static func _fem_bust(m, k: El) -> void:
	var ov: PackedVector3Array = m._sk["ov"]
	var on: PackedVector3Array = m._sk["on"]
	var oc: PackedColorArray = m._sk["oc"]
	var N: float = k.N
	var H: float = k.H
	var chm: Vector3 = k.M(k.C - 0.03, k.UA)
	var sc: float = clampf(chm.x / 0.13, 0.8, 1.25)
	var yc: float = N - 0.3 * (N - H)
	var xc: float = chm.x * 0.42
	var A: float = 0.065 * sc
	var sx: float = 0.055 * sc
	var su: float = 0.085 * sc
	var sd: float = 0.045 * sc
	var xl: float = chm.x * 1.08
	var skin: Color = CANON_SKIN
	var fz := {}
	var lobe := func(x: float, y: float, br: bool) -> float:
		var ty: float = (y - yc) / (su if y > yc else sd)
		var gy: float = exp(-ty * ty)
		var ax: float = absf(x)
		var l: float = exp(-pow((ax - xc) / sx, 2.0))
		if br and ax < xc:
			l = maxf(l, 0.9)   # kumaş göğüslerin arasını köprüler
		return A * gy * l
	for i in ov.size():
		var q: Vector3 = ov[i]
		if absf(q.x) > xl or q.y > N or q.y < yc - 0.14 or q.z <= 0.0:
			continue
		var ry: int = roundi(q.y * 100.0)
		if not fz.has(ry):
			fz[ry] = k.M(q.y, k.UA).y
		var f: float = fz[ry]
		var wz: float = smoothstep(f - 0.07, f - 0.025, q.z) * (1.0 - smoothstep(xl * 0.85, xl, absf(q.x)))
		if wz <= 0.0:
			continue
		var c0: Color = oc[i]
		var br: bool = Vector3(c0.r - skin.r, c0.g - skin.g, c0.b - skin.b).length() > 0.06
		var d: float = float(lobe.call(q.x, q.y, br)) * wz
		if d <= 0.0:
			continue
		var e := 0.004
		var dx: float = (float(lobe.call(q.x + e, q.y, br)) - float(lobe.call(q.x - e, q.y, br))) / (2.0 * e) * wz
		var dy: float = (float(lobe.call(q.x, q.y + e, br)) - float(lobe.call(q.x, q.y - e, br))) / (2.0 * e) * wz
		ov[i] = Vector3(q.x, q.y, q.z + d)
		var n: Vector3 = on[i]
		if n.z > 0.0:
			on[i] = (n + Vector3(-dx, -dy, 0.0) * n.z).normalized()
	m._sk["ov"] = ov
	m._sk["on"] = on
