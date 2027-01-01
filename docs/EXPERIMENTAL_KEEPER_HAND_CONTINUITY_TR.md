# Kaleci hareket sürekliliği opt-in deney v2

Yerel branch sol/motion-transition-experiment (7096e9f), baz 467efb8. Tek oyun dosyası defenders.gd +26 satır. experimental_hand_continuity=false varsayılan, experimental_hand_speed=9.6 m/s. Bu sayı biomekanik ölçüm değil mühendislik başlangıç denemesi. Motion-v1 kaynakları ve önceki testler korunmuştur. Ana dal ve Astra asset/IK değiştirilmedi, push yapılmadı. Godot 4.8 headless, hedef 4.7.2'de ayrıca doğrulanmalı.

Her active keeper physics adımı öncesinde son çözülen el dünya konumları alınır. Mevcut READING/SET/DIVE/LAND/RECOVER davranışı hedefi çözer. Yeni hedefin gerçek el hareketi hız sınırını aşarsa, önceki konumdan aday ulaşılabilir konuma doğru adım sınırlanır, mevcut procedural IK yeniden çözülür. Ardından aynı glove collider, replay hand target ve held-ball güncellenir. Ayrı görünmez collider, hedefe yönelen kuvvet veya kaleci algısı bypass yok. Ulaşılamaz konuma IK projeksiyonu nedeniyle gerçek dünya hız sınırı kesin garanti değildir.

## Fizik adımı ölçümü

120 Hz simülasyon, aynı 3 şut, 600 fizik örneği/koşu:

| Hedef | Sol el max adım OFF→ON | Sağ el max adım OFF→ON | Sonuç OFF→ON |
|---|---:|---:|---|
| -3.1,0.4 | 74.32→9.07 cm | 64.55→8.00 cm | gol→gol |
| 3.1,1.9 | 70.14→8.00 cm | 79.88→8.00 cm | çeldi→çeldi |
| 0,2.1 | 81.51→8.00 cm | 76.95→8.00 cm | çeldi→çeldi |

Global maksimum 81.51→9.07cm (%88.9 azalma). Glove proxy/collider dünya merkez farkı 0m; exact striker contact dört noktada <=1.91µm iki modda aynı; support ankle <=7.5nm; fiziksel sonuçlar, temas dizileri ve gövde ölçümleri aynı. Sol el 9.07cm örnek, 8cm hareket hedef sınırından IK projeksiyonu nedeniyle yüksek. Phase geçişi büyük sıçramaları ortadan kalktı, hız/ivme ve deri mesh animasyonunun fotogerçekliği değerlendirilmedi.

Şutör runup, ayak kayması, visual rig hatası bu tek amaçlı adayda değişiklik yapılmadı (Astra ile bağımsız kalmak için). İyileştirme adayını video ve geniş örneklerden sonra etkinleştir.

## Tekrar

Temiz bazda git apply keeper-motion-experiment.patch ve git apply test-toggle.patch. studio_motion_qa.gd dosyasını tests/ klasörüne kopyala. İki modda karşılaştır:

    FK_EXPERIMENT_MOTION=0 godot --headless --path . --script tests/studio_motion_qa.gd
    FK_EXPERIMENT_MOTION=1 godot --headless --path . --script tests/studio_motion_qa.gd

Dört mevcut testte aynı flag uygulanabilir: keeper_perception_tests, keeper_upgrade_tests, character_upgrade_tests, playability_tests. Mevcut assert'ler kaldırılmadı. Test kayıtlarını ayrı user data ve ayrı checkout'ta çalıştırmak daha temiz; bu koşuda aynı test-output/physics/keeper-comparison.json iki perception koşusu tarafından yazılabilir, per-case JSON sonuçları güvenle ayırt edilemez; stdout toplu sonuçları korunur.

## Sonuçlanmış regresyonlar

| Suite | OFF | ON |
|---|---:|---:|
| Keeper perception | 43/43 | 43/43 |
| Keeper upgrade | 4/4 | 4/4 |
| Character upgrade | 14/14 | 14/14 |
| Playability | 77/77 | 77/77 |
| Toplam | 138/138 | 138/138 |

Keeper perception eşlenik 18 şut özetleri: kolay 2 kurtarış/4 gol, normal 5/1, zor 5/1; her iki modda aynı. Keeper upgrade 10 ayrıntılı vaka + uzak köşe testinde değişiklik yok: düşük 5/5 çeldi, kavisli 0.9m hedef kurtarılmadı, 1.5 ve 2.2 tuttu, 3.0 ve 4.0 blokladı ancak gol/başarı kriteri geçmedi. Uzak güçlü köşe gol olmaya devam ediyor. Gerçek aynı 3 hareket vakasının temas dizileri ve gol/kurtarış türleri birebir aynı. Bunlar sınırlı deterministik fixture'lar; bütün şut uzayı veya animasyon kalitesi hakkında genel garanti değildir.

Aday yalnız izole opt-in dalında kullanılabilir; varsayılan değiştirme ve ana dala birleştirme önerilmeden önce gerçek 4.7.2 ve görsel oynanış/render kontrolü gerekir. 
