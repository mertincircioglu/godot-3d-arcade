[← Godot 3D Arcade Ana Vitrine Dön](../../README.md) | [Arcade Hub](https://mertincircioglu.github.io/godot-3d-arcade/)

# Rush Cafe 3D (Hızlı Kafe 3D)

### ▶️ [Tarayıcıda Hemen Oyna](https://mertincircioglu.github.io/godot-3d-arcade/rush-cafe-3d/)

[![Play in Browser](https://img.shields.io/badge/▶_Tarayıcıda_Oyna-GitHub_Pages-2ea44f?style=for-the-badge)](https://mertincircioglu.github.io/godot-3d-arcade/rush-cafe-3d/)

Godot 4.7.2 ile geliştirilmiş, sabit ortografik kameralı, sıcak pastel low-poly estetiğine sahip 3 bölümlü **3D hypercasual arcade barista** oyunu.  
*A cozy 3-day single-player 3D hypercasual arcade barista game built with Godot 4.7.2, featuring 3 escalating days, customer patience & tips, combo multipliers, collectible Turbo power-ups, between-day upgrades, persistent star progression, and 14 code-synthesized WAV sounds.*

![Rush Cafe 3D Oynanış](screenshots/gameplay.png)

## Bölümler ve Yeni Özellikler (3-Day Progression & Features)

| Bölüm | Süre | Hedef | Öne Çıkan Mekanikler |
| :--- | :--- | :--- | :--- |
| **Gün 1: Sakin Sabah** | `90 sn` | `5` Sipariş | Temel tarifler (`Espresso`, `Latte`, `Kurabiye`), öğretici ipucu şeridi, sabır çubuğu |
| **Gün 2: Tatlı Öğlen** | `95 sn` | `7` Sipariş | Yeni tarifler (`Kapuçino` ve `Pasta` vitrini), hızlı servis bahşişi (`+30`), **Altın Çekirdek Turbo** güçlendirmesi |
| **Gün 3: Yoğun Saat** | `100 sn` | `9` Sipariş | Aynı anda **3 aktif sipariş kartı**, 3. müşteri ve **Yoğun Saat** (`+25` bonus puan, daha hızlı tempo) |

- **1–3 Yıldız & Kalıcı Kayıt (`user://save.cfg`):** Her gün sonunda puana göre 1–3 yıldız kazanılır; önceki günden en az 1 yıldız alınca sıradaki gün açılır. En yüksek skorlar ve yıldızlar tarayıcıda da kalıcı olarak saklanır.
- **Günler Arası Yükseltme Seçimi:** Gün 1 ve Gün 2 tamamlandığında sonraki gün için `Hızlı Demleme (-0.5 sn)`, `Hızlı Hareket (+%20)` veya `+Sabır (+%25)` yükseltmelerinden biri seçilebilir.
- **Kombo, Bahşiş & Juice:** Ardışık zamanında servislerde `KOMBO x2` → `x4` çarpanı, sabır `%60+` iken `+30 BAHŞİŞ!`, uçan puan yazıları, 3D konfeti parçacıkları, hafif kamera sarsıntısı ve son 10 saniyede nabız atan süre sayacı.
- **Tarifler:**
  - **Espresso:** `1× Kahve Çekirdeği` → Demle (`E`)
  - **Latte:** `1× Kahve Çekirdeği + 1× Süt` → Demle (`E`)
  - **Kapuçino:** `1× Kahve Çekirdeği + 2× Süt` → Demle (`E`)
  - **Kurabiye / Pasta:** Tepsiden/vitrinden `Space` ile alınıp doğrudan servis edilir.

## Kontroller (Controls)

| Tuş / Kontrol | Eylem |
| :--- | :--- |
| `WASD` / `Ok Tuşları` | Kafe zemininde sabit yükseklikte hareket |
| `Space` (tek basış) | Malzeme al / geri bırak, istasyona koy / hazır içeceği al, **Çöp Kutusuna at (`ÇÖP`)**, servis et (maks. 1 ürün) |
| `E` (tek basış) | Demleme istasyonunda otomatik demlemeyi başlat (`2.0 sn`, yükseltme/Turbo ile daha hızlı) |
| `Esc` / `P` | Duraklatma menüsü (`Devam Et`, `Tekrar`, `Ana Menü`) |
| `Ses Aç/Kapat` & `Ses Düzeyi` | Ana ses çıkışı ve ses seviyesi kontrolü |
| `Yeniden Başlat` | Aktif günü başlangıç durumuna sıfırlar |

## Ekran Görüntüleri (Screenshots)

| Bölüm Seçimi Menüsü | Yıldızlı Sonuç & Yükseltme Seçimi |
| :---: | :---: |
| ![Bölüm Seçimi](screenshots/title.png) | ![Sonuç Ekranı](screenshots/result.png) |

## Çalıştırma ve Test (Godot 4.7.2)

```powershell
$GODOT = "C:\Users\Mert İncircioğlu\OneDrive\Desktop\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe"
$REPO = "C:\Users\Mert İncircioğlu\.gemini\antigravity\scratch\repos\rush-cafe-3d"

# Varlık içe aktarma
Start-Process -FilePath $GODOT -ArgumentList "--headless","--path","`"$REPO`"","--import" -Wait -NoNewWindow

# Headless testleri çalıştırma (10/10 paket)
Start-Process -FilePath $GODOT -ArgumentList "--headless","--path","`"$REPO`"","--script","res://tests/run_tests.gd" -Wait -NoNewWindow

# Oyunu başlatma
Start-Process -FilePath $GODOT -ArgumentList "--path","`"$REPO`""
```
