# Kaleci ve şutör animasyonu — kontrollü birleşik deney

Ana dal baz 467efb8. Üç deneysel bayrağın varsayılanı false: `game.experimental_shooter_motion`, `defenders.experimental_hand_continuity`, `defenders.experimental_ready_stance`. Bunlar Inspector'dan açılabilir. Asıl oyun varsayılanları korunur. Grafik modeli değiştirilmez.

Godot 4.8 Linux headless bağımsız doğrulama:
- Eski ve yeni bekleme pozu: iki READY_QA_PASS; ayakların 6 sn idle kayması 0.10→0 m; diz fleksiyonu 74.86–79.66°→66.38–70.06°, el ~29.2cm göğsün altında, eldiven-collider farkı 0.
- Yeni keeper perception 44/44, 18 eşlenik şutta kurtarış dağılımları 2/6, 5/6, 5/6.
- Şutör testinde 57/57, 5 eşlenik şutta log hassasiyetinde 0.00000000 m yörünge farkı. İlk torso adımı 8.06→0.14cm, follow-through boot adımı 22.7–25→0.31–0.35cm.
- Birleşik üç bayrak ON, 3 gerçek şut; 1 gol, 1 çeldi, 1 tuttu. Eldiven/IK merkez farkı 0; 4 analitik temas hatası ≤1.91 µm, tümü fırlatıldı; en büyük el adımı 9.07cm ve en büyük kalça recovery 2.44cm. Bu üç tanılama vakasında duvar collider'ları kasıtlı kapatıldı. Daha geniş 18 şut testinde aktif kaleci çalışıyor; genel eşdeğerlik ve gerçekçilik kanıtı değildir. READY OFF'ta ayrı yüksek merkez şutta çeldi olan sonuç ON'da tuttu; davranış farkı gizlenmedi. Kalecinin READING sırasında yere yakın ayaklar toplam yatay hareketi 24–69cm hâlâ açık konu (idle sıfır ayrı ölçüm). Gerçek grafik/skin, 4.7.2, Windows ve FPS testi henüz yok. Mevcut görsel Kicker rig referansında 3.756mm sapma mevcut; Astra rig çalışmasında tekrar denetlenmeli.

```sh
godot --headless --editor --path . --import
FK_EXPERIMENT_MOTION=1 FK_EXPERIMENT_READY=1 godot --headless --path . --script tests/studio_ready_qa.gd
FK_EXPERIMENT_MOTION=1 FK_EXPERIMENT_READY=1 FK_EXPERIMENT_SHOOTER=1 godot --headless --path . --script tests/studio_motion_qa.gd
godot --headless --fixed-fps 120 --path . --script tests/shooter_motion_tests.gd
```
Rapor: EXPERIMENTAL_KEEPER_READY_STANCE_TR.md, EXPERIMENTAL_KEEPER_HAND_CONTINUITY_TR.md, EXPERIMENTAL_SHOOTER_RESULTS_TR.md; birleşik ölçüm docs/research/combined-motion-root-check.txt. Üretim varsayılanını değiştirmeden görsel test ve kullanıcı kararı için ayrı dal.
