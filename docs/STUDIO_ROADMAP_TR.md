# FreeKick Studio — teknik denetim ve yol haritası
1 Ocak 2027 • Kaynak: AKM-8byte/FreeKick, main `467efb86844568dacb1c51cca83ed20b33cee0fe`

## Hedef
Tek bir kaliteli, oynanabilir futbol oyunu ve bağımsız otomatik içerik atölyesi. Oyun ve stüdyo aynı top, kaleci, baraj, IK, ağ ve saha simülasyonunu kullanır. Stüdyo bir görüntü üretim aracı; FPS hedefiyle gerçek zamanlı oynanabilirliği birbirine karıştırmaz. Ana dal korunur. Astra görselleri, Sol Stüdyo ve fizik denetimini bağımsız dallarda yürütür.

## Kodun gerçek durumu
| Mevcut altyapı | Korunacak / geliştirilmesi gereken |
|---|---|
| `game.gd`: antrenman, güç, temas, baraj, sonuç ve zorluk; `goal_crossing` tüm topun geçişini doğruluyor | Studio aynı sahne ve gol kuralını kullanmalı; farklı modlara aynı skor/fizik parametreleri |
| `ball.gd`, `shot_model.gd`, `flight_model.gd`, `knuckle_flight.gd` | Jolt 120 Hz, Magnus/direnç ve knuckle; arcade ayarını koru; kalibrasyon ölçümü ayrı |
| `defenders.gd`, `keeper_perception.gd`, `procedural_player.gd`, `goal_net.gd`, cloth solver | Gerçek tepki ve temaslar; render kalitesi IK/çarpışma dinamiğini değiştirmesin |
| `cinematic_replay.gd`: 60 Hz poz, net ve ses kaydı, yedi kamera, 0,25x; bellek içi | Kalıcı arşiv, sürüm, çekim planı, seçilebilir hız, zaman çizgisi ve 9:16 güvenli kadraj; fizik tekrar hesaplanmasın |
| `scenes/physics_lab.tscn` ve laboratuvar, geliştirici araçları | Kalibrasyon için kullanılabilir; Studio'da gerçek maç sahnesi şart |
| `scripts/main_menu.gd`, `scene_flow.gd`, TR/EN, eğitim | Mevcut OYNA butonu korunup 4 moda dönüşecek; menu ve akış testleri |
| `quality_profile.gd`, `quality_settings.gd`, low/medium/high | Render ölçeği, gölge, MSAA, görsel rig hızı, net yoğunluğu, çim ve tribün detayı zaten var |
| Özgün 16 kemikli üç GLB: 30.162/27.714/27.954 üçgen (striker/keeper/defender), parçalı alternatif model | Daha gerçekçi skinned model ve materyal; gerçek ayak temasları ve ölçekler korunacak |
| `grass.gdshader`: renk/normal/roughness, dünya UV, biçme izleri; 384 koltuk MultiMesh | PBR sahayı iyileştir; yakın çim geometrisi/uzak doku, tribün ve seyirci LOD, özgün çevre |
| `project.godot`: Godot 4.7 hedefi, gl_compatibility, Jolt 120 Hz | Compatibility düşük donanım/web için korunmalı; Forward+ sadece ayrı render işinde deneme, otomatik yükseltme yok |

Kaynaktaki Ekim 2026 test raporu tarihsel kanıt, bugünkü test değildir. 1 Ocak'ta aynı SHA Godot 4.8 Linux headless import başarıyla tamamlandı, script hatası görülmedi. 4.7.2, Windows GTX 1650 Ti, gerçek render ve FPS bu ortamda doğrulanmış değildir. 4.8 import yerel .import metadata değişiklikleri yaptı; ana depoya alınmaz.

