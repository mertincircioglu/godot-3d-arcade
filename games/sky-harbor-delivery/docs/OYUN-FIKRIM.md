Oyun Fikrim

GAMEUP  |  GÖK LİMANI TESLİMAT (SKY HARBOR DELIVERY) 3D HYPERCASUAL

Oyun fikri bölümünü doldurup belgenin tamamını Claude Code’da Opus 5.5 High’a ver. Ek başlangıç mesajı gerekmez. Claude net olmayan noktaları önce sorsun; yanıtlar netleşince ChatGPT Görsel Oluştur promptlarını versin. Ürettiğin görselleri aynı oturuma geri yükle. Asıl uygulaman eğitimlerin ardından yapılır.

## 1  Oyunun adı

Sky Harbor Delivery (Gök Limanı Teslimat)

## 2  Oyuncu kim ve amacı ne

Bulutların üzerinde süzülen küçük, sıcak bir gök limanında ahşap gövdeli ve turkuaz detaylı sevimli bir gök teknesi (sky-skiff) kullanıyorum. Amacım 120 saniyelik fırtına geri sayımı bitmeden merkez iskeledeki dört farklı renkli kargo paketini alıp her birini eşleşen renkteki teslimat rıhtımına ulaştırmak. Kısa, tek bakışta anlaşılan, manuel karar ve zamanlama hissi veren rahatlatıcı (cozy) bir 3D izometrik hypercasual teslimat oyunu istiyorum.

## 3  Oyuncu neler yapabilsin

WASD veya ok tuşlarıyla dört yönde ve çaprazda pürüzsüz hareket edilsin. Gök teknesi sabit bir süzülme yüksekliğinde (`Y = 0.6`) kalsın; zıplama veya serbest yükselme/alçalma olmasın. `Space` tuşuna bir kez basıldığında (`just_pressed`), tekne boşsa ve merkezdeki bir kargo paketinin etkileşim menzilindeyse (`2.5` birim) o paketi tekneye alsın; tekne aynı anda en fazla 1 paket taşıyabilsin. `E` tuşuna bir kez basıldığında (`just_pressed`), tekne elindeki paketle eşleşen renkteki teslimat rıhtımının menzilindeyse (`2.8` birim) ve yakıt yeterliyse paketi o rıhtıma bıraksın. Alma (`Space`) ve bırakma (`E`) kesinlikle otomatik olmasın; tuşa basılı tutmak da eylemi tekrarlamasın. Yalnız rüzgâr yakıtı/yelken enerjisi dolumu, merkez dolum iskelesinin üzerinde tamamen hareketsiz `2.0` saniye bekleyince otomatik gerçekleşsin; tekne hareket ederse veya dolum alanından çıkarsa bekleme sayacı sıfırlansın ve yakıt zaten `100` ise dolum başlamasın. Tekne ~24 × 24 birimlik liman sınırlarının dışına çıkamasın; alçak bulut şamandıralarının üstünden geçebilsin, yüksek iskele direkleri veya fenerler gibi engellerin etrafından takılmadan pürüzsüz kayarak geçsin.

## 4  Hedef ve oyun sonucu

Oyun artan zorlukta **3 bölümden** oluşur ve her bölüm sonunda kazanılan puanla **1–3 yıldız** verilir (`user://save.cfg` ile en yüksek skor ve yıldızlar kalıcı saklanır; bir sonraki bölüm önceki bölümden en az `1` yıldız alınarak açılır):
- **Bölüm 1 (Güneşli Liman):** `4` teslimat, `105 sn`, sakin sular ve kısa öğretici ipuçları (`2★ >= 720`, `3★ >= 920`).
- **Bölüm 2 (Rüzgâr Akımları):** `6` teslimat, `110 sn`, tekneyi akış yönünde iten 2 rüzgâr koridoru (`2★ >= 1100`, `3★ >= 1380`).
- **Bölüm 3 (Fırtına Limanı):** `8` teslimat, `120 sn`, rüzgâr akımları + `2.0 sn` uyarı gölgesiyle düşen yıldırım saldırıları (isabette `-25` yakıt ve kombo sıfırlanması; `2★ >= 1500`, `3★ >= 1850`).

