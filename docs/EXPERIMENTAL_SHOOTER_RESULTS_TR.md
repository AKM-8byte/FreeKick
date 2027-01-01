# Şutör motion continuity — 8e5b38c
Godot 4.8 headless, 480 physics ticks / time_scale 4 (efektif 120Hz).
Beş sabit giriş (3 ilk ölçüm baraj kapalı, 2 baraj/kaleci aktif), aynı
tohumlar ile deneysel kapalı/açık karşılaştırması. Kaleci her iki koşulda aktif.

- İlk gövde adımı 8.057 cm → 0.140 cm (−98.3%).
- Koşu/vuruş boyunca en yüksek gövde adımı 8.057 → 4.424 cm.
- İlk follow-through ayakkabı merkezi adımı 22.707–25.008 → 0.313–0.345 cm.
- Destek ayak bileği proxy hatası vuruşta her iki durumda ~1e-8 m.
  Hareketten sonraki ilk 25ms'de 7.9576 cm → ~1e-8 m.
- Ayrı metadata olarak kaydedilen gerçek prosedürel toe/contact farkı
  1.91 mikrometre veya daha az. Rig skin yüzeyi/biolojik temas değil.
- 5 giriş çiftinde top yörüngesi farkı loglanan çözünürlükte 0.00000000 m;
  3 gol / 2 gol değil, aynı şut/collision sonuçları, çıkış ve spin,
  aynı fizik adımı, aynı tekrar kare sayısı.

Yeni QA 57/57. Varsayılan game 75/75, character upgrade 14/14,
cinematic/net 40/40 (TR yerel ayarı).
İlk cinematic koşusu İngilizce ortamda Türkçe HUD metin beklentisi nedeniyle
39/40 idi; TR ortamında 40/40. İlk yeni test koşusundaki 5 yanlış collision
assertion, testin mutable hit_kinds referansını reset sonrası tutmasındandı.
Snapshot deep duplicate düzeltmesinden sonra 57/57. Bunlar oyun değişikliği
değil test düzeltmesidir. Godot kapanışta bilinen ObjectDB uyarısını
göstermiştir; gerçek grafik veya Godot 4.7.2 doğrulanmadı.
