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

## Video işçisi (Movie Maker; gerçek GPU doğrulaması bekliyor)

Godot ve FFmpeg/ffprobe kurulu, gerçek grafik ekranı (1080×1920 pencereye
izin veren) bulunan bilgisayarda:

```sh
python tools/studio_video.py /path/to/batch 4 /path/to/new-render
```

Komut Godot Movie Maker'ı `--write-movie movie-maker.avi --fixed-fps 60
--resolution 1080x1920` ile açar. Aynı sahneyi kullanır ve fizik simülasyonunu
yeniden yapmaz; seçilmiş kaydı 1/60 saniyelik çıktı zamanına göre örnekleyip
mevcut kamera pozlarını uygular. Oyun ve sinema HUD'ları gizlenir. Proje
ayarları değişmez. Dikey pencere ölçüsü sağlanamazsa durulur. Görsel
engellenmeler ve grafik kalitesi için manuel kontrol gerekir.

Ham AVI'nin başında ve sonunda tüm ekranı kaplayan iki renk işareti vardır;
FFmpeg bunları bulup sadece planlanan kareleri MP4'e yazar. İşaretler
belirsizse, kare sayısı uyuşmazsa veya ffprobe çıkışı 1080×1920 / 60 FPS
H.264 değilse doğrulama tamamlanmış sayılmaz. Ses eklenmez; hız ayarlı ses
kurgusu ayrı bir aşama. MP4 dosyası veya ham AVI kendi başına doğrulanmış
olduğunu ifade etmez; başarılı doğrulamada `encoding.json` oluşur. Otomatik
paylaşım yapılmaz.

Grafik ekranı yoksa:

```sh
python tools/studio_video.py /path/to/batch 4 /path/to/new-dry-run --dry-run
python tests/check_studio_video.py /path/to/new-dry-run/playback.json
```

Dry-run gerçek kaydın kamera/oyuncu/top/file örneklerini çalıştırır, ancak
görüntü üretmez. Testin H.264 bölümü açıkça sentetik bir kısa renk-kare
dosyasıdır; **futbol videosu veya gerçek render değildir**. Godot 4.8
headless ortamında üç gerçek golün 247, 236 ve 233 örneği başarılıdır.
Godot 4.7.2 ve gerçek Movie Maker AVI çekimi bu ortamda doğrulanamamıştır.

## 1 Ocak 2027 doğrulaması

Godot 4.8 Linux headless'ta seed 2027 ve 120 Hz ile iki defa 16 gerçek şut: her iki koşuda 9 gol, 5 kaleci kurtarışı, 2 direk. JSON ve 3 seçilmiş replay arşivi iki koşuda byte düzeyinde aynı. 76/76 kontrol geçti; geçersiz CLI girdisi kod 2 ile çıkıyor. Üç gerçek gol için 9 zaman penceresinde 63 açı adayı ölçüldü ve seçilen 9 kesimde örneklerin 11/11'i geometrik güvenli alanda. Kamera planları aynı. 716 gerçek kayıt poz örneği dry-run ile doğrulandı. Sentetik kodlama testinde 1080×1920/60 H.264 çıktı doğrulandı; gerçek futbol videosu grafik ekranı yokluğu nedeniyle render edilmedi. Godot 4.7.2, Windows ve grafik performansı henüz doğrulanmadı. Bazı normal çıkış ObjectDB/resource uyarıları devam ediyor.
