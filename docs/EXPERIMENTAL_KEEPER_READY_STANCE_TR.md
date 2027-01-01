# Kaleci hazır duruşu ve yere inişten kalkma — opt-in hareket deneyi v3

**Lokal dal:** sol/motion-transition-experiment, commit e879ce3, parent 7096e9f, oyun baz 467efb8. Yalnız defenders.gd oyun kaynağı (+45/-7 net diff), test flag'leri ve ayrı QA scripti. İki flag (experimental_ready_stance, experimental_hand_continuity) varsayılan false. Yerel deneyde main, Astra görsel asset/IK, GPU değiştirilmedi. Godot 4.8 headless; hedef 4.7.2 ve gerçek render doğrulaması gereklidir.

## Referans

- FIFA Training Centre: düşük vücut ve kol pozisyonları, diz bükülmesi, açık el ve öne ağırlık; https://www.fifatrainingcentre.com/en/environment/fifa-goalkeeper-training/sessions/goalkeeping-fundamentals-defending-the-goal.php
- FIFA Women's World Cup teknik analiz: iki ayakla zemine iyi temas, hafif bükülü dizler ve hazır eller; https://www.fifatrainingcentre.com/en/game/tournaments/fifa-womens-world-cup/2023/emerging-trends/goalkeeping-saves-and-defending-space.php
- FIFA, yakalama temelinde omuz genişliği, hafif diz fleksiyonu ve ağırlık ön ayakta; https://www.fifatrainingcentre.com/en/environment/fifa-goalkeeper-training/goalkeeping-fundamentals/learning-to-catch.php 
- Ibrahim ve ark. 2019, 10 elit kaleci başlangıç pozu, diz fleksiyonu 62±18°, kalça 63±18°. https://pubmed.ncbi.nlm.nih.gov/30036138/. Diz açısı burada **tam ekstansiyondan fleksiyon = 180° − segmentlerin iç açısı**, iç açı değil. Kinematik proxy, insan kalça açısı veya COM/kuvvet plağı ölçümü değil. Bu değerler tasarım yönü; evrensel hedef değil.

## Değişiklikler

Omuz genişliğinde 0.50m ayak mesafesi korundu. Pelvis .89→.94m yükseltildi, eli .94m yükseklik ve öne .39m hedefe getirildi; mevcut IK dışında yeni rig yok. Gövde öne hafif daha fazla eğildi, beklemede sabit root/ayak, küçük pelvis ağırlık aktarımı. SET başlangıcında pelvis ve lean aynı hazır pozdan geçiş yapar. LAND→RECOVER girişinde mevcut pose basis, pelvis, feet, hands, lean yakalanır; mevcut 0.85s boyunca hazır hedefe interpolate edilir. Glove collider aynı gerçek IK'den güncellenir, ayrı hitbox hareketi yok.

İlk .89m yükseklikteki aday ve .94m yükseltilmiş, recovery düzeltmesi öncesi aday ayrı patch/ölçüm olarak saklandı. İlk aday diz açısını yaklaşık 77°'de tutuyordu; bu nedenle ikinci aday daha hafif bükülmeye yöneldi. 

## Gerçek poz ölçümü (6 sn, 720 örnek, 120Hz; el sürekliliği iki durumda açık)

| Ölçüm | Ready OFF | Ready ON (.94) |
|---|---:|---:|
| Diz fleksiyonu | 74.86–79.66° | 66.38–70.06° |
| İlk gövde öne eğimi | 5.16° | 11.17° |
| İlk el dünyada y | 1.16m | .94m |
| Göğsün altındaki min el mesafesi | 1.6cm | 29.2cm |
| Omuzun önündeki min el mesafesi | 25.2cm | 28.6cm |
| Maks. dirsek dışa taşması | 29.06cm | 16.42cm |
| Min. dirsek omuz altı | 7.25cm | 23.14cm |
| Maks. dünya boot kayması | 10.00cm | 0 |
| Ayak proxy zemin min y | +5mm | +5mm |
| Boot mesh AABB alt zemine mesafe | +9mm | +9mm |
| Pelvis yatay footprint margin x/z | 25/12.5cm | 23.2/12.5cm |
| Glove collider/hand proxy center | 0 | 0 |
| Rig bind hand/boot merkez max fark | 0.21µm | 0.18µm |
| İlk idle→reaction el adımı | 0 | 0 |

