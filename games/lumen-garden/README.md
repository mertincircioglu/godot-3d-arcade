[← Godot 3D Arcade Ana Vitrine Dön](../../README.md) | [Arcade Hub](https://mertincircioglu.github.io/godot-3d-arcade/)

# Lumen Garden (Işık Bahçesi)

### ▶️ [Tarayıcıda Hemen Oyna](https://mertincircioglu.github.io/godot-3d-arcade/lumen-garden/)

[![Play in Browser](https://img.shields.io/badge/▶_Tarayıcıda_Oyna-GitHub_Pages-2ea44f?style=for-the-badge)](https://mertincircioglu.github.io/godot-3d-arcade/lumen-garden/)

**Lumen Garden (Işık Bahçesi)**, Godot 4.7.2 ile geliştirilmiş, tarayıcıda ve masaüstünde oynanabilen minimalist bir 3D izometrik ışık ve su bulmaca oyunudur. Bahçe ruhunu yönlendirerek aynaları döndür, su savaklarını aç, çiy kürelerini topla ve süre dolmadan 3 kristal çiçeği aynı anda canlandır!

*Minimalist 3D isometric sunlight & water puzzle game built in Godot 4.7.2 with 3 handcrafted levels, moving shadow clouds, color-refracting prism filters, combo multipliers, collectible dewdrop power-ups, star ratings, persistent saves, and full procedural audio.*

![Lumen Garden Gameplay](screenshots/gameplay.png)

---

## Bölümler ve Özellikler / Levels & Features

- **3 Elle Tasarlanmış Bölüm ve İlerleme (`user://save.cfg`):**
  1. **Bölüm 1 — Güneş Terası (`90 sn`, 4 Ayna, 3 Savak):** Temel ışık yansıtma, su kanalı akışı, kısa Türkçe öğretici ipuçları ve Altın Çiy Küresi bonusu.
  2. **Bölüm 2 — Gölge Bulutu (`105 sn`, 5 Ayna, 3 Savak):** Terasta gidip gelen gölge bulutu ışık demetini keser; zamanlama ve strateji gerektirir.
  3. **Bölüm 3 — Prizma Mabedi (`120 sn`, 5 Ayna, 2 Renkli Prizma):** Altın ışını **Turkuaz** ve **Eflatun** renklere kıran kristal prizmalar ve renk eşleşmeli kristal çiçekler.
- **1–3 Yıldız Puanlama & Kilit Açma:** Her bölüm sonunda süre, hamle sayısı ve ipucu kullanımına göre `1–3 yıldız` kazanılır; `≥1` yıldız sonraki bölümü açar. En yüksek skor ve yıldızlar `user://save.cfg` içinde kalıcı olarak saklanır.
- **Kombo, Güçlendirme ve Juice:** Ardışık hızlı canlanmalarda `KOMBO x2 / x3` çarpanı ve uçan puan yazıları, toplanabilir **Altın Çiy Küresi** (`+15 sn` + `8 sn` `%40` hız artışı + `+50` puan), parçacık patlamaları, hafif kamera sarsıntısı ve son 10 saniyede nabız atan süre göstergesi.
- **Akış ve Erişilebilirlik:** `Esc`/`P` duraklatma menüsü, `R` hızlı bölüm sıfırlama, `H` ipucu ışığı (yıldız cezası), Türkçe arayüz ve `15` adet prosedürel sentezlenmiş `.wav` ses efekti (`Master` limiter + `Ses Aç/Kapat` + `Ses Düzeyi`).

---

## Kontroller / Controls

| Tuş / Key | Eylem | Açıklama |
| :--- | :--- | :--- |
| `WASD` / `Ok Tuşları` | Hareket | Bahçe ruhunu sabit `y = 0.8` yüksekliğinde taş terasta yönlendirir. |
| `E` | Aynayı Döndür (`90°`) | Menzildeki (`<= 2.2`) aynayı manuel tek basışla saat yönünde `90°` döndürür. |
| `Space` | Su Savağını Aç/Kapat | Menzildeki (`<= 2.2`) su savağını manuel tek basışla `Açık` / `Kapalı` yapar. |
| `H` | İpucu | Sıradaki yanlış açılı aynayı veya kapalı savağı ışık sütunuyla işaretler (maks 2★). |
| `R` | Bölümü Sıfırla | Mevcut bölümü anında başlangıç durumuna döndürür. |
| `Esc` / `P` | Duraklat | Duraklatma menüsünü açar/kapatır (`Devam Et`, `Bölümü Sıfırla`, `Ana Menü`). |

---

## Ekran Görüntüleri / Screenshots

| Bölüm Seçim Menüsü | Bölüm Sonu Yıldız Ekranı |
| :---: | :---: |
| ![Title Menu](screenshots/title.png) | ![Result Screen](screenshots/result.png) |

---

## Godot 4.7.2 ile Çalıştırma ve Doğrulama

```powershell
# 1. Varlıkları içe aktar (headless)
& "<GODOT_4_7_2_EXE>" --headless --path . --import

# 2. Otomatik testleri çalıştır (headless — 51 assertion)
& "<GODOT_4_7_2_EXE>" --headless --path . --script res://tests/run_tests.gd

# 3. Oyunu 1280x720 pencerede başlat
& "<GODOT_4_7_2_EXE>" --path . --windowed --resolution 1280x720
```

## Lisans / License

`LICENSE` dosyasına bakınız.
