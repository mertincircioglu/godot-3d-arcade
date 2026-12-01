Oyun Fikrim

GAMEUP  |  IŞIK BAHÇESİ (LUMEN GARDEN) 3D MİNİMAL BULMACA

Oyun fikri bölümünü doldurup belgenin tamamını Claude Code’da Opus 5.5 High’a ver. Ek başlangıç mesajı gerekmez. Claude net olmayan noktaları önce sorsun; yanıtlar netleşince ChatGPT Görsel Oluştur promptlarını versin. Ürettiğin görselleri aynı oturuma geri yükle. Asıl uygulaman eğitimlerin ardından yapılır.

## 1  Oyunun adı

Lumen Garden (Işık Bahçesi)

## 2  Oyuncu kim ve amacı ne

Godot 4 ile geliştirilen minimalist bir 3D izometrik bulmaca oyununda, küçük ve parlayan bir bahçe ruhunu (garden spirit) yönlendiriyorum. Yaklaşık 20 × 20 birimlik kompakt bir taş bahçe terasında dolaşarak döner aynaları çeviriyorum ve su savak kapaklarını açıp kapatıyorum. Amacım, 120 saniyelik alacakaranlık sayacı dolmadan önce altın güneş ışığı demetlerinin ve turkuaz su kanallarının aynı anda 3 solmuş kristal çiçeğe ulaşmasını sağlayıp bahçeyi yeniden canlandırmak. Kısa, ilk bakışta anlaşılan, her doğru bağlantıda görsel ve işitsel tatmin veren bir bulmaca deneyimi istiyorum.

## 3  Oyuncu neler yapabilsin

- **Hareket (`WASD` / `Ok Tuşları`)**: Bahçe ruhu sabit süzülme yüksekliğinde (`y = 0.8`) dört ana ve çapraz yönde akıcı biçimde hareket eder. Ruh, `20 × 20` birimlik taş teras sınırlarının dışına çıkamaz (`x, z ∈ [-9.5, +9.5]`). Katı ayna kaideleri, güneş sütunu, su havuzu ve kristal çiçek tabanlarının etrafından yuvarlatılmış çarpışma ile takılmadan kayarak geçer; zemine gömülü sığ su kanallarının üzerinden takılmadan süzülebilir.
- **Ayna Döndürme (`E` tuşu)**: Oyuncu bir döner ayna kaidesinin etkileşim menzilindeyken (`<= 2.2` birim) `E` tuşuna **bir kez** bastığında (`just_pressed`), o ayna saat yönünde **90°** döner (yaklaşık 0.2 saniyelik yumuşak dönüş animasyonuyla). Tek taraflı 45° aynalar her 90° dönüşte dört yönden birine bakar; yalnızca ön yansıtıcı yüzeye dik eksenden gelen güneş ışığını 90° saptırır, taş arka yüzey ışığı keser.
- **Su Savağı Açma/Kapatma (`Space` tuşu)**: Oyuncu bir su savak kapağının etkileşim menzilindeyken (`<= 2.2` birim) `Space` tuşuna **bir kez** bastığında (`just_pressed`), ilgili su savağı **Kapalı** ve **Açık** durumları arasında geçiş yapar. Kapak açıldığında turkuaz su kanal boyunca akarak bağlı çiçeğin havuzuna ulaşır; kapatıldığında akış kesilir.
- **Tam Manuel Kontrol**: Hem `E` hem `Space` yalnızca tekil tuş basımında tetiklenir; tuşları basılı tutmak aynayı sürekli döndürmez veya savağı art arda açıp kapatmaz. Eylemler otomatik gerçekleşmez. Geçerli bir hedeften uzakta `E` veya `Space` tuşuna basılırsa işlem yapılmaz, ekranda kısa Türkçe uyarı yazısı ve hafif uyarı sesi verilir.

## 4  Hedef ve oyun sonucu

