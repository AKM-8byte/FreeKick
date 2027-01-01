# FreeKick Studio: fizik başlangıç ölçümü

Baz: FreeKick main 467efb86844568dacb1c51cca83ed20b33cee0fe. Testler ayrı temiz proje kopyasında, Godot 4.8 stable Linux headless. Üretim kaynakları veya ana dal değiştirilmedi. Projenin hedef motoru 4.7.2, Windows ve Web bu çalışmada doğrulanmadı.

## Kontrol sonuçları

| Küme | Başarılı |
|---|---:|
| Fizik ayarları ve kesintisiz çarpışma (CCD) | 34/34 |
| File / ölü yaprak / kaleci tutuşu | 22/22 |
| File hızlı aday taraması ve tam tarama karşılaştırması | 360/360 |
| Kaleci algısı | 43/43 |
| Oynanabilirlik | 77/77 |
| Toplam | 536/536 |

Kaleci eşleştirilmiş altı şut setinde Kolay 2/6, Dengeli 5/6, Zor 5/6 kurtardı. İkinci ve üçüncü zorluk arasında bu küçük sette ayrım görülmedi; oyun geneline yayılabilecek başarı oranları değil. File solver CPU süresi eşzamanlı testler altında ölçüldüğünden FPS kıstası olarak kullanılamaz.

Tanılama: `studio_physics_diagnostic.gd` dosyasını projenin tests klasörüne kopyalayıp `godot --headless --path . --script tests/studio_physics_diagnostic.gd` çalıştırın. Çarpışmasız 21 m testinde 26 m/s boylamsal başlangıç hızı ve 2 m/s yükselişle, 0 / 40 / 80 rad/s spin için uçuş tahmini ile gerçek 120 Hz Jolt geçişi farkı 0,45 / 2,33 / 4,66 cm oldu. Bu yalnızca ortak modelin üç testteki sayısal tutarlılığıdır; gerçek saha ölçümü değildir.

## Bulgular ve önerilen sıra

1. **Önce referans sonuçlarını kilitle.** Stüdyo tam oyun şutunu, mevcut IK temasını, kaleci, baraj ve fileyi çalıştırsın; golü net temasından değil mevcut tam-top çizgi geçişinden alsın. Tohum, top profili, mesafe, vuruş açısı/gücü/teması, zamanlama yardımının açık olup olmadığı ve kaleci zorluğu kaydolmalı. Sürekli yeniden simüle etmek yerine kazanan şutun fizik/poz kayıtlarını tekrar için sakla. Mevcut gol denetimi, tam topun çizgiyi geçmesi ilkesiyle uyumlu; direk yakınında geometri/tolerans ayrı test edilmeli. [IFAB Kural 10](https://www.theifab.com/laws/latest/determining-the-outcome-of-a-match/).
2. **Mevcut Arcade değerlerini koru; ayarlanabilir yarıçapı izole olarak ele al.** `contact_offset` etkin yarıçap kullanırken `impact` normalize ederken sabit 0,11 m ve sabit ataleti kullanıyor. Aynı %50 yan temas ve aynı ayak hızıyla r=.08/.11/.15 m için 35,97/49,45/67,44 rad/s çıktı. Varsayılan 0,11 m yaklaşık 69,1 cm çevreye denk gelir ve IFAB aralığında. 460 g varsayılan, 410–450 g maç aralığının 10 g üstünde. Sürüm değiştirmeden önce editör profili testleri ekle; gerçekçi aday kütle ~430 g olabilir, Arcade varsayılanı değiştirilmesin. [IFAB Kural 2](https://www.theifab.com/laws/latest/the-ball/).
3. **Aerodinamiği gerçekçi yapmak ayrı onaya ve A/B'ye bağlı.** `flight_model.gd` sabit katsayılı v² direnç ve `spin × velocity` çekirdeği kullanır. Aynı 0,11 m yarıçap ve 1,225 kg/m³ referans hava yoğunluğunda eşdeğer Cd .0614. Bir çalışmanın belirli topunda ölçülen dönüşsüz değerler yaklaşık .45 (Re 124k) ve .18 (Re 282k); yazarların CFD değerleri .39/.19/.14. Bunlar evrensel değil ve deponun JSON'u bağımsız ham veri değil. İleride ayrı sürümlü laboratuvar profili, önce drag ve ardından boyutsuz spin oranına göre Magnus, yayımlanmış veriyle karşılaştırma düşünülebilir. Doğrudan .18'e geçmek güç önerilerini, hedef çözümünü ve kaleci dengesini etkiler. [Asai vd. 2020](https://www.mdpi.com/2076-3417/10/13/4543), [oluk/panel etkisi](https://www.mdpi.com/2076-3417/10/17/5877).
4. **Ölü yaprak ve kaleci dosyalarını komple değiştirmeyin.** Ölü yaprak fonksiyonu 2 N sınır koysa da canlı top bu çıkışı profil 1,5 ile çarpar; örneklenen 100 tohumda sonuç tepe 3 N. Gerçek bir çalışmada ~2 N tepe ve ~3,5 Hz ortalama raporlandı; bu genel zorunlu fizik sınırı değildir. Mevcut oyun için cap farklılığı belgelenmeli. Referans profilde örnek tohum setiyle lateral sapma ve kısa zaman spektrumu kontrol edilebilir. Kaleci zorluğu için tek küçük set yerine önceden sabitlenmiş farklı tohum/mesafe/açı/şut tipi matrisi; gecikme, kurtarış ve gol dağılımı. [Hong vd. 2010](https://www.sciencedirect.com/science/article/pii/S1877705810002699).
5. **Önerilen kabul kapısı (henüz hedef):** mevcut 536 doğrulama tekrar yeşil, Arcade altın şut sonuç sınıfları değişmesin, aynı tohumda aynı derlemede 30/60/144 FPS gerçek Jolt iz farkı <5 mm (mevcut test yalnız bir 30/144 ölü yaprak örneğini kapsıyor), top/ayak teması tek itki, 130 m/s file testleri kayıpsız. Hava modeli adayı için uçuş süresi, çizgi hızı, kıvrılma, zıplama yüksekliği ve kaleci kurtarışlarını karşılaştır. Ağır çekim ve grafik kalitesi fizik adımını değiştirmesin. İşleme hızı ve geçerli gol oranı ayrı raporlansın.
