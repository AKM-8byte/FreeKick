# FreeKick Studio fizik kanıtları v2 — izole araştırma
Baz 467efb86844568dacb1c51cca83ed20b33cee0fe. Üretim, ana dal ve önceki v1 sonuçları değişmedi. Godot 4.8 Linux headless; gerçek motor Jolt kullanılan bağımsız tanılamalar. Ücret/GPU yok.

## Birincil kanıtlar, ölçüm sınırları
- [IFAB Kural 2](https://www.theifab.com/laws/latest/the-ball/): 410–450 g, 68–70 cm çevre, deniz seviyesinde 0,6–1,1 atmosfer basınç. r=.11 m ≈69,12 cm; .43 kg uygun. Arcade .46 kg sınırın üstünde. Basınç henüz dinamik model değil; zemini, topu, basınç ve nemi ölçmek gerekir.
- [Asai vd. 2020, CFD + rüzgâr tüneli](https://www.mdpi.com/2076-3417/10/13/4543), §3.1: belirli altı panelli dönüşsüz topun yaklaşık Cd ölçümleri 0,45@Re124k, 0,15@267k, 0,18@282k. Aynı çalışmanın spinli CFD değerleri (ölçüm DEĞİL) Sp .1/.2/.3 için Cd .28/.34/.36 ve Cs .22/.28/.30. Dönüşsüz koşulda tekrarlanabilirlik hatası subkritikte <%5, üst bölgelerde daha düşük olarak bildiriliyor. Spinli CFD'nin bağımsız ölçümü yapılmadığını ayır.
- [Asai vd. 2007, Sports Engineering](https://people.stfx.ca/smackenz/Courses/HK474/Labs/Jump%20Float%20Lab/Asai%202007%20Fundamental%20aerodynamics%20of%20the%20soccer%20ball.pdf), 22–30 m/s ve 2–10 rev/s tünel koşullarında Teamgeist FRP maketi. Re kritik 2,2–3,0×10⁵ farklı toplar; spin artışı ile Cd ve Cs etkileniyor. Hızlı kavis için Cd≈0,3; Sp=.1'de Cs≈.1. FRP maket, teller ve panel farkları önemli. Tam spin x Re gridi ham sayısal veri erişilebilir değil.
- [Koido vd. 2016, birincil rüzgâr tüneli](https://www.sciencedirect.com/science/article/pii/S1877705816306361). 32 panel/air-motor testleri: Re~3,3×10⁵, Sp~.2 air-type Cs≈.24; Teamgeist'in önceki ölçüm karşılaştırması ≈.29. Motor tipinde Re~2,0×10⁵/Sp~.14 için Cs−.007, Re~2,2×10⁵/Sp~.13 için −.005. Destek mili ve gövde boşluğu veriyi etkiledi. Ters Magnus evrensel bir eşik değil; adayda uygulanmadı.
- [Asai vd. 2020, VICON serbest uçuş](https://www.mdpi.com/2504-3900/49/1/88): 2 üniversiteli oyuncu × 7 şut, 23m, yaklaşık düşey spin ekseni, 100Hz; zamansal ortalama Sp=.18/.22/.34 için Cs=.21/.24/.29. Örnek şutun 18,8→14,7 m/s (1s), 5,8→5,7 rev/s (0,8s), yanal sapma >.7 m, yanal kuvvet ~2→1 N. Ölçüm türevleri, spin ekseni ve geometrik merkez hatası riski; bu üç ortalama bağımsız doğrulama için kullanılamaz çünkü aday bunlara uyarlanmıştır.
- [Goff & Carré 2010](https://eprints.whiterose.ac.uk/id/eprint/98053/): iki hızlı kamera ile deneysel lift katsayıları, önceki drag eğrileri kullanılmış. Tam ham örnekler ve güven aralıkları bu aşamada çıkarılamadı. Bağımsız lift ölçümü sonraki adım için öncelikli.
- [Hong vd. 2010, gerçek vuruş ve akış görselleştirme](https://www.sciencedirect.com/science/article/pii/S1877705810002699): düşük spinli knuckle örneğinde tepe kuvvet yaklaşık 2 N, ortalama frekans 3,5 Hz. Evrensel kesin sınır değil; örnek bağlam. Eski oyun 0,9/1,15 ve 3,5 Hz harmonik karışımı kullanıyor; tek noktayla wake spektrumu doğrulanmış sayılamaz.
- [Dest vd. 2025, doğal çim deney sahası](https://acsess.onlinelibrary.wiley.com/doi/10.1002/csc2.21317): 70 kPa Diadora FIFA onaylı top, 3m drop, 2010–2017, farklı çim boyları. Ölçülen yükseklik .48–1.34 m (%16–44,7), toplam ortalama %34,6; kısa çim %35,8 (CV %13,2), uzun %33,5 (CV %22,6). Görünürde e≈sqrt(h_rebound/h_drop) = .40–.669, ortalama ≈.588. Gerçek darbe restitution değil; hava direnci, deformasyon, nem, basınç ve hız dahil. Açılı çarpışma/sürtünme için bu ölçüm yeterli değil.

## Aday ve nicel karşılaştırma
Aday Cd v1 nonspin Re interpolasyonuna .1/.2/.3 Sp'de +.10/.16/.18 ekler; bu 2020 spinli CFD duyarlılık denemesi ve ayrıştırma varsayımı, ölçümlü gerçek Cd eğrisi değil. Cs VICON noktaları arasında doğrusal, Sp=0'da 0. Ters Magnus yok, sınır dışı hold sabit. Hız/spin paralelse Magnus 0. Spin sönümü örneğe uydurulan exp λ≈0,02174/s; farklı top ve spin koşullarında doğrulanmadı.

Re=327569, 22m/s:
| Sp | Arcade Cd | Aday Cd (varsayım) | Arcade Cs | Aday Cs |
|---:|---:|---:|---:|---:|
| .18 | .0614 | .328 | .1012 | .21 |
| .22 | .0614 | .344 | .1237 | .24 |
| .34 | .0614 | .360 | .1912 | .29 |

Aynı 28 m/s, spin=0, 100 tohum × 120 örnek: Arcade profil etkin wake tepe 3 N, RMS 1,8756 N; salt 2N cap adayı tepe 2 N, RMS 1,6600 N. Yalnız duyarlılık; gerçek 3,5Hz güç spektrumu ve kuvvet kovaryansı doğrulanmadı.

**İzole canlı Jolt uçuşu:** üretim Ball.gd ve ayrı ResearchBall (yalnız test scriptinde). 18,8 m/s yatay, 5,8 rev/s, y=10m (zemin çarpışmasız); 1s sonra Arcade toplam/yatay hız 20,12/17,73, aday 16,06/13,72 m/s; yanal sapma büyüklüğü .951/1,732 m; spin 0,8s'de 4,863/5,701 rev/s. Deneydeki başlangıç yükselişi ve kayıt zamanları verilmediği için **VICON şutunun bire bir reprodüksiyonu değil**. Spin sönümü ayrıca kaynak örneğiyle aynı girildiği için bağımsız başarı iddiası yok.

**3 m canlı Jolt düşürme:** gerçek Ball.gd, üretim geometrisine eşdeğer kutu collider, yalnız geçici profil kopyasında bounce değişti (diğer ayarlar aynı, .46 kg).
| Bounce input | İlk rebound tepe (m) | Görünürde e |
| .32 Arcade | .285 | .308 |
| .40 | .458 | .391 |
| .50 | .727 | .492 |
| .5882 | 1.014 | .581 |
| .65 | 1.241 | .643 |
Gerçek sahadaki 0,48–1,34 m aralığı için .50–.65 aday girdiler uygundur; 0,59 ortalamaya yakın. Bu sadece düşey drop ve o collider ayarı; oyun gerçek çim yüzeyini deformasyon olarak modellemiyor. Bounce ayarının .65 UI sınırı, farklı saha koşullarının tamamını temsil etmeyebilir.

## Temas noktası ve kullanıcı kontrolü
Mevcut `Shot.contact_offset` + `Shot.impact` gerçek vuruş noktasından itki/spin çıkarır. Ancak `Shot.approach` 12 adımda hedefe göre ayak başlangıç yaklaşımını seçer, mükemmel zamanlama `Timing.apply` hedef düzeltmesini (varsayılan .35) ve hız bonusunu (1.08) kalkış öncesi 4 iterasyonda uygular. Uçuşta hedefe çekilme kuvveti yok; yine de kullanıcı saf temas fiziği istiyorsa görünmeyen düzeltme yerine açık başlangıç yönü ve fiziksel ayak hızı/gücü olmalı. İsteğe bağlı Arcade yardımı açıkça etiketlenmeli. Yönlendirme kontrolü nişanın anlamını değiştirebilir, bu nedenle kullanıcı onayı öncesi varsayılanları değiştirmedik.

Üretim Ball.gd ve Shot.impact, aynı ayak hız vektörü (0,3,-16), aynı r=.11 ve 21m başlangıç, y=5m, yardımsız:
| Temas noktası | x geçişi m | y geçişi m | Spin |
| merkez | 0 | 5.411 | 0 |
| sol −60% | +1.298 | 5.392 | (0,-59.35,-11.13) rad/s |
| sağ +60% | −1.298 | 5.392 | (0,+59.35,+11.13) rad/s |
| aşağı −65% | 0 | 6.914 | +7.735 rad/s x |
| yukarı +65% | 0 | 3.905 | −7.735 rad/s x |
Sonuç: simetrik yatay temaslar zıt kıvrım, alt temas merkezden +1.503m daha yüksek, üst temas −1.506m daha düşük. Beşinin tamamı z=0 düzlemini geçti. Bu izole test gerçek vuruş IK'sini çalıştırmıyor, gol sınıfı değil; kullanıcıya doğru fiziksel hissi garanti etmez.

**Sonraki geçit:** gerçek oyuncu/IK temasında farklı x/y temasları, foot_velocity, atış gücü, fizik profili, vuruş adımı kaydedilsin; aynı temas ve ayak hızında nişan/hedef/geçiş düzlemini değiştirmenin serbest uçuşu gizlice etkilemediğini gösteren test; tekrar oynatmada aynı sonuç; gerçek dünya ölçümlü top yörüngeleri ve spinli Cd/Cl/Cs daha geniş örnekleri; farklı doğal çimlerde açılı darbe/rolling; 536 eski test korunmalı. Adayın hiçbir ayarı henüz üretimle bağlanmadı. Yeniden çalışma: script'i ayrı Godot checkout tests/ dizinine kopyalayıp `godot --headless --path . --script tests/studio_physics_evidence_v2.gd`.

Mükemmel zamanlama ek doğrulaması: başlangıç (0, .12, 21), nişan örneği (3,2,0), sağ %60 temas, aynı ayak hızında doğrudan itki yörüngesi z=0'da (-1,333; .506), varsayılan Perfect yardım/bonus sonrası (+.184; 1.029) m. Kalkış itkisindeki fark 1,252 N·s; yardım 0 ve bonus 1.0 iken fark **tam 0**. Bu analitik crossing hesabı, gol veya Jolt sonucu olarak yorumlanmamalı. CONTACT_RESPONSE_PASS=true, süreç çıkış kodu 0.
