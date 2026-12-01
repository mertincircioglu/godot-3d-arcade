[← Godot 3D Arcade Ana Vitrine Dön](../../README.md) | [Arcade Hub](https://mertincircioglu.github.io/godot-3d-arcade/)

# Orbit Fix Bot (Yörünge Tamir Botu)

### ▶️ [Tarayıcıda Hemen Oyna](https://mertincircioglu.github.io/godot-3d-arcade/orbit-fix-bot/)

[![Play in Browser](https://img.shields.io/badge/▶_Tarayıcıda_Oyna-GitHub_Pages-2ea44f?style=for-the-badge)](https://mertincircioglu.github.io/godot-3d-arcade/orbit-fix-bot/)

**Orbit Fix Bot**, Godot 4.7.2 (`GL Compatibility`) ile geliştirilmiş, tarayıcıda ve masaüstünde oynanabilen hızlı tempolu bir 3D hypercasual bilim-kurgu tamir oyunudur. 3 artan zorlukta dalga boyunca kompakt manyetik tamir botunu kontrol ederek elektrik yangınlarını söndürün, hasarlı güneş/gövde panellerini kaynakla onarın, meteorlardan ve ateş sıçramasından istasyonu koruyun!

> **English Summary:** *Orbit Fix Bot* is a fast-paced 3D hypercasual sci-fi repair game built with Godot 4.7.2 (`GL Compatibility`) and playable directly in the browser. Pilot a magnetic repair bot across 3 escalating orbital station waves: recharge coolant on cryo-pads, extinguish spreading electrical fires (`Space`), weld damaged solar panels (`E`), chain combos (`x2–x4`), grab Turbo & Double Coolant power-ups, and earn 1–3 stars per wave.

![Orbit Fix Bot Oynanış Ekran Görüntüsü](screenshots/gameplay.png)

## 3 Dalga ve Özellikler

- **Dalga 1 — İlk Müdahale (`3 Panel • 100 sn`):** Temel döngü, bağlamsal Türkçe öğretici ipuçları ve **Ateş Sıçraması** (8 sn söndürülmeyen yangın komşu panele sıçrar).
- **Dalga 2 — Meteor Yağmuru (`4 Panel • 95 sn`):** Güvertede beliren **meteor gölgesi uyarısı** ile yaklaşan meteorlar çarptığı paneli yeniden tutuşturur.
- **Dalga 3 — Çift Kriyo (`5 Panel • 90 sn`):** İki ayrı **kriyo-ped**, daha hızlı meteor ve ateş sıçrama temposu.
- **İlerleme ve Kayıt:** Her dalgada **1–3 yıldız** puanlaması, önceki dalgadan `≥1★` ile kilit açma ve `user://save.cfg` ile kalıcı en yüksek skor/yıldız kaydı (tarayıcıda da çalışır).
- **Kombo ve Güçlendirmeler:** Ardışık söndürme/onarım eylemlerinde `KOMBO x2–x4` çarpanı ve uçan puan yazıları (`+100 KOMBO x2!`), **Turbo İtici** (`+45%` hız + `1 sn` hızlı şarj) ve **Çift Soğutucu** (`100` anında dolum + yarı soğutucu tüketimi), kamera sarsıntısı ve son 10 saniye nabız uyarısı.
- **Sentezlenmiş Sesler:** Harici paket kullanmadan Python ile kodlanmış **16 adet** `16-bit 44100 Hz` `.wav` ses efekti (`assets/audio/`), `Master / Ambience / SFX / UI` bus mimarisi, `Ses Aç/Kapat` ve `Ses Düzeyi` kontrolü.

## Kontroller

| Tuş | Eylem | Koşul / Not |
| :--- | :--- | :--- |
| `W A S D` / `Ok Tuşları` | Hareket | ~20 × 20 güverte sınırları içinde sabit süzülme yüksekliğinde hareket; alçak kablo/borulardan akıcı geçiş |
| `Space` | Yangın Söndür | Manuel tek basış (`just_pressed`); yakındaki yanan paneli söndürür (`50` soğutucu, Çift Soğutucu ile `25`), `+100 × Kombo` puan |
| `E` | Kaynak / Onar | Manuel tek basış (`just_pressed`); yakındaki sönmüş hasarlı paneli onarır, `+50 × Kombo` puan |
| Kriyo-Ped (`2 sn`) | Soğutucu Şarjı | Ped üzerinde `2 sn` (Turbo ile `1 sn`) hareketsiz kalınca soğutucu `100` olur |
| `Esc` / `P` | Duraklat | Duraklatma menüsü (`Devam Et`, `Tekrar`, `Ana Menü`) |

## Ekran Görüntüleri

| Bölüm Seçimi (Ana Menü) | Yıldızlı Bölüm Sonucu |
| :---: | :---: |
| ![Ana Menü](screenshots/title.png) | ![Sonuç Ekranı](screenshots/result.png) |

## Godot 4.7.2 ile Çalıştırma ve Test

```powershell
# 1. Kaynakları içe aktar (opsiyonel ilk açılış)
Godot_v4.7.2-stable_win64.exe --headless --path . --import

# 2. Otomatik headless test paketini çalıştır (59 doğrulama kontrolü)
Godot_v4.7.2-stable_win64.exe --headless --path . --script res://tests/run_tests.gd

# 3. Oyunu 1280x720 pencere modunda başlat
Godot_v4.7.2-stable_win64.exe --path . --windowed --resolution 1280x720
```

## Proje Belgeleri

- [Oyun Tasarım Belgesi (`docs/OYUN-FIKRIM.md`)](docs/OYUN-FIKRIM.md)
- [Ses Üretim Betiği (`assets/audio/generate_audio.py`)](assets/audio/generate_audio.py)
- [Otomatik Doğrulama Testleri (`tests/run_tests.gd`)](tests/run_tests.gd)
