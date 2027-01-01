# Animasyon Aşama 2: Kaleci ayak sabitleme ve şutör ağırlık aktarımı

Bu dal, Aşama 1 animasyonunun üstüne iki ayrı, varsayılanı kapalı ek getirir. Normal başlatma, ana menü, karakter dosyaları, topun fizik modeli ve tekrar veri biçimi değişmez.

## Windows'ta kendin dene

1. Bu dalı ZIP olarak indir ve çıkar. Godot 4.7.2 Project Manager'dan içindeki `project.godot` dosyasını içe aktar. Astra'nın grafik dalından ayrı klasöre çıkar.
2. Dosya panelinde `scenes/motion_stage2_preview.tscn` dosyasını aç. **F6** ile açık sahneyi oynat (F5 normal oyunu açar). Bu, gerçek Ayrıntılı Antrenman sahnesinin animasyon seçenekleri önceden açık bir kopyasıdır.
3. Dururken kaleciye, sonra sağ veya sol köşeye şut çekince kalecinin ayaklarına bak. Şutörde destek ayağı yere basınca gövdenin o tarafa yüklenmesine dikkat et. Bir gol atıp tekrarını çok daha yakından da inceleyebilirsin.
4. Oyunu durdur. `scenes/motion_stage1_preview.tscn` dosyasını aç, **F6** ile aynı mesafe, hedef, temas, güç ve zorlukta dene. Bu karşılaştırma ilk animasyon düzeltmelerini korur ve yalnızca yeni iki özelliği kapatır.

Windows komut satırından da açılabilir; Godot yolunu kendi dosya adınla değiştir:

```powershell
& 'C:\Godot\Godot_v4.7.2-stable_win64.exe' --path . res://scenes/motion_stage2_preview.tscn
```

## Ne değişti?

- **Kaleci**: READING sırasında yerel sinüs ayakları artık adayda kullanılmaz. Yana adımda bir ayak dünya koordinatında durur, diğeri ölçülü kalkıp iner. Adımda ayakların çaprazlanmasını önleyen mesafe sınırı vardır. Dalmadan önce havadaki ayak yerle aynı yüksekliğe iner; ayakların yatay koordinatı SET boyunca sabit kalır. Kalecinin bekleme duruşu ve el geçişi için Aşama 1 düzeltmeleri her iki önizlemede de açıktır.
- **Şutör**: Vuruş öncesi pelvis destek ayağına yüklenir, vuruşta gövde öne gider, devam hareketinde yumuşakça çözülür. Temas hedefi, ayak yolu, topa verilen itme ve spin, şut zamanı ve tekrar biçimi korunur.
- Deney bayrakları: `Defenders.experimental_shuffle_planting` ve `experimental_shooter_weight_transfer`. İkisi normal sahnelerde kapalı. Şutör aktarımı ayrıca önceki `experimental_shooter_motion` bayrağını gerektirir.

## Ölçülenler ve sınırlar

Godot 4.8 Linux headless, 120 Hz eşdeğer örnekleme. Aynı sekiz test şutu, aynı hedef/temas/güç/seed. Altısında kaleciyi izole etmek için baraj çarpışmaları kapatıldı; ikisinde baraj ve kaleci etkin.

- READING sırasında iki kramponun yerden 7,5 cm'nin altında ölçülen toplam yatay hareketi: 5,428 m → 0,317 m (%94,2 azalma). Daha sıkı 5,7 cm ölçütünde 4,749 m → yaklaşık 0,012 m. Bunlar test grubu toplamlarıdır, tek adım uzunluğu değildir. Adayda örneklenen her READING karesinde en az bir ayak yerde.
- Şutörün pelvisinde destek ayağına doğru 7,6–8,2 cm yan aktarım. Analitik ayak-top temas hatası en çok 0,002 mm; destek ayağının dünya çapası değişmedi.
- 8/8 şutta kaleciye temasa kadarki top yörüngesi kayıttaki hassasiyette aynı (8 ondalık basamak). Ayrı F6 sahneleriyle 7/8 tam yörünge aynı çıktı; bir çelmede kaleci temasından sonra en çok 8,3 cm fark görüldü. Sonuçlar aynı: 3 gol, 3 çelme, 2 tutuş. Eldiven ve çarpışma merkezi farkı sıfır. Hareket ve temas pozları tekrar kodundan geri kuruluyor.
- En büyük READING→SET krampon yer değişimi 11,23 → 5,50 cm. Bazı tekil örneklerde yeni kaldırılan ayağın adım hareketi eskisinden daha büyük; bu ölçüm tüm geçişlerin daha yavaş olduğunu göstermez.
- Gerçek görsel kalite, yeni Astra modelleri, Windows, 4.7.2 ve hedef FPS bu testte doğrulanmadı. Linux'ta grafik ekranı başlatılamadı; görüntü kaydı yerine gerçek oyun sahnesinin animasyon ve fizik ölçümü vardır.

```sh
godot --headless --editor --path . --import
godot --headless --fixed-fps 120 --path . --script tests/studio_motion_stage2_tests.gd
godot --headless --fixed-fps 120 --path . --script tests/shooter_motion_tests.gd
FK_EXPERIMENT_MOTION=1 FK_EXPERIMENT_READY=1 godot --headless --fixed-fps 120 --path . --script tests/keeper_perception_tests.gd
godot --headless --fixed-fps 120 --path . --script tests/game_tests.gd
```
