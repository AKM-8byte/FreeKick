# Aday fizik profili v1 — izole sayısal deney

Bu dosyalar baz 467efb86844568dacb1c51cca83ed20b33cee0fe üstünde, ayrı geçici proje kopyasında Godot 4.8 Linux headless ile çalıştırıldı. Üretim dosyaları/dal, ana oyun ve önceki denetim değişmedi; GPU veya ücretli işlem yok. Aday profil JSON veri taslağı, geçerli Godot Resource/oyun profili değildir.

## 1. Yarıçap ve spin

Eski formül temas ofsetini sabit .11 m ile bölüyor. Aday, gerçek r ile normalliyor, doğru boyutlu ince küresel kabuk atalet yaklaşımı I=(2/3)mr² kullanıyor. Aynı ayak hızı, bağıl temas, aktarılmış itki ve kütlede (spin sınıra takılmadığı sürece) ω ∝ 1/r; sabit r'de ω ∝ 1/m. Eski .43 kg itki çarpanı/sürtünme katsayıları deneysel olarak doğrulanmış değiller. Varsayılan r=.11, gövde kütlesi .46 ve eski itki kütlesi .43'te eski davranışı korumak için aktarım çarpanını 1,78295 ile ölçekledik; bu eşdeğerlik kalibrasyonu, kayma veya gerçek top ölçümü değildir.

**60 karşılaştırma:** 5 yatay temas × 4 düşey temas × 3 ayak hızı (10,16,20 m/s). Varsayılanda itki maksimum farkı 0 N·s, spin maksimum farkı 0,000003932 rad/s, knuckle farkı 0. İdeal yakınlık. Test sınırı ≤1e-4 rad/s.

| Top r (m) | Eski spin (rad/s) | Aday spin (rad/s) |
|---|---:|---:|
| .08 | 35.97 | 68.00 |
| .11 | 49.45 | 49.45 |
| .15 | 67.44 | 36.27 |

Sabit .11 m ve m=.41/.43/.45/.46 kg: 55,49/52,90/50,55/49,45 rad/s. Adayda r × spin ≈5,44 m/s ve m × spin ≈22,749 kg·rad/s sabit. .08/.15 m stres örnekleri IFAB dışı; kural önerisi değil.

[IFAB Kural 2](https://www.theifab.com/laws/latest/the-ball/) maç topunu 410–450 g ve 68–70 cm çevreyle sınırlar; aday .43 kg ve r=.11 m (69,12 cm). Mevcut oyunun 460 g Arcade varsayılanı değişmemeli.

## 2. Drag adayı

[Asai vd. 2020 §3.1](https://www.mdpi.com/2076-3417/10/13/4543) belirli altı panelli topun dönüşsüz rüzgâr tüneli Cd ortalamalarını yaklaşık .45 (Re=124.000), .15 (kritik Re=267.000), .18 (Re=282.000) olarak raporlar. Bu makalenin ayrı CFD ortalamaları .39/.19/.14 ile karıştırmadık. Ham deney verisi değil, yayındaki yuvarlatılmış özet noktaları kullandık.

F_drag = -½ρπr²Cd(Re)|v|v; Re=ρ|v|2r/μ. ρ=1,225 kg/m³, μ=1,81e-5 Pa·s standartlaştırılmış referans varsayımları. Bu üç nokta arasında doğrusal interpolasyon, dışta uç değeri sabit tutma bizim seçimimiz. 26 m/s ve r=.11 m'de Re≈387.127, ölçüm ankrajı üstüne çıktığından Cd=.18 değeri kesin ölçüm değil. Panel, spin, hava, irtifa, rüzgâr kaynaklı değişkenlik, ayrı doğrulama gerekli.

| Hız m/s | Arcade drag N | Aday drag N |
|---|---:|---:|
| 10 | .143 | .926 |
| 20 | .572 | 1.676 |
| 26 | .967 | 2.833 |
| 30 | 1.287 | 3.772 |

## 3. 21 m uçuş hassasiyeti

Sabit başlangıç 0,12 m mertebe, 26 m/s, 15° yükseliş, 21 m, 120 Hz sayısal entegrasyon, 0/40/80 rad/s düşey eksen spin. Yerle temasa kadar, engel/kaleci/IK/temas modeli olmadan, mevcut Magnus ve spin sönümü aynen tutulur. Aday drag'ı karşılaştırmak için önce .46 kg sabit; ardından IFAB uyumlu .43 kg aday. x negatif kıvrılma yönünü gösteriyor; herhangi bir gol geçerliliği iddia edilmez (ölçüm z=0 düzleminde, oyun tam-top eşiği z=-r farklı).

| Spin | Model | Süre s | Çizgi hız m/s | x m | y m |
|---:|---|---:|---:|---:|---:|
|0|Arcade|.865|23.59|0.000|2.126|
|0|Drag|.924|20.87|0.000|1.782|
|0|Drag + .43 kg|.931|20.60|0.000|1.743|
|40|Arcade|.866|23.59|-1.071|2.123|
|40|Drag|.926|20.87|-1.117|1.777|
|40|Drag + .43 kg|.933|20.60|-1.201|1.737|
|80|Arcade|.871|23.59|-2.159|2.114|
|80|Drag|.932|20.85|-2.254|1.761|
|80|Drag + .43 kg|.939|20.58|-2.426|1.717|

Sadece drag değişimi: uçuş +59–61 ms; çizgi hızı -2,72–2,73 m/s (≈9,8 km/saat), 40/80 spin ilave yatay kıvrım 4,60/9,48 cm, yükseklik yaklaşık -34–35 cm. .43 kg eklenince +66–69 ms, -2,98–3,00 m/s, ilave kıvrım 13,0/26,7 cm, yükseklik -38–40 cm. **Spinli sonuçlar gerçek-top kalibrasyonu değil:** dönüşsüz drag üzerine mevcut Arcade Magnus eklendi. Bu ölçüm başlangıç hızını/spinini sabit tutar; gerçek ayak itki/kütle bağımlılığı ayrı maç içi test ister.

120→240 Hz A/B farkı her üç adayda zaman <0,001 s, hız <0,005 m/s, x <0,016 m, y <0,025 m. Test kapıları (2 ms, .02 m/s, 3 cm) geçti. Bu örnekler dışında hata garantisi değildir.

## 4. Güvenli sıradaki karar

- Yarıçap/spin değişikliği ayrı laboratuvar profiliyle sınanabilir; 60 koşuldaki varsayılan eşdeğerlik, artık atalet ölçümünün oyunda tamamlandığını göstermez.
- Aday kütle/drag'ı ana profile otomatik uygulamak yerine mevcut Arcade ve deneysel aday A/B yapın. Yükseklik farkı ~38 cm bile üst köşe/kaleci dengesi ve otomatik gol üretimini hissedilebilir etkiler.
- Sonraki adım (onaydan sonra): canlı Jolt sahne matrisi / gol ve kaçırma sınıfları, aynı tohumlar, 120 Hz/30–60–144 FPS, 536 eski kontrol, gerçek ölçüm veri seti, oyun kontrolleri ve çarpışmalar. Spinli aerodinamiğe ait bağımsız Cl/Cs ve Cd doğrulaması olmadan yeni realist profili yayınlamayın. UI ve default ayar değişikliklerini bu araştırma kapsamına almayın.

Yeniden çalıştırma: `studio_physics_profile_candidate.gd` dosyasını temiz FreeKick kopyasının `tests/` dizinine koyup `godot --headless --path . --script tests/studio_physics_profile_candidate.gd` çalıştırın. Çıktılar `candidate-measurements.txt`; taslak `experimental-profile.json`.