- **3 Elle Tasarlanmış Bölüm ve İlerleme (`user://save.cfg`)**:
  - **Bölüm 1 — Güneş Terası (`90 sn`, 4 Ayna, 3 Savak, 3 Çiçek, 1 Altın Çiy Küresi)**: Temel ayna döndürme ve su savağı bulmacası + kısa Türkçe öğretici adımları.
  - **Bölüm 2 — Gölge Bulutu (`105 sn`, 5 Ayna, 3 Savak, 3 Çiçek, Hareket Eden Bulut, 1 Altın Çiy Küresi)**: Terasta düzenli gidip gelen gölge bulutu ışık demetini geçici olarak keser; doğru zamanlama ve hizalama gerektirir.
  - **Bölüm 3 — Prizma Mabedi (`120 sn`, 5 Ayna, 3 Savak, 3 Renkli Çiçek, 2 Renkli Prizma Filtresi, 2 Altın Çiy Küresi)**: Altın ışını **Turkuaz** ve **Eflatun** renklere kıran sabit kristal prizmalar; her çiçek yalnızca kendi renk eşleşmesindeki ışık + suyla canlanır.
  - **Kilit Açma ve Kayıt**: Başlangıçta Bölüm 1 açıktır; bir bölümde `≥1 yıldız` kazanıldığında bir sonraki bölümün kilidi açılır. En yüksek skor, en yüksek yıldız ve açık bölüm bilgisi `user://save.cfg` (masaüstü ve Web tarayıcı uyumlu) ile kalıcı saklanır.
- **Canlanma, Kombo, Güçlendirme ve Puanlama**:
  - Bir kristal çiçeğe **aynı anda** hem doğru renkte güneş ışığı demeti hem de su kanalı ulaştığında çiçek canlanır. Işık veya su kesilirse çiçek yeniden soluk/bekleme durumuna geçer.
  - **Kombo Çarpanı (`KOMBO x1/x2/x3`)**: İlk kez canlanan çiçek `100 × kombo` puan kazandırır (`14 sn` içinde ardışık çiçek canlandırmaları komboyu artırır) ve ekranda uçan puan yazısı (`+200 KOMBO x2!`) ile parçacık patlaması tetikler.
  - **Tekrar İstismarını Önleme (Anti-Exploit)**: Her çiçek için tek seferlik `odul_alindi` bayrağı tutulur. Savağı açıp kapatmak veya aynayı döndürüp geri çevirmek aynı çiçekten bir daha puan kazandırmaz.
  - **Altın Çiy Küresi (Toplanabilir Güçlendirme)**: Bahçedeki parlayan çiy küresine yaklaşınca toplanır: `+15 sn` ek süre, `8 sn` boyunca `%40` hız artışı ve `+50` puan verir.
  - **Hamle, İpucu (`H`), Hızlı Sıfırlama (`R`) ve Yıldız Eşikleri (`1–3 ★`)**: Her geçerli `E`/`Space` hamle sayacını artırır. `H` tuşu sıradaki yanlış açılı aynayı veya kapalı savağı ışık sütunuyla işaretler (yıldız cezası: o turda en fazla `2★`). Kazanmada kalan tam saniye başına `+5` süre bonusu eklenir; süre, hamle eşiği (`par_moves`) ve ipucu kullanımına göre `1–3 yıldız` verilir.
- **Kazanma, Kaybetme, Beraberlik ve Duraklatma (`Esc`/`P`)**:
  - **Kazanma**: Süre dolmadan (`süre > 0`) 3 kristal çiçeğin tamamı **aynı anda** canlanırsa (`3/3`) oyuncu kazanır ve `Sonuç` ekranında yıldızlar, rekor bilgisi ve `Sonraki Bölüm` / `Tekrar` / `Menü` düğmeleri açılır.
  - **Kaybetme / Eşitlik Kuralı**: Süre `0` değerine 3. çiçek canlanmadan önce ulaşırsa **veya** 3. çiçeğin canlanmasıyla tam aynı karede (`süre <= 0`) biterse oyuncu **kaybeder**.
  - **Duraklatma ve Yeniden Başlatma**: `Esc`/`P` oyunu dondurup duraklatma menüsünü açar. `R` veya `Yeniden Başlat` tüm aynaları, savakları, çiçekleri, çiy kürelerini, hamle/kombo/puan/süreyi temiz biçimde sıfırlar.

## 5  Dünya ve görsel tarz

