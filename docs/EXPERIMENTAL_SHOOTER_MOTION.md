# Şutör: deneysel hareket geçişi

`game.gd` Inspector'da **Experimental shooter motion (opt-in)** seçeneği
varsayılan kapalıdır. Geliştirme dalında etkinleştirilebilir; ana sahnede ve
varsayılan oyuncu davranışında değişiklik yoktur.

- Koşuya geçerken gövde/kalça/kol hedefleri 0,12 saniyede dinlenme pozundan
  harmanlanır. Koşunun son kısmında gövde ve kollar backswing başlangıcına
  yumuşak bağlanır; mevcut dört ayak basış noktası korunur.
- Vuruş sonunda son gerçek hedeflerden yürüme pozuna geçilir. Destek ayak
  hedefi ilk 25 ms dünyadaki konumunda kalır, sonra bırakılır; ayakkabı
  açısı nötr pozuna interpolasyonla döner. Bu bir hareket yakalama sistemi,
  biyomekanik model veya görsel gerçekçilik kanıtı değildir.
- Vuruş yaklaşımı, Hermite ayak yolu, seçili temas, top hızı, spin,
  kaleci, fizik, file ve IK çözücüsü değiştirilmez.
- Tekrarın mevcut 60 Hz frame listesi değiştirilmez. `replay.strike_pose`
  isteğe bağlı metadata olarak tek fizik adımında gerçekten çözülen
  temas pozunu ve vuruş (planlanan/gerçekleşen) zamanlarını saklar.
  Bu, ayrı bir Studio arşiv entegrasyonu veya 60 FPS videoda zorunlu temas
  karesi değildir; Studio/editör tarafına sonradan bağlanabilir.

```sh
godot --headless --fixed-fps 120 --path . --script tests/shooter_motion_tests.gd
```

Testler Godot 4.8 headless üzerinde sayısal poz/çarpışma yörüngelerini
karşılaştırır; gerçek GPU görüntüsü, 4.7.2 ve skin mesh yüzeyinin görünümü
bu ortamda doğrulanamaz. Mevcut rig toe hatasına yönelik model veya
IK weight değişikliği bu çalışmanın kapsamı dışındadır.