Diz/dirsek lokal ve dünya koordinatları, rig center bind ölçümleri ham logda. Support margin pelvis izdüşümüdür; COM veya gerçek ağırlık aktarımı kuvvet ölçümü değil. Boot AABB ve proxy köşeleri y=0 üzerinde, skinned mesh tüm yüzeyi/zemin teması ölçülmedi. 0.9cm boot hover toleransı mevcut iki durumda da aynı. Test numeric gate READY_QA_PASS=true. Görsel ekran görüntüsü yok: bu ortam headless, Xvfb bulunamadı; fotogerçekçilik iddiası yapılmadı.

## 3 gerçek şut A/B, el sürekliliği açık

| Hedef | Ready OFF sonucu | Ready ON sonucu | RECOVER kalça max adımı OFF / raised önce / final |
|---|---|---|---|
| (-3.1,0.4) | gol | gol | 1.51 / 1.56 / 1.54 cm |
| (3.1,1.9) | çeldi | çeldi | 2.25 / 2.45 / 2.44 cm |
| (0,2.1) | çeldi | **tuttu** | 1.42 / 10.04 / .56 cm |

Önemli davranış farkı: yüksek orta şut kurtarış olarak kalıyor, ancak blok/parry yakalamaya değişti; bunu eşit sonuç diye gizlemiyoruz. İlk iki vaka goal/save kind aynı. Raised adayında RECOVER sıçraması yakalandı; actual landing pose harmanlaması bunu 10.04→.56cm düşürdü. Son 3 vakanın glove collider farkı 0, büyük el sıçraması 9.07cm global max (hard bound değil), striker analitik contact 1.91µm ve support drift değişmedi. Geniş şut uzayı, görüntü ve 4.7.2 henüz doğrulanmadı.

## Tekrarlanabilirlik

Final branch üzerinde:
    FK_EXPERIMENT_MOTION=1 FK_EXPERIMENT_READY=0 godot --headless --path . --script tests/studio_ready_qa.gd
    FK_EXPERIMENT_MOTION=1 FK_EXPERIMENT_READY=1 godot --headless --path . --script tests/studio_ready_qa.gd
Aynı iki modda studio_motion_qa, keeper_perception_tests, keeper_upgrade_tests, character_upgrade_tests, playability_tests çalıştırılabilir. Varsayılan legacy için iki flag 0.
Patch 7096e9f üzerine ready-stance-final.patch; test değişiklikleri ready-test-toggle.patch ve studio_ready_qa.gd ayrıca. Godot 4.8 import dosyaları commit'e alınmadı.

## Regresyon

Ready OFF karşılaştırma (.89 temel el sürekliliği açık): 138/138 (43,4,14,77). İlk .89 aday ON: 139/139 (44,4,14,77; bir ekstra conditional dive check). Raised .94 aday (recovery düzeltmesi öncesi) ON: 139/139. İki adayın 18 şut keeper comparison JSON'unun baseline ile birebir aynı olduğu doğrulandı; kolay 2/6, normal 5/6, zor 5/6 kurtarış. Bağımsız yüksek merkez motion vakası farkı yukarıda.

**Final e879ce3 ile aynı recovery varyantı:** keeper perception 44/44, keeper upgrade 4/4, character upgrade 14/14, playability 77/77 = **139/139**. Final keeper-comparison JSON, Ready OFF 18 örnekle byte-identical (2/6,5/6,5/6 kurtarış ve örnek bazlı sonuçlar). READY_QA final commit OFF/ON ikisinde de pass. Üç ayrı fixture'dan yüksek merkez çeldi→tuttu değişimi açıkça korunuyor. Bu sınırlı test başarısı genel gameplay eşdeğerliği veya görsel kalite garantisi değildir. Aday sadece opt-in, gerçek target engine ve renderer doğrulanınca değerlendirilmelidir.