Huzurlu, net ve ferah 3D minimalist bulmaca estetiği:
- **Renk Paleti**: Sıcak krem ve kumtaşı teras karoları (`#EDE0C8`, `#D9C3A3`), taş kanal ve kaide gövdelerinde yumuşak taş kahverengisi (`#A9947A`), berrak turkuaz su kanalları ve havuzu (`#2EC4B6`, `#48DBE0`), altın güneş ışığı demetleri (`#FFD166`, `#FFEA9F`), yarı saydam soluk beyaz / açık camgöbeği parlayan bahçe ruhu (`#E8FCFF`, `#7EE8FA`), solmuş durumda mat koyu mor kristal çiçekler (`#6B5B7B`), canlandığında parlak zümrüt yapraklı (`#2ECC71`) ve eflatun-pembe parlayan (`#E056FD`, `#FF6EC7`) kristal çiçekler.
- **Geometri ve Işık**: Yuvarlatılmış low-poly formlar, düz ve hafif mat taş yüzeyler üzerinde ışık demeti ve kristallerde yumuşak parlaklık (emission). Tek bir yumuşak yönlü güneş ışığı ve tek temiz gölge; göze batmayan sade çevre düzeni. Kaliteyi renk uyumu, temiz oranlar ve okunaklı kompozisyon verir.

## 6  Görünüm ve oynanacak cihaz

Godot 4 içinde gerçek 3D geometri ve sabit yükseklikte hareket. Yaklaşık `20 × 20` birimlik taş bahçe terasının tamamını 16:9 kadraj içinde net biçimde gösteren, yukarıdan eğimli **sabit ortografik kamera**. Nesnelerin hem üst yüzeyi hem yan yüksekliği görünür; kamera ruhu takip etmez, yakınlaşmaz veya dönmez. Masaüstünde klavye ile yatay 16:9 oynanır. Mobil bulmaca oyunu estetiğinde temiz ve büyük okunaklı öğeler taşır; ilk sürümde mobil derleme gerekmez.

## 7  Mutlaka olsun veya olmasın

- **Türkçe Arayüz ve Kontroller**:
  - Üst gösterge panelinde: `Süre` (`120 sn`), `Puan` (`0`), `Canlanan Çiçek` (`0/3`) ve her çiçek için ayrı **Işık / Su Bağlantı Göstergeleri** (güneş + su damlası ikonlarıyla anlık bağlantı durumu).
  - Alt köşede net tuş ipuçları: `WASD / Ok: Hareket`, `E: Aynayı Döndür`, `Space: Savağı Aç/Kapat`.
  - Ekranlar ve düğmeler: `Başla` ekranı, `Sonuç` ekranı (kazanma/kaybetme başlığı, puan ve süre özeti), `Yeniden Başlat` düğmesi, `Ses Aç/Kapat` düğmesi ve `Ses Düzeyi` kaydırıcısı.
- **Kodla Üretilen Sesler (Harici ses paketi yok)**:
  1. Yumuşak bahçe ruhu süzülme döngüsü (hafif, huzurlu armonik uğultu)
  2. Ayna taşı dönüş tıkırtısı + hafif kristal çınlaması (`E`)
  3. Su savağı ahşap/taş kapak tok sesi + su akış şırıltısı (`Space`)
  4. Kristal çiçek canlanma akoru (çiçek açtığında sıcak parlak arpej/akor)
  5. Arayüz düğme tıklama sesi
  6. Geçersiz eylem uyarı sesi (hedef dışında `E` / `Space` basımında yumuşak uyarı tonu)
  7. Kazanma melodisi ve kaybetme melodisi
- **Görsel Geri Bildirim ve Efektler**:
  - Altın güneş ışığı demetinde hafif parıltılı titreşim (shimmer), savak açıldığında kanalda akış dalgası animasyonu, çiçek canlandığında ölçek büyümesi ve kristal parıltısı.
  - Hedef dışında `E` veya `Space` basıldığında kısa Türkçe uyarı mesajı (`"Yakında ayna yok!"` / `"Yakında su savağı yok!"`) ve hafif uyarı sesi.
- **Olmasın**: Gerçekçi dokular, dış 3D model veya ses paketleri, karmaşık parçacık sisi/dumanı, açık dünya veya kamera takibi, otomatik ayna çevirme veya otomatik savak açma.


Claude için çalışma talimatı

Bu bölümü değiştirme. Claude belgeyle birlikte okuyup uygular.

## Önce belirsizlikleri sor

