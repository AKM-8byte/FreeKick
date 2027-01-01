# FreeKick hareket kalitesi: ölçüm v1

**Kapsam:** 467efb8 kodu, izole Godot 4.8 headless (hedef 4.7.2). Orijinal kaynaklar değişmedi. Gerçek Game.new ve aktif Jolt, normal kaleci, duvar çarpışmaları test için kapatıldı, 21m, güç .65, üç merkez temas şutu. 120Hz efektif adım (480Hz, zaman ölçeği 4), her koşu 600 örnek. Bu görsel render/animasyon estetik değerlendirmesi değildir.

| Hedef | Kaleci elinin en büyük adım hareketi | READING yere yakın ayakların toplam yatay hareketi | RECOVER kalça maksimum adım | Sonuç |
|---|---:|---:|---:|---|
| (-3.1,.4) | 74.3 cm | 69.1 cm | 1.51 cm | ağ |
| (3.1,1.9) | 70.1 cm | 25.4 cm | 2.25 cm | çeldi |
| (0,2.1) | 81.5 cm | 23.7 cm | 1.42 cm | çeldi |

- Her örnekte eldiven collider merkezi ile procedural el merkezi aynı (0m hata). Bu, fizik motorunun subframe temasını veya deri mesh ile eldiven geometrisinin tamamını doğrulamaz. Kaleci büyük el sıçramalarında collider da sıçrar.
- El sıçraması ilk READING tahmini (0.233s), ilk SET adımı (0.375–0.533s), ilk DIVE adımı (0.45–0.608s) ile eşleşir. 0.7m/8.33ms ~84m/s, görünür yapay sıçrama riski; SET hedefleri doğrudan sıfırlanıyor.
- Ayak kayması göstergesi, her iki ayağın art arda iki örnekte boot merkezi y<.075 m iken yatay hareketinin toplamı. Gerçekte sabit yere basılı oluşunu kuvvet plağıyla ölçmüyor; adım patenleşmesi şüphesi işaretidir.
- Şutörün sabit destek ayak proxy ayak bileği hedef hatası ~7.5e-9m; bunu koru. İlk runup adımında gövde 8.06cm sıçrıyor, bazı ara adımlarda 4.4cm. Şut ayağı maksimum 12.77cm/8.33ms; ancak gerçek foot velocity ~16m/s olduğundan tek başına hata değil.
- Gerçek vuruş ilanı 1.433333s; planlanan 1.428s; sonraki örnek ayakkabı ucunun noktaya uzaklığı 8.12cm, en yakın komşu örnek 4.65cm. Ayrı testte üretim animate_kick tam analitik t=1.428s çağrıldı: merkez, sağ .6, alt .6, üst .6 için toe proxy hatası <=1.91µm ve top her kez fırlatıldı. Dolayısıyla temas çözümü mevcut, replay/render için kesin temas örneği ayrı saklanmalı. Fiziksel çarpışma süresi ölçülmedi; kod tek impulse uygular.
- Mevcut character_upgrade 14/14, keeper_upgrade 4/4 (5/5 düşük şut, 2/5 kavisli şut kurtarıldı). Timing/progression/rig 44/45: Kicker görsel bone toe 3.756mm hata, kabul <2mm; invisible reset Kicker, rig_ik_weight=.9; Keeper ve WallPlayer0 ağırlık=1 ve hata <.25µm. Ağırlık sebep adayı, henüz nedensel test yok. Bu hata Godot 4.8 bazında mevcut; Astra entegrasyonu için başlangıç referansı, yeni regresyon sayılmaz. Gerçek skin mesh yüzeyini değil bone-bind toe referansını ölçer.

## En değerli 3 küçük değişiklik ve kabul

1. Kaleci fazları arasında mevcut elleri yeni hedefe süreli Hermite/ease ile taşı; bounded el adım hızı (ilk mühendislik sınırı, biyolojik kanun değil: 120Hz'de <=0.08m/step, tüm faz sınırları dahil). Collider'ı aynı gerçek IK pozundan eşle; bağımsız görünmez collider hareketi yapma. Kurtarış sayısı ve algı gecikmesi için eski testleri yeniden çalıştır. Yüksek/alçak dalışlarda karşı taraf ayağından başlayıp diğer ayağın itişini takip ettiren poz geçişi önerilir; kalça balistik yörüngesini koru.
2. Şutör ve kaleci için yere basma fazı explicit world anchor, swing heel/toe geçişi, temas bitmeden ayağı yerden kaydırma. Şutörde ilk idle/runup pozunu 0.08–0.12s harmanla; support anchor mevcut doğrulukla kalsın. Test: planted boot yatay sapma <=2cm/faz; gövde ilk adım <=3cm; mevcut ayağın analitik top temas hatası <2mm.
3. Görsel rig/tekrar: Kicker temasındaki weight ve bone bind'i gerçek görünür vuruşta doğrula; IK weight 1 temasta deneyip mevcut tasarımı kıyasla (Astra ile ortak karar). 60FPS export için tam temas sinema örneği, 120Hz fizik kayıt ve ball strike zamanının açık etiketi. Test: rig toe error <2mm, glove proxy-collider <2mm, gerçek görsel eldiven yüzeyi ayrıca kare görüntüsünde kontrol; kare enterpolasyonu fiziksel temas anını geçişte uçurmasın. Kaleci land/recover ve şutör follow-through ayak/gövde kesintileri için replay frame continuity kontrolü.

## Birincil biyomekanik dayanaklar

- Inoue ve ark. 2014, 12 oyuncu ölçümü: destek dizinin ilk bükülmesi şoku emer, ardından diz açılması vuruş bacağı hızına ve pelvis dönmesine katkı verir. https://pubmed.ncbi.nlm.nih.gov/24575753/
- Ibrahim ve ark. 2019, 10 elit kaleci: dalış karşı taraf bacağı COM hızına yatay 2.7±.1 vs 1.2±.1m/s, dikey 3.1±.3 vs .4±.2m/s katkı; düşük ve yüksek dalış momentumları farklıdır. https://pubmed.ncbi.nlm.nih.gov/30036138/
- Ibrahim ve ark. 2020, sıralı itişler karşı taraf ve sonra aynı taraf, tek eşzamanlı itiş değil. https://www.frontiersin.org/journals/sports-and-active-living/articles/10.3389/fspor.2020.00013/full

Bunlar referans yönleri; projeye doğrudan evrensel hız sabiti olarak geçirilmez. Kamera görsel değerlendirmesi ve lisanslı mocap asset seçimi yapılmadı.

## Tekrar

Testleri aynı checkout'un tests/ klasörüne kopyala:
`godot --headless --path . --script tests/studio_motion_qa.gd`
`godot --headless --path . --script tests/studio_rig_probe.gd`
İlki ölçüm scripti ve exit0 gözlem raporu, ikinci mevcut testin yalnız log eklenen kopyası ve mevcut hatada exit1. Oyun dosyalarına, Astra dalına, ana dala veya GitHub'a yazılmadı.