Başlangıç durumu: yakıt `100` (en fazla `100`), puan `0`, merkez kargo noktalarında teslim edilmeyi bekleyen `4` farklı renkli paket (Mercan Kırmızısı, Güneş Sarısı, Zümrüt Yeşili, Lavanta Moru), teknede taşınan paket yok ve teslim edilmiş paket `0/N`. Hareket yakıt harcamaz. Paket alma (`Space`) yakıt harcamaz ve `+50` puan verir. Paket teslimi (`E`) için en az `50` yakıt gerekir, `50` yakıt harcar ve `+100` puan verir; `16 sn` içinde yapılan ardışık hızlı teslimatlarda **kombo çarpanı** (`KOMBO x2+`, her kademede `+50` ek puan) kazanılır. Arenada periyodik doğan **Kuyruk Rüzgârı** (`6 sn` `+45%` hız, `+25` yakıt, `+75` puan) ve **Altın Yıldız** (`+100` puan, kombo süresi yenileme) bonusları toplanabilir. Yakıt `100`’den azsa merkez dolum iskelesinde `2.0` saniye hareketsiz kalınca yakıt doğrudan `100`’e dolar. Tekrar istismarını önlemek için: tuşu basılı tutmak, zaten paket taşırken `Space` basmak, yanlış renkli rıhtımda `E` basmak veya teslimatı tamamlanmış bir rıhtımda tekrar `E` basmak hiçbir işlem yapmaz, komboyu sıfırlar ve ek puan vermez. Süre bitmeden hedef teslimat sayısı tamamlanırsa kazanılır (kalan tam saniye `× 2` zaman bonusu eklenir); süre son teslimattan önce veya son teslimatla aynı anda `0`’a ulaşırsa kaybedilir. `Esc`/`P` ile oyun duraklatılabilir (`Devam Et`, `Yeniden Başlat`, `Ana Menü`). Bitişte tüm hareket/eylemler durur; `Yeniden Başlat` ile sahne, yakıt, puan, kombo, süre ve sesler temizce sıfırlanır.

## 5  Dünya ve görsel tarz

Temiz, renkli ve sıcak (cozy) 3D hypercasual gök limanı tarzı. Gökyüzü-deniz karışımı sakin açık mavi zemin (`#6EC6E6` / `#3E9BBF`), kenarlarda krem-beyaz (`#F7F9FC`) yuvarlatılmış stilize bulut adacıkları ve ahşap şamandıralar. Merkezde sıcak meşe ahşabı (`#B87A4B` / `#D9A066`) dokulu büyük bir merkez iskele, ortasında parlak turkuaz-altın (`#3CE0D0` / `#FFD166`) rüzgâr dolum halkası ve çevresinde 4 renkli paket bekleme noktası. Alanın dört köşe/kenarında 4 belirgin renk kodlu teslimat rıhtımı (her birinde renkli platform, küçük ahşap direk ve fener): Mercan Kırmızısı (`#E85D5A`), Güneş Sarısı (`#F2B830`), Zümrüt Yeşili (`#4CAF6E`) ve Lavanta Moru (`#9B6BE2`). Oyuncunun gök teknesi sıcak ahşap gövdeli (`#A86434`), turkuaz küpeşteli (`#26C6DA`), krem yelkenli (`#FFF8E7`) ve kargo güvertesi üstten net görünen sevimli bir siluete sahip olsun. Yuvarlatılmış düşük poligonlu basit geometriler, düz renkli hafif mat yüzeyler, tek yumuşak yönlü güneş ışığı (`DirectionalLight3D`) ve tek sade gölge. Kaliteyi renk uyumu, temiz oranlar ve düzenli kompozisyon versin.

## 6  Görünüm ve oynanacak cihaz

Godot 4 içinde gerçek 3D geometri ve sabit yükseklikte düzlemsel hareket. Yaklaşık `24 × 24` birimlik tüm liman alanını tek seferde kadraja alan, yukarıdan ~42°–45° eğimli sabit izometrik ortografik kamera. Rıhtımların, teknenin ve paketlerin hem üstü hem yan yüzleri net görünsün; kamera tekneyi takip etmesin veya dönmesin. Bilgisayarda klavye ile oynanan, yatay `16:9` (ör. `1280×720`) masaüstü eğitim demosu. Görsel dil olarak modern mobil hypercasual oyun estetiği taşısa da ilk sürümde mobil derleme veya dokunmatik kontrol gerekmiyor.

## 7  Mutlaka olsun veya olmasın

Tamamen Türkçe arayüz: üst bölümde **Yakıt** çubuğu ve sayısal değeri (`100/100`), **Süre** sayacı (`120 sn`), **Puan** (`0`), **Teslimat** sayacı (`0/4`) ve taşınan paket rozeti; alt bölümde `WASD / Oklar: Hareket`, `Space: Paket Al`, `E: Teslim Et` tuş ipuçları; **Başla** ekranı, **Sonuç** ekranı (`Kazandın!` / `Süre Doldu!`), **Yeniden Başlat** düğmesi, **Ses Aç/Kapat** düğmesi ve **Ses Düzeyi** ayarı. Sesler kodla sentezlensin (dış ses paketi istemeden): tekne motor/rüzgâr süzülme döngü sesi, 2 saniyelik dolum ilerleme uğultusu ve dolum tamamlanma çanı, paket alma pop sesi, teslimat başarı çanı, düğme tıklama sesi, geçersiz eylem uyarı sesi ve kazanma/kaybetme jingle’ları. Tekne arkasında hafif su/rüzgâr izi parçacıkları, paket alma/bırakmada kısa büyüme (pop) animasyonu ve merkez rıhtımda 2 saniyelik dairesel dolum ilerleme göstergesi olsun. Geçersiz eylemlerde (yakıt < 50 ile teslimat denemesi, yanlış renkte `E`, menzil dışında basma, elde paket varken `Space`) kısa Türkçe uyarı yazısı ve hafif uyarı sesi verilsin. Gerçekçi PBR doku, yoğun sis/duman, açık dünya, dış 3D model paketi ve otomatik alma/bırakma kesinlikle olmasın.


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
