[← Godot 3D Arcade Ana Vitrine Dön](../../README.md) | [Arcade Hub](https://mertincircioglu.github.io/godot-3d-arcade/)

# Sky Harbor Delivery (Gök Limanı Teslimat)

### ▶️ [Tarayıcıda Hemen Oyna](https://mertincircioglu.github.io/godot-3d-arcade/sky-harbor-delivery/)

[![Play in Browser](https://img.shields.io/badge/▶_Tarayıcıda_Oyna-GitHub_Pages-2ea44f?style=for-the-badge)](https://mertincircioglu.github.io/godot-3d-arcade/sky-harbor-delivery/)

**Sky Harbor Delivery (Gök Limanı Teslimat)**, bulutların üzerindeki renkli bir gök limanında ahşap-turkuaz gök teknesiyle (`sky-skiff`) renk kodlu kargo paketlerini manuel olarak alıp eşleşen rıhtımlara yetiştirdiğiniz, **3 bölümlü**, yıldız/kombo sistemli ve güçlendirmeli rahatlatıcı (cozy) 3D izometrik hypercasual teslimat oyunudur.

*A cozy 3D isometric hypercasual delivery game built in Godot 4.7.2 (`GL Compatibility`, Web & Desktop), featuring 3 progressive levels, 1–3 star ratings with persistent saves, wind currents, storm lightning hazards, collectible power-ups, combo multipliers, procedural 16-bit WAV audio, and a full Turkish HUD.*

![Sky Harbor Delivery Oynanış](screenshots/gameplay.png)

---

## Bölümler ve Özellikler (Levels & Features)

- **3 Aşamalı Bölüm İlerlemesi (`user://save.cfg` kalıcı kayıt + kilit açma):**
  1. **Bölüm 1 — Güneşli Liman:** Sakin sular, `4` paket teslimatı, `105 sn`, yeni oyuncular için kısa Türkçe öğretici ipuçları.
  2. **Bölüm 2 — Rüzgâr Akımları:** `6` paket teslimatı, `110 sn`, tekneyi akış yönünde iten 2 animasyonlu rüzgâr koridoru (Bölüm 1'den `>=1★` ile açılır).
  3. **Bölüm 3 — Fırtına Limanı:** `8` paket teslimatı, `120 sn`, rüzgâr akımları + `2.0 sn` uyarı gölgesiyle düşen yıldırım bulutları (`-25` yakıt cezası; Bölüm 2'den `>=1★` ile açılır).
- **Kombo, Güçlendirmeler ve Görsel Geri Bildirim (Juice):**
  - `16 sn` içinde ardışık teslimatlarda **Kombo Çarpanı** (`KOMBO x2+`, kademe başına `+50` ek puan) ve 3D sahnede uçan puan yazıları.
  - Toplanabilir **Kuyruk Rüzgârı** (`6 sn` `+45%` hız, `+25` yakıt, `+75` puan) ve **Altın Yıldız** (`+100` puan + kombo süresi yenileme).
  - Parçacık patlamaları, hafif kamera sarsıntısı, son `10` saniyede nabız atan süre sayacı ve hızlanan rüzgâr ambiyansı.
  - Bölüm sonu **1–3 yıldız** değerlendirmesi, zaman bonusu, rekor takibi ve `Sonraki Bölüm / Tekrar / Ana Menü` akışı.
- **14 Adet Sentezlenmiş `.wav` Ses Varlığı:** `Master` (limiter'lı) / `Ambience` / `SFX` / `UI` bus mimarisi, `Ses Aç/Kapat` ve `Ses Düzeyi` kontrolleri.

## Kontroller (Controls)

| Tuş / Kontrol | Eylem |
| :--- | :--- |
| `WASD` / `Ok Tuşları` | Gök teknesini sabit `Y = 0.6` yüksekliğinde hareket ettirir |
| `Space` (tek basış) | Merkezdeki renkli kargo paketini tekneye alır (`+50` puan) |
| `E` (tek basış) | Eşleşen renkli rıhtıma paketi teslim eder (`-50` yakıt, `+100` puan + kombo) |
| Merkez İskelede `2.0 sn` Durma | Yakıt `< 100` iken rüzgâr yakıtını `100` seviyesine doldurur |
| `Esc` / `P` | Duraklatma menüsünü açar / kapatır (`Devam Et`, `Yeniden Başlat`, `Ana Menü`) |
| `Ses Aç/Kapat` & `Ses Düzeyi` | Ana ses çıkışını (`Master` bus) sessize alır ve ses düzeyini ayarlar |

## Ekran Görüntüleri (Screenshots)

| Bölüm Seçim Menüsü | Oynanış (Bölüm 2 — Rüzgâr & Kombo) | Yıldızlı Sonuç Ekranı |
| :---: | :---: | :---: |
| ![Menü](screenshots/title.png) | ![Oynanış](screenshots/gameplay.png) | ![Sonuç](screenshots/result.png) |

## Godot 4.7.2 ile Çalıştırma ve Test (Running & Testing)

> Not: Windows üzerinde komut satırından çalıştırırken `_console.exe` yerine doğrudan `Godot_v4.7.2-stable_win64.exe` kullanın.

```powershell
$GODOT = "C:\Users\Mert İncircioğlu\OneDrive\Desktop\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe"
$REPO = "C:\Users\Mert İncircioğlu\.gemini\antigravity\scratch\repos\sky-harbor-delivery"

# 1. Varlıkları içe aktar
& $GODOT --headless --path $REPO --import

# 2. Headless doğrulama testlerini çalıştır (exit 0)
& $GODOT --headless --path $REPO --script res://tests/run_tests.gd

# 3. Oyunu 1280x720 pencerede başlat
& $GODOT --path $REPO --windowed --resolution 1280x720
```

## Proje Yapısı (Project Structure)

- `scenes/Main.tscn` — Ana oyun sahnesi
- `scripts/main.gd` — 3 bölümlü oyun döngüsü, kombo, güçlendirmeler, yıldırım, duraklatma ve ekran görüntüsü yakalama
- `scripts/game_constants.gd` — 3 bölüm tanımı, yıldız eşikleri, palet ve denge sabitleri
- `scripts/save_manager.gd` — `user://save.cfg` kalıcı rekor/yıldız ve bölüm kilidi yönetimi
- `scripts/harbor_world.gd` — 3D izometrik gök limanı, rüzgâr koridorları, yıldırım uyarı/darbe efektleri, güçlendirme ve parçacıklar
- `scripts/sky_skiff.gd` — Ahşap-turkuaz gök teknesi hareketi, rüzgâr itişi, hız artışı ve dümen izi
- `scripts/mesh_factory.gd` — Düşük poligonlu 3D geometri ve mat materyal üreticisi
- `scripts/hud_ui.gd` — Türkçe HUD, 3 bölümlü menü, duraklatma, yıldızlı sonuç ekranı ve uçan puan yazıları
- `scripts/audio_manager.gd` — `Master` / `Ambience` / `SFX` / `UI` bus yönetimi ve 14 tekil WAV oynatıcısı
- `assets/audio/` — Kodla sentezlenmiş 14 adet 16-bit 44100 Hz `.wav` ses dosyası
- `tests/run_tests.gd` — Otomatik headless doğrulama betiği (`10/10` suite)
- `docs/OYUN-FIKRIM.md` — Güncel GAMEUP oyun tasarım belgesi
