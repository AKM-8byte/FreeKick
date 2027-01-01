# FreeKick: ilk oynanış ve HUD artımı

Ana menüde **Serbest Antrenman**, **Meydan Okuma**, **Stüdyo** ve **Tekrar Editörü** girişleri bulunur. İlk ikisi oynanabilir; son ikisi bu dalda neyin hazır olmadığını açıkça bildirir. Sinematik gol tekrarları oyun içinde çalışmaya devam eder. Eğitim, dil değişimi ve ana menüye dönüş korunur.

**Meydan Okuma**: 21 m merkez / 2 kişilik baraj, 23 m sol açı / 3 kişilik baraj, 27 m uzak / 4 kişilik baraj. Her görevde bir gerçek gol gerekir. Gol olunca R ile bir sonraki aşamaya geçilir; kaçırma aynı görevi tekrarlar. Yeni başlat düğmesi bütün koşuyu sıfırlar. Kurgusal gol veya otomatik vuruş yok. Senaryo hazırlık kontrolleri kilitli; grafik kalitesi, kamera ve oynanış kontrolleri korunur. Görev ilerlemesi bu sürümde diske yazılmaz.

**Gerçekçi temas**: Gelişmiş Özellikler menüsündeki oturuma özel, varsayılanı kapalı seçenek. Açıldığında ikinci vuruş zamanlaması gösterilmez, mükemmel zamanlama bonusu ve hedef yardımı ya da kötü zamanlama sapması uygulanmaz. İlk güç seçimi, mevcut nişan ve temas göstergesi, ayağın temas anı, çıplak top fiziği, Magnus, kaleci ve file değişmez. **Kapalı** durum eski davranışı korur.

HUD'da saha ortası serbest bırakıldı; vuruş kutusu ve mesafe göstergesi daha kompakt, tekrar ve vuruş düğmelerinin minimumları korunur. UI gerçek ekran görüntüsünde/GTX 1650 Ti'da doğrulanmamıştır.

## Doğrulama

Godot 4.8 Linux headless; projenin 4.7.2 hedefi, Windows, Web ve grafik performansı bu checkout'ta ölçülmedi. Test 3 gerçek challenge golü, 1 baraj engeli ve 1 kaleci kurtarışıyla tamamlandı; kapatılmış kaleci veya çarpışma yok. Test scripti admin komutu veya oyun içi güç değişimi değil, aynı fizik motoruna sabit girişler veren bir entegrasyon probu.

```sh
godot --headless --path . --editor --import
godot --headless --fixed-fps 120 --path . --script tests/gameplay_modes_tests.gd
godot --headless --path . --script tests/menu_training_tests.gd
godot --headless --path . --script tests/flow_tutorial_tests.gd
godot --headless --path . --script tests/game_tests.gd
```

Regresyon: menü/çalışma 755/755, yükleme/eğitim 24/24, oyun 75/75. Zamanlama/rig paketi her iki dalda da 44/45: Godot 4.8 headless'ta görsel kramponun fiziksel IK noktasına 2 mm yakınlığı kontrolü, değişikliksiz ana dal kopyasında da aynı şekilde başarısız. Eğitim kapanışında önceden bilinen ObjectDB uyarıları sürüyor.

Yeni entegrasyon testi 28/28 geçti; merkeze ve merkez dışına yapılan fiziksel temaslarda kalkış itki/spini zamanlama yardımıyla değiştirilmedi. Üç gerçek görev golü, baraj engeli, kaleci kurtarışı, tekrar, yeniden başlatma ve menü doğrulandı.