Belgeyi oku; ek başlangıç mesajı bekleme. Oyun fikri, manuel/otomatik eylemler, tuşlar, bitiş koşulları veya görsel hedefte eksik ya da çelişen önemli karar varsa önce kısa sorular sor ve yanıtımı bekle. Bu noktalar netleşmeden görsel promptu veya kod üretme. “Buraya yaz” alanını cevap sayma. Açıkça “Claude seçsin/planlasın” dediğim tercihleri sen belirle; rutin teknik kararları bana yükleme. Kurulum yolu gibi üretim ayrıntılarını görseller geri geldiğinde ele al. Belirttiğim tuşları veya manuel eylemleri kendi kendine otomatiğe çevirme.

## Ardından iki ChatGPT görsel promptu ver

Kararlar netse ilk üretimin iki ayrı kopyalanabilir prompt olsun: önce oyunun arayüzsüz konsepti, sonra aynı sahnenin arayüzlü hâli. Belgedeki stil, kamera, renk, nesne oranı, düzen ve platformu somut tarif et; uygulanabilir Godot kapsamını koru. İkinci prompt ilk resmi referans alsın; sahneyi yeniden tasarlamasın. Göstergeler ve sahnedeki nesneler tek bir tutarlı oyun anını anlatsın. Arayüzde kararlaştırdığımız tuşlar görünsün. Tasarım referansı istediğini belirt; çalışan oyun görüntüsü diye sunma.

## Referans görselleri geri iste

Promptlardan sonra “Bunları ChatGPT Görsel Oluştur’da sırayla kullan. Seçtiğin konsept ve arayüz görsellerini bu Claude Code oturumuna ekle veya proje klasörüne kaydedip yollarını paylaş” de. Görseller gelmeden kodlamaya başlama. Ek bir başlangıç promptu hazırlamamı isteme.

## Referansı sadakatle uygula

Görselleri yalnız esin kaynağı değil somut tasarım hedefi kabul et; genel benzerlikle yetinme. Kamera açısı ve yakınlığı, sahne yerleşimi, nesne siluetleri/oranları, renkler, ışık, gölgeler ve arayüzün konum, boyut, tipografi ve boşluklarını tek tek eşleştir. Godot’da işlevsel sahne ve arayüz oluştur; oyun alanını tek resimle taklit etme. 3D görseli hazır model sayma. Aynı kamera ve çözünürlükte gerçek oyun görüntüsü alıp referansla karşılaştır; büyük farkları düzelt ve yeniden kontrol et. Referansla belge çelişirse sor. Bir ayrıntıyı uygulayamıyorsan sessizce sadeleştirme; farkı ve çözüm seçeneklerini önce açıkla. Görsel doğrulama yapamıyorsan bunu söyle, benden gerekli görüntüyü iste.

## Sesleri kendin üret ve oyuna bağla

Ses zorunludur; sessiz sürümü tamamlandı sayma. Oyuna uygun kısa efektleri ve gerekiyorsa döngü sesini kodla sentezleyip ses dosyası olarak veya Godot içinde üret. Kullanıcıdan ses bulmasını isteme. Her sesi doğru olayla eşleştir; başarısız eylemde başarı sesi çalmasın. Ses düzeyi ile aç/kapat kontrolü ekle. Yeniden başlatmada sesler üst üste birikmesin; sesler rahatsız edici veya bozuk çıkmasın. Gerçek oynatmayı kontrol et; dinleyemediğin sonucu doğrulandı sayma ve gerekli dinleme kontrolünü bana söyle.

## Oyunu tamamla ve doğrula

Godot sürümünü kontrol et; kuralları, sahneleri, görselleri, animasyonları ve sesleri sen planlayıp seçili proje klasöründe uygula. Opus 5.5 High ile tamamlanabilir kapsamda kal; yeni özellikler ekleyerek işi büyütme. Her adım için yeni prompt bekleme. Belirtilmeyen önemli davranışları sor; çözüm ayrıntılarını sen seç. Tuş eşlemelerini, kaynak sınırlarını, tekrar eylemi, bitişi ve yeniden başlamayı test et. Dosya erişimin yoksa aynı belge ve görsellerle Claude Code’a geçişi kısaca anlat. Gerekli kullanıcı işlemini açıkça belirt; yapmadığın testi başarılı sayma. Sonunda projeyi, çalıştırma yolunu, referanstan kalan farkları ve eksikleri ver.
