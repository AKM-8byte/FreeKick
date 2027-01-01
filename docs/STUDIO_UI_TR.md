# Stüdyo — kaynak proje prototipi

Ana menüden **Stüdyo** açılır. Godot masaüstü kaynak projesinde:

1. Seed ve şut sayısı seç. İlk tur önerisi 4–16.
2. Benzersiz seri klasörü adını gir. Çıktı yalnızca `user://studio-runs/`
   altında yeni bir dizine yazılır; mevcut serinin üzerine yazılmaz.
3. **Başlat** ile bağımsız headless Godot işlemi gerçek antrenman sahnesinde
   şut çalıştırır. Menü ana iş parçacığı beklemez. İptal edebilirsin; kısmi
   dosyalar silinmez ve yeniden çalıştırmak için yeni klasör gerekir.
4. İşlem başarıyla tamamlanınca `report.json` okunur; yalnızca fiziksel gol,
   kayıt ve puanı mevcut adaylar listelenir. Gol çıkmaması geçerli sonuçtur.
5. **Kamera planı** mevcut 7 kamerayı kullanan 9:16 geometrik işçiyi açar.
   Çıktı `camera-plan.json` olur; gerçek video sayılmaz. Aynı planın üstüne
   yazılmaz. **Seriyi aç** ile mevcut bir seri raporu tekrar listelenebilir.

Bu arayüz Godot kaynak projesini çalıştıran masaüstü editör ikilisi içindir;
web veya paketlenmiş oyun otomasyon işçisini başlatamaz. Hazır raporları
açma yerel erişime bağlıdır. Video render işçisi GPU destekli masaüstü,
FFmpeg ve elle görüntü kontrolü gerektirir (bkz. STUDIO_PROTOTYPE.md).
Gerçek 1080×1920/60 FPS render bu arayüzle doğrulanmamıştır. Sosyal medyaya
paylaşım yapılmaz. Tekrar Editörü menüsü mevcut gol tekrarına yönlendirir;
düzenleme ve oyuncu gollerini dosyaya kaydetme henüz bağlı değildir.

Bu prototip antrenman, meydan okuma ve gerçekçi temas toggle'ının fizik
kurallarına dokunmaz.

## Godot 4.8 Linux headless doğrulama — 1 Ocak 2027

16/16 arayüz entegrasyon testi iki kez geçti. Seed 2027'de 4 şut, her koşuda 2 fiziksel gol, 2 gerçek replay arşivi (57,853278 ve 65,100626 puan), 2 geometrik kamera planı, iptal, tekrar açma, menüye dönüş ve üzerine yazmama kontrolü tamamlandı. 28/28 oynanış regresyonu geçti. Native 4.7.2, gerçek grafik render, Windows kurulum paketi ve Tekrar Editörü doğrulanmış değildir.
