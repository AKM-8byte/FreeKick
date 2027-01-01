# FreeKick görüntü çalışması

Godot 4.7.2, Compatibility, 1920 × 1080. Başlangıç sürümü `467efb86844568dacb1c51cca83ed20b33cee0fe`. Ana sahne ile detaylı antrenman aynı stadyumu ve görsel oyuncu iskeletlerini kullanır. Dinamik olarak `Game.new()` ile kurulan eski test sahnesinde önceki tribünler kalır.

## Varlık ve lisans kaydı

| Kullanım | Kaynak ve doğrulama |
| --- | --- |
| Üç oyuncunun yüz ve boyun topolojisi | [MakeHuman Community, MPFB2 base.obj](https://github.com/makehumancommunity/mpfb2/blob/113dd36d0fc07068651ce4a9b12e9afd437e0f8e/src/mpfb/data/3dobjs/base.obj). Dosya başlığı Eylül 2020'de CC0 olarak yayımlandığını belirtiyor. Data Collection AB, Joel Palmius ve Jonas Hauquier. Yalnız gövde grubunun üst kısmı kesilip biçimlendirildi. Eklenti kodu, saç paketleri ve hedef dosyaları alınmadı. |
| İskelet, bağlama matrisleri, krampon üstü, taban | FreeKick başlangıç sürümündeki üç GLB, Ahmet Kayra Maden, depo MIT lisansı. Önceki Blender kaynakları ilk sürümü temsil eder. |
| Kol, bacak, göz, saç, forma, eldiven, bağcık, dişler ve örgü dokusu | Bu dalda `tools/realism_players.py` ile üretilen özgün geometri, renkler ve `technical_knit.png`. GLB dosyaları bu ortak dokuyla birlikte taşınmalı. |
| Çim renk, normal ve pürüzlülük haritaları | Depodaki [ambientCG Grass005](https://ambientcg.com/view?id=Grass005), 1K PNG. Aynı paketin `texture/grass/Grass005_1K-PNG.usdc` dosyasında ambientCG ve CC0 1.0 beyanı bulunuyor. |
| Çim yaprakları, biçme deseni, çizgiler, tribünler, seyirciler, ışık kuleleri, panolar, top paneli | Bu dalda `graphics/` ve `grass.gdshader` içinde üretilen özgün içerik. Reklamlar soyut şekillerden oluşur. |
| Poly Haven | [Resmî lisans metni](https://github.com/Poly-Haven/polyhaven.com/blob/0d6a4c754d5eac1da07f3b0b0cde42fd6a909686/public/locales/en/license.json) HDRI, doku ve modeller için CC0, ticari kullanım ve yeniden dağıtıma açıkça izin veriyor. Mevcut gökyüzü ve çim korundu. Yeni paket eklenmedi. |
| [CMU](https://mocap.cs.cmu.edu/faqs.php) futbol hareketleri | Bu ortamda ham hareket verilerinin yeniden dağıtım koşulları doğrulanamadı. Ayrıca klip eşleme temas zamanlamasını değiştirebilir. Hareket dosyası kullanılmadı. |
| [Quaternius](https://quaternius.com/) | Stilize seyirci adayı. Paket özelinde lisans doğrulanamadı, dış model kullanılmadı. Mixamo da kullanılmadı. |

[CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) ticari kullanım, değişiklik ve açık repoda yeniden dağıtıma izin verir. Bu değerlendirme tabloda adı geçen dosyalarla sınırlıdır.

## Yeniden üretim

Hazır GLB'leri kullanmak için Python veya Blender gerekmez. Yeniden üretmek için ilk commit'in Git nesneleri, Python 3, NumPy, Pillow ve yukarıdaki sabit MPFB sürümünden base.obj gerekir. Betik dosyanın SHA-256 özetini denetler. Repo kökünden çalıştırın.

```sh
python3 tools/realism_players.py /path/to/base.obj
godot --headless --path . --import
godot --headless --path . --script tests/realism_tests.gd
LANG=tr_TR.UTF-8 LC_ALL=tr_TR.UTF-8 godot --headless --path . --script tests/cinematic_tests.gd
godot --resolution 1920x1080 --path . --script tools/realism_capture.gd -- matched matched
godot --resolution 1920x1080 --path . --script tools/realism_capture.gd -- final bench
godot --resolution 1920x1080 --path . --script tests/realism_tests.gd -- capture
```

Çıktılar `test-output/` altında. İlk bağımsız argüman klasör adıdır. `matched` seçeneği başlangıcın güneş gücünü, ortam ışığını ve gölge ayarlarını geri getirip sisi ve ek ışığı kapatır. İlk çekimler için başlangıç sürümünde aynı çekim betiğini `-- before` ile kullanın. Dört sabit kamerada fizik ve arayüz durdurulur. Tekrar çekiminde ise gerçek antrenman şutu kullanılır. Tekrarlanabilir gol için mevcut sinematik testteki gibi kalecinin çarpışma maskesi ve katmanı yalnız test örneğinde kapatılır. Temas kamerası inceleme içindir. Kale önündeki çekim mevcut beşinci tekrar kamerasıdır.

## Kalite ve sınırlar

| Profil | Çim alanı | Tribün |
| --- | --- | --- |
| Düşük | Yalnız yüzey, 0,65 çizim ölçeği | Yapı, merdivenler ve aydınlatma |
| Orta | 8 × 8 m, 83.200 üçgen | Koltuklar, panolar, baş ve gövdeler |
| Yüksek | 14 × 14 m, 254.800 üçgen | Ek saç ve uzuv geometrisi |

Çim tek MultiMesh ile çizilir. Tribün grupları görüş alanına göre elenebilir. Düşük profilde gizlenen tribün grupları geçiş için bellekte kalır. Seyirciler statik ve düşük poligonlu. Kumaş kıvrımları modellenmiştir, kumaş simülasyonu yoktur. Şut hareketi ve kaleci mevcut analitik IK ile sürülür. Forvetin görsel IK ağırlığı üzerindeki 0,9 geçersiz kılma kaldırılmıştır. Mevcut hareketler dışında yeni hareket yakalama, yüz animasyonu veya tüm pozlarda kaymasızlık garantisi yoktur.

**Studio render önerisi** — Ayrı çevrimdışı çıktı ayarı olarak 3840 × 2160 çizip 1080p'ye küçültme, kare başına sabit zaman örnekleme, tam hızda iskelet güncellemesi, 4096 gölge atlası ve yakın planda iki kat çim yoğunluğu denenebilir. 4 GB ekran kartı için önce Orta profili ve gerçek donanımda kare süresi ile VRAM ölçümünü öneriyoruz. Studio kodu ve mevcut üç seçenek değişmedi.

## Bulut ölçümü

Mesa llvmpipe, LLVM 19.1.7, OpenGL 4.5. Godot 4.7.2, hata ayıklama çalıştırması, yeni ışık, 1920 × 1080 çıktı. Sabit geniş açıda profil başına üç ısınma karesinden sonraki 12 karenin duvar saati ölçümü aşağıdadır.

| Profil | Süre | FPS |
| --- | ---: | ---: |
| Düşük | 0,760 sn | 15,80 |
| Orta | 3,098 sn | 3,87 |
| Yüksek | 9,419 sn | 1,27 |

Bu kısa CPU çizim örneği oyun sırasında GPU performansını veya 4 GB bellek yeterliliğini ölçmez. Yüksek profilde geniş açı için başlangıçta 443, başlangıç ışığıyla güncel sürümde 178, yeni ışıkla 213 çizim çağrısı gözlendi. Sayılar yalnız bu kadraja aittir.

Çekim klasörlerinin yanına `tools/realism_compare.html` dosyasını `index.html` adıyla kopyalayın. Karşılaştırıcı `before`, `matched`, `final` ve `replay` alt klasörlerini kullanır.
