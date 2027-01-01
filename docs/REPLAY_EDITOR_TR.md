# Tekrar Editörü — yerel tek kamera prototipi

1. Serbest Antrenman veya Meydan Okuma modunda gerçek bir gol at.
2. Gol kartının tekrar kaydı hazır olduğunda **GOLÜ KAYDET** seçeneğine bas.
   Kaçan, baraja takılan veya hazırlık aşamasındaki şutlar kaydedilmez.
   Kayıt açık kullanıcı eylemiyle yapılır; bir şut iki kez yanlışlıkla yazılmaz.
3. Ana menüden **Tekrar Editörü** aç, kaydı seç ve önizle.
4. Mevcut yedi sinematik açıdan birini seç, 0,25× / 0,5× / 0,75× / 1×
   hızını ayarla, başlangıç/bitiş saniyelerini sınırla, zaman çizgisinde gezin.
   Oynat/duraklat kullanılabilir. Top, kale, kaleci ve oyuncu pozları gerçek
   60 Hz kayıt karelerinden mevcut replay koduyla örneklenir; fizik yeniden
   simüle edilmez. Önizleme sesi kapalıdır.
5. **Kesimi kaydet** tek kamera + hız + zaman aralığını JSON olarak saklar.
   Kayıtlı kesimler menüsünden açılarak aynı ayarlar tekrar kullanılabilir.
   Her kesim yeni bir dizindedir; asıl gol kaydı değiştirilmez.

Kayıt yolu `user://manual-replays/<id>/goal.bin`, düzenleme tarifi
`user://manual-replays/<id>/cut-<id>/cut.json`. Bunlar sadece yerel dosyalardır.
Kayıtlar aynı Godot sürümü ile sınırlıdır, farklı rig/topolojiye geçişte
uyumluluk kontrolü gerekir. Editör kullanıcı tarafından dışarıdan getirilen
dosyaları içe aktarmak üzere tasarlanmamıştır; nesne yüklemesi kapalıdır.
Sosyal medya yüklemesi yoktur.

Bu prototip gerçek 3D poz ve kamera önizlemesi sağlar ancak headless test
görüntü kalitesini veya gerçek GPU çıktısını doğrulamaz. Çoklu kamera zaman
çizelgesi, ses kurgusu, MP4 render/export, Windows ve web dağıtım doğrulaması
kalan kapsamdır. Studio'nun ayrı otomatik video işçisi bu kesim tarifine
henüz bağlanmamıştır.

## 1 Ocak 2027 doğrulama
Godot 4.8 Linux headless: 25/25 yeni editör, 28/28 gameplay, 16/16 Studio arayüz testi geçti. Aktif 2 kişilik baraj ve kaleciyle gerçek bloklanan şut kaydedilmedi; gerçek golün 60 Hz kareleri kaydedildi, aynı top pozisyonunda kamera değişimi, yarım hız, zaman aralığı ve kayıtlı kesim yeniden açma doğrulandı. Geçersiz ve var olan kayıt yolları reddedildi. Gerçek görsel, MP4 ve hedef Godot 4.7.2/Windows doğrulaması yapılmadı.
