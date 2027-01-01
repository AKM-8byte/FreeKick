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
paylaşım yapılmaz. Bu dalda Tekrar Editörü ayrıca manuel golleri kaydetme,
yerel tek kamera önizleme, kesim ve hız tarifi desteği sağlar;
bkz. REPLAY_EDITOR_TR.md. MP4 render henüz bağlı değildir.

Bu prototip antrenman, meydan okuma ve gerçekçi temas toggle'ının fizik
kurallarına dokunmaz.

## Doğrulama — 1 Ocak 2027
Gerçek 4 şutluk seed 2027 serisinde 2 gol, iki arşiv ve iki kamera planı; 16/16 UI ve 28/28 gameplay testi. Yeni Tekrar Editörü 25/25 ayrı testte doğrulandı; dosyayı kaydetme, yerel önizleme ve kesim tarifi desteklenir, MP4 export henüz bağlanmadı. Godot 4.8 headless; gerçek grafik ve hedef 4.7.2/Windows doğrulaması yok.