## Dört mod
1. **Serbest Antrenman:** mevcut kontroller, güç/temas, farklı konum ve kaleciler, anlık tekrar; kayıtlı en iyi şutları arşive gönder.
2. **Meydan Okuma:** veri tabanlı görevler (17–30 m, farklı açılar, 1–5 baraj, mevcut kaleci zorluğu; puan/süre/deneme). Fizik müdahalesi yok, tekrar oynanabilir. Geçerli şuta görev/puan doğrulaması.
3. **Stüdyo:** tohumlu senaryoları sıraya koy, gerçek şut sonucu, geçerli gol seç, çekim/estetik ölçümleri, arşiv ve işlem kuyruğu, çıktı doğrulaması. Kullanıcı onayından önce sosyal paylaşım yok.
4. **Tekrar Editörü:** oyuncunun gerçek gollerini sakla; kesme, açı, ağır çekim, tempo ve başlık düzenle; sahne verisini değiştirmeden render.

## Aşamalar (ana dal bozulmadan)
- **P0**: Sol kaynak denetimi, gerçek import ve regresyon testleri; Astra görsel karşılaştırma ve varlık kökeni doğrulaması. Her dalın tabanı aynı SHA; farklı özelliklerde çakışmayı önle.
- **P1 Grafik (Astra):** jenerik futbolcu/kaleci skinning, mevcut IK hedeflerine retarget, özgün stadyum ve doku. Ön/son aynı şut, kamera ve ışık. 1080p kareler; gerçek oyuncu/marka, FIFA ve lisanssız materyal yok. Low/Medium/High optik farklarını test et. Oynanabilirlik ve stüdyo ayrı bütçeler.
- **P1 Studio (Sol):** gerçek `detailed_training.tscn`; mevcut `start_kick`, bekleme ve gol kuralı; tohum ve parametreleri kaydet; gerçek başarısız sonuçlar dahil; puanı açıklanabilir yap. Aynı tohumda aynı girdi dizisi, aynı platformda toleranslı sonuç karşılaştırması (motor deterministik olduğu varsayılmaz). Üretim sahnesini değiştirmeyen prototip.
- **P2 Kalıcı tekrar:** sürümlü manifest (commit, motor, seed, fizik profili, şut ayarları, toplama 60 Hz, vuruş/gol zamanı, top/uzuv/net/ses olayları, skor bileşenleri), seçili gerçek gollere disk kaydı. Güvenli boyut sınırı, hatalı kayıt reddi; temiz geçiş ve tekrar testi.
- **P3 Kurgu / render:** kaydedilmiş olay üzerinden yüzey, kamera görünürlüğü, kritik anların kadraja sığması, top kaybı/örtülme ve 9:16 safe zone ölçümü. Kamera başlat/bitir/ivme kuralları; geçerli şuta manuel değerlendirme alanı. Gol skorunun estetik ölçüm vekili olduğu açıkça belirtilir; görsel kaliteyi otomatik kanıtlamaz. Orijinal video 1080×1920/60, Godot ayrı bir Movie Maker süreci ile offline PNG+WAV veya AVI çıktı; FFmpeg ile H.264/AAC MP4, ffprobe doğrulama. Render süresi 60FPS oynanabilirlik değildir. Web sürümünde ağır render olmaması; desktop ana hedef.
- **P4 Oyun arayüzü:** dört giriş, TR/EN dil, challenge senaryo kaynakları, kayıtlarda sürüm ve kullanıcı kontrolü, ilerleme, yeniden başlatma/çıkış. Mevcut eğitim ve kontroller devam. Kullanıcıdan büyük tasarım/mimari onayları önce.
- **P5 QA:** aynı şut parametreleri düşük/yüksek/stüdyo profillerinde fiziksel toleranslar; gerçek birinci oynanış, 4 modun giriş/çıkışı, lisanslar, Windows indirilebilir 1080p ve 9:16 çıktı, performans (median FPS yanında 1% low/frametime ve VRAM). GTX 1650 Ti hedefi low/medium 60 FPS olmalı; ölçülmeden sonuç iddiası yok, gerekirse 30 FPS profil. Native 1080p/60 çıktı yalnız ffprobe ve görüntü kontrolünden sonra hazır. Yayınlar kullanıcının onayıyla.

