# FreeKick Studio: otomatik şut / gerçek tekrar (v0)

Bu ilk aşama bağımsız bir **geliştirici komutudur**; ana menü, görseller,
oyuncu kontrolü, file, kaleci ve fizik kodu değişmez. Gerçek antrenman sahnesi
aynı Jolt 120 Hz ayarlarıyla çalışır. Sahada fiziksel gol oluşmazsa otomasyon
gol üretmiş gibi davranmaz. Gol çıkmayan bir seri de geçerli sonuçtur.

## Çalıştırma

Godot ile projeyi bir kez içe aktarın. Var olmayan bir çıktı dizini verin:

```sh
godot --headless --editor --path . --import
godot --headless --fixed-fps 120 --path . --script scripts/studio/run_batch.gd -- --seed 2027 --trials 16 --top 3 --out user://studio-a
godot --headless --fixed-fps 120 --path . --script scripts/studio/run_batch.gd -- --seed 2027 --trials 16 --top 3 --out user://studio-b
godot --headless --path . --script tests/studio_batch_tests.gd -- user://studio-a user://studio-b
```

`--trials` 1–500, `--top` 1–10, `--seed` 0–2147483647 aralığında. Mevcut
dizin üzerine yazılmaz. Seed, şut parametrelerini ve knuckle başlangıcını
sabitler; farklı Godot sürümü, fizik profili veya cihazda aynı bitlerin
çıkması beklenmez. İş yükü CPU yoğun olabilir; 16 ile başlayın.

## Çıktı

- `report.json`: oyunun gerçek sonucu (gol, kurtarış, baraj, direk, kaçtı,
  zaman aşımı), uygulanan girişler, kaleci seviyesi, fizik profili, başlangıç
  hızı, dönüş, temaslar ve kale düzlemindeki kesişim. Kaçan şutlar da kaydedilir.
- `replay-*.bin`: seçilen gollerin Godot Variant kaydı (şema 1). Top, karakter
  ve file kareleri, ses olayları, şut ve gol zamanları mevcut sinematik
  kayıttan gelir. Okuma tarafında `get_var(false)` kullanılmalı. Diğer
  kullanıcıların güvenilmeyen dosyalarını içe aktaran bir özellik değildir.
- Puan, video kalitesi ölçümü değil fizik tabanlı bir **aday sıralaması**:
  üst köşeye yakınlık 40, beklenen düz yan hattından sapma 30, çıkış hızı 20,
  file teması 10 puan. Sıralama yalnızca gerçek gol + ölçülebilir kale geçişi
  + kullanılabilir tekrar olduğunda yapılır. Eşitlikte önce üretim sırası.
  Şut tipi etiketi deneme stratejisidir; bir fizik garantisi değildir.

## Kalan kapsam

Stüdyo menüsü ve kullanıcı kontrolleri; replay dosyası sürüm uyumluluğu;
9:16 kadraj içinde top/oyuncu/kale görünürlüğü ve engel kontrolüyle kamera
seçimi; kesim ve ağır çekim planı; 1080×1920 / 60 FPS yerel film üretimi;
Tekrar Editörü; Meydan Okuma. Bu sürüm video render etmez ve sosyal medyaya
bağlanmaz. Görseller ayrı dalda geliştirilebilir. Oyun içindeki 60 Hz tekrar
örnekleri korunur, fizik çalışma hızı görüntü profiline bağlanmaz.

## 9:16 kamera planı (geometrik önizleme)

```sh
godot --headless --path . --script scripts/studio/plan_cameras.gd -- user://studio-a
```

Bu ikinci komut seçilen golleri açar; mevcut yedi sinematik kamerayı vuruş,
uçuş ve bitiriş pencerelerinde örnekler. Topun dikey güvenli alanda kalmasını,
kale köşeleri/merkezi ve futbolcu/kaleci görünürlüğünü puanlar. Kamera,
zaman aralığı, ağır çekim hızı ve yeniden kadraj uyarısı
`camera-plan.json` dosyasına yazılır. 1080×1920 / 60 FPS alanları **hedef**
metaveridir, video üretilmez. Kalenin tamamı kadraja girmeyebilir;
kamera önü engelleri, file örtüşmesi, ışık ve görüntü kalitesi ölçülmez.
Stüdyo düzenleyicisi ve GPU render aşamasından önce görsel kontrol gereklidir.

## 1 Ocak 2027 doğrulaması

Godot 4.8 Linux headless'ta seed 2027 ve 120 Hz ile iki defa 16 gerçek şut: her iki koşuda 9 gol, 5 kaleci kurtarışı, 2 direk. JSON ve 3 seçilmiş replay arşivi iki koşuda byte düzeyinde aynı. 76/76 kontrol geçti; geçersiz CLI girdisi kod 2 ile çıkıyor. 3 gerçek gol için 9 zaman penceresinde 7 açı (63 aday) ölçüldü; seçilen 9 kesimde örneklerin 11/11'i geometrik güvenli alanda. Kamera planları iki koşuda birebir aynı. Godot 4.7.2, Windows, grafik performansı ve gerçek video render'ı henüz doğrulanmadı. Bazı normal çıkış ObjectDB/resource uyarıları devam ediyor. Main davranışı değişmedi.
