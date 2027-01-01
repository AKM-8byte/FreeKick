# FreeKick Studio: Birleşik Deneme Sürümü

Bu dal ana oyundan ayrıdır. Serbest Antrenman, Meydan Okuma, Stüdyo ve Tekrar Editörü ile GitHub'daki ilk `graphics/realism` sürümünü ve iki animasyon önizlemesini bir araya getirir. Astra'nın daha yeni MakeHuman modelleri ve LOD ölçümleri bu pakette yok.

## Windows'ta dene

1. GitHub'da `integration/combined-preview` dalını seçip **Code → Download ZIP** ile indir ve ayrı bir klasöre çıkar.
2. Godot 4.7.2 başlatıcısında **Import** ile klasördeki `project.godot` dosyasını aç. Dosyaların içe aktarılmasını bekle.
3. **F5** normal oyunu başlatır. İlk açılışta eğitim çıkarsa bitir veya geç; sonra dört modlu menüye dön. Stüdyo, kaynak projenin masaüstü Godot çalıştırmasına ihtiyaç duyar; bu dal taşınabilir bir Windows EXE değildir.
4. Animasyon farkını görmek için dosya panelinde `scenes/motion_stage2_preview.tscn` aç ve **F6** bas. Aynı mesafe, temas, güç ve zorlukta `scenes/motion_stage1_preview.tscn` sahnesini de **F6** ile dene. Aşama 2'de kalecinin destek ayağı yerde sabit kalır; şutör vuruştan önce destek ayağına ağırlık verir. Normal **F5** başlatmada deneysel animasyon bayrakları kapalıdır.

Animasyon ölçümleri: [Aşama 2](ANIMATION_STAGE2_TR.md). Grafik kapsamı: [ilk grafik sürümü](realism.md). Stüdyo çekim önerisi ile Tekrar Editörü seçimi video dosyası değildir. Özellikle Windows, görsel kalite ve hedef donanımdaki FPS bu Linux denemesiyle doğrulanmadı.