## İlk görsel varlık seçimi ve lisans
- [MakeHuman/MPFB resmi lisansı](https://www.makehumancommunity.org/about/license.html), [MPFB kaynak lisansı](https://github.com/makehumancommunity/mpfb2/blob/master/LICENSE.md): üretilen temel modeller/çekirdek grafik varlıkları CC0; üçüncü taraf elbise/eklentileri ayrı kontrol. Özgün forma, gerçek kişi benzerliği yok. [Godot kemik retargeting](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/retargeting_3d_skeletons.html).
- [CMU gerçek futbol vuruşları](https://mocap.cs.cmu.edu/search.php?maincat=4&subcat=7), [koşullar](https://mocap.cs.cmu.edu/): 120 Hz kayıt, ticari ürünlerde kullanım izni; ham hareket verisini stand-alone satma yasağı, yeniden dağıtım/bundle koşulunu ayrıca incele. Karma retarget ve ayak IK doğrulaması; penaltı/frikik stili seçimi.
- [Quaternius Universal Animation Library](https://quaternius.com/packs/universalanimationlibrary.html): ücretsiz CC0 alt paketi, locomotion/idle için; uzman futbol vuruşu doğrulanmadı.
- [ambientCG Grass 001](https://ambientcg.com/view?id=Grass+001): CC0; 1–2K oyun, 4K yakın render seçeneği. Mevcut Grass005 PNG'leri için kaynak bildirimi ekle/kanıtla.
- [Poly Haven Stadium 01](https://polyhaven.com/a/stadium_01), [Orlando Stadium](https://polyhaven.com/a/orlando_stadium), [CC0 lisans](https://polyhaven.com/license): HDRI aydınlatma/yansıma; stadyum geometrisi değil. Modüler özgün stadyum geometri, MultiMesh koltuk ve seyirciler.
- [R-LAB stadyum adayı](https://sketchfab.com/3d-models/soccer-stadium-61b7c6e3361b49b1a76c033ff40ea859): CC Attribution olarak indekslendi ama lisans sürümü/gömülü logo durumu henüz doğrulanmadı; kullanma. [Mixamo resmi FAQ](https://helpx.adobe.com/creative-cloud/faq/mixamo-faq.html): oyun ve video ticari kullanıma uygun; ham model/animasyon dağıtımı sınırlı, public repo için alma.
- Kaynağa göre ayrı lisans manifesti (URL, eser adı, yazar, lisans/sürüm, değişiklikler, yeniden dağıtım koşulları); proje MIT lisansı diğer varlıkların lisansını geçersiz kılmaz.

Teknik referans: [Godot Movie Maker](https://docs.godotengine.org/en/stable/tutorials/animation/creating_movies.html), [renderer farkları](https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html), [3B performans](https://docs.godotengine.org/en/stable/tutorials/performance/optimizing_3d_performance.html).

## 1 Ocak 14.02 TRT — yeni yerel doğrulama
- Fizik Sol: 536/536 kontrol (34 fizik/CCD, 22 cloth/knuckle, 360 broadphase, 43 kaleci, 77 oynanış); Godot 4.8 Linux headless. 21 m örnekte tahmin ile Jolt 0,45–4,66 cm fark; gerçek sahayla kalibrasyon değil.
- Ana denetim checkout: oyun 75/75, geliştirici araçları 37/37. Sinematik ilk çalıştırmada yerel dil İngilizce olduğu için Türkçe istatistik bekleyen test başarısız; Türkçe locale ile **40/40**. Menü 754/755; eski test sütunun 1. çocuğunun PLAY olacağını varsayıyor, yeni eğitim düğmesi bu konuma eklenmiş. Bağımsız gerçek sahne kontrolünde ilgili PlayButton metni İngilizce PLAY. Test seçicisi güncellenmeli, üretim menüsü arızası olarak raporlanmamalı.
- Fizik adayları: değişebilir top yarıçapıyla spin normalize ederken sabit yarıçap kullanımı; hava direncinin gerçek veri ile ayrı profil kalibrasyonu; ölü yaprak kuvvetinin 2 N fonksiyon sınırından sonra profil çarpanı ile 3 N'a çıkması. Hiçbiri bu aşamada değiştirilmedi.
