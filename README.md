# Godot 3D Arcade

### ▶️ [Tarayıcıda Hemen Oyna — Godot 3D Arcade Hub](https://mertincircioglu.github.io/godot-3d-arcade/)

[![Play in Browser](https://img.shields.io/badge/▶_Tarayıcıda_Oyna-Arcade_Hub-2ea44f?style=for-the-badge)](https://mertincircioglu.github.io/godot-3d-arcade/)
[![Godot 4.7.2](https://img.shields.io/badge/Godot-4.7.2_GL_Compatibility-478cbf?style=for-the-badge&logo=godotengine&logoColor=white)](https://godotengine.org/)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue?style=for-the-badge)](LICENSE)

**Godot 3D Arcade**, Godot 4.7.2 (`GDScript` + `GL Compatibility`) ve kodla sentezlenmiş prosedürel `.wav` ses efektleriyle geliştirilmiş **4 adet 3D hypercasual/arcade mini oyunun** tek bir ortak portföy ve tarayıcı portalında toplanmış koleksiyonudur. Her oyun 3 bölümlü ilerleme, 1–3 yıldız puanlama, kalıcı kayıt (`user://save.cfg`), kombo/güçlendirme sistemleri, duraklatma menüsü (`Esc`/`P`) ve portala geri dönüş (**Çıkış (Portal)**) içerir.

*A collection of 4 playable 3D mini-games built with Godot 4.7.2 (GDScript) & procedural WAV audio — featuring 3-stage progression, star ratings, combos, power-ups, headless test suites, and an instant-play WebGL Arcade Hub.*

---

## Oyunlar (Games)

| Oyun | Önizleme | Tür & Öne Çıkanlar | Doğrudan Oyna |
|---|---|---|---|
| **Sky Harbor Delivery**<br>*Gök Limanı Teslimat* | ![Sky Harbor Delivery](games/sky-harbor-delivery/screenshots/gameplay.png) | **Cozy 3D Teslimat • 3 Bölüm**<br>Renk kodlu paketler, rüzgâr akımları, fırtına yıldırımları, Kuyruk Rüzgârı & Altın Yıldız bonusları, 14 WAV ses. | [▶ Hemen Oyna](https://mertincircioglu.github.io/godot-3d-arcade/sky-harbor-delivery/)<br>[Klasör](games/sky-harbor-delivery/README.md) |
| **Orbit Fix Bot**<br>*Yörünge Tamir Botu* | ![Orbit Fix Bot](games/orbit-fix-bot/screenshots/gameplay.png) | **Aksiyon 3D • 3 Dalga**<br>Kriyo-ped şarjı, yangın söndürme & kaynak, yayılan alevlere karşı koruma kalkanı, meteor uyarısı, Turbo & Çift Soğutucu, 16 WAV ses. | [▶ Hemen Oyna](https://mertincircioglu.github.io/godot-3d-arcade/orbit-fix-bot/)<br>[Klasör](games/orbit-fix-bot/README.md) |
| **Lumen Garden**<br>*Işık Bahçesi* | ![Lumen Garden](games/lumen-garden/screenshots/gameplay.png) | **İzometrik 3D Bulmaca • 3 Bölüm**<br>Dönen aynalar, su savakları, ışını kesen hareketli bulut, renkli prizma filtreleri, Altın Çiy bonusu, ipucu (`H`), 15 WAV ses. | [▶ Hemen Oyna](https://mertincircioglu.github.io/godot-3d-arcade/lumen-garden/)<br>[Klasör](games/lumen-garden/README.md) |
| **Rush Cafe 3D**<br>*Hızlı Kafe 3D* | ![Rush Cafe 3D](games/rush-cafe-3d/screenshots/gameplay.png) | **Arcade Barista 3D • 3 Gün**<br>Espresso/Latte/Kapuçino/Pasta, müşteri sabrı & bahşiş, 3D Çöp Kutusu, günler arası yükseltmeler, Turbo çekirdek, 14 WAV ses. | [▶ Hemen Oyna](https://mertincircioglu.github.io/godot-3d-arcade/rush-cafe-3d/)<br>[Klasör](games/rush-cafe-3d/README.md) |

---

## Ortak Kontroller

| Tuş | İşlev |
|---|---|
| `W A S D` / `Ok Tuşları` | 3D arenada sabit yükseklikte hareket |
| `Space` | Birincil etkileşim (Paket Al / Söndür / Su Savağı / Malzeme Al·Servis·Çöp) |
| `E` | İkincil etkileşim (Teslim Et / Kaynak Yap / Ayna Döndür / Demle) |
| `Esc` / `P` | Duraklatma menüsü (`Devam Et`, `Tekrar`, `Ana Menü`, `Çıkış (Portal)`) |
| `R` / `H` | *Lumen Garden* özelinde bölümü sıfırla / ipucu göster |

---

## Depo Yapısı (Repository Structure)

```text
godot-3d-arcade/
├── README.md
├── LICENSE
├── hub/
│   └── index.html                  # GitHub Pages ortak Arcade Hub vitrini
└── games/
    ├── sky-harbor-delivery/        # Godot 4.7.2 projesi + tests/run_tests.gd + assets/audio/
    ├── orbit-fix-bot/              # Godot 4.7.2 projesi + tests/run_tests.gd + assets/audio/
    ├── lumen-garden/               # Godot 4.7.2 projesi + tests/run_tests.gd + assets/audio/
    └── rush-cafe-3d/               # Godot 4.7.2 projesi + tests/run_tests.gd + assets/audio/
```

---

## Yerelde Çalıştırma ve Test (Godot 4.7.2)

1. [Godot Engine 4.7.2](https://godotengine.org/) (Standard / GDScript) sürümünü açın.
2. `Import` üzerinden `games/<oyun-adi>/project.godot` dosyasını seçip `F5` ile çalıştırın.
3. Headless doğrulama testlerini çalıştırmak için:
   ```powershell
   & "Godot_v4.7.2-stable_win64.exe" --headless --path "games/sky-harbor-delivery" --script res://tests/run_tests.gd
   ```

---

## Lisans

Bu koleksiyon [MIT Lisansı](LICENSE) altında paylaşılmaktadır.
