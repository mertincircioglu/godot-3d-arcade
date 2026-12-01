Oyun Fikrim

GAMEUP  |  YÖRÜNGE TAMİR BOTU (ORBIT FIX BOT) 3D HYPERCASUAL

Oyun fikri bölümünü doldurup belgenin tamamını Claude Code’da Opus 5.5 High’a ver. Ek başlangıç mesajı gerekmez. Claude net olmayan noktaları önce sorsun; yanıtlar netleşince ChatGPT Görsel Oluştur promptlarını versin. Ürettiğin görselleri aynı oturuma geri yükle. Asıl uygulaman eğitimlerin ardından yapılır.

## 1  Oyunun adı

Orbit Fix Bot (Yörünge Tamir Botu)

## 2  Oyuncu kim ve amacı ne

Küçük bir yörünge istasyonu güvertesinde süzülen kompakt bir manyetik tamir botunu kontrol ederek istasyonun oksijen süresi dolmadan 3 elektrik yangınını söndürüp hasarlı 3 güneş/gövde panelini kaynakla onarıyorum. Kısa, ilk bakışta anlaşılan, hızlı tempolu ve her başarılı müdahalede tatmin veren bir 3D hypercasual oyun istiyorum.

## 3  Oyuncu neler yapabilsin

WASD veya ok tuşlarıyla güverte üzerinde sabit süzülme yüksekliğinde hareket edilsin. `Space` tuşuna bir kez basınca yakındaki yanan paneldeki elektrik yangını söndürülsün; bunun için en az `50` soğutucu şarjı gereksin. `E` tuşuna bir kez basınca yakındaki yangını sönmüş hasarlı panel kaynaklanarak onarılsın; başka bir yere veya hâlâ yanmakta olan panele kaynak yapılamasın. Bu iki eylem (`Space` ve `E`) yalnızca tekil manuel tuş basımıyla çalışsın, kesinlikle otomatik olmasın. Yalnızca soğutucu dolumu, istasyon ortasındaki merkezi kriyo-ped (soğutma şarj pedi) üzerinde tamamen hareketsiz `2` saniye bekleyince otomatik olarak `100`’e dolsun; bot hareket ederse veya pedden çıkarsa 2 saniyelik sayaç sıfırlansın; soğutucu zaten `100` iken dolum başlamasın. Bot ~20 × 20 birimlik güverte sınırlarının dışına çıkamasın, güverte üzerindeki alçak kablo ve boruların üzerinden takılmadan akıcı biçimde süzülsün.

## 4  Hedef ve oyun sonucu

Oyun artan zorlukta **3 dalgadan** oluşur (ana menüden bölüm seçimi, önceki dalgadan en az `1★` kazanarak kilit açma, `user://save.cfg` ile kalıcı en yüksek skor ve yıldız kaydı):
- **Dalga 1 (İlk Müdahale):** `3` panel, `1` merkezi kriyo-ped, `100` sn oksijen süresi, bağlamsal Türkçe öğretici ipuçları ve **Ateş Sıçraması** (`8 sn` söndürülmeyen yangın komşu panele sıçrar).
- **Dalga 2 (Meteor Yağmuru):** `4` panel, `1` merkezi kriyo-ped, `95` sn oksijen süresi, `8 sn` ateş sıçraması ve **Meteor Uyarısı** (`14 sn` aralıkla hedef panelde `2.4 sn` gölge uyarısı sonrası düşen meteor paneli yeniden tutuşturur).
- **Dalga 3 (Çift Kriyo):** `5` panel, **`2` kriyo-ped**, `90` sn oksijen süresi, hızlı ateş sıçraması (`7 sn`) ve hızlı meteor temposu (`11 sn`).

Başlangıç durumu: soğutucu `0` (en fazla `100`), puan `0`, tüm dalga panelleri yanan/hasarlı, `0` onarılmış panel. Soğutucu `100`’den azsa kriyo-ped üzerinde `2` saniye (Turbo aktifken `1` sn) hareketsiz durulduğunda `100`’e dolar. Yangın söndürme (`Space`) `50` soğutucu (Çift Soğutucu güçlendirmesiyle `25`) harcar ve `100 × Kombo` puan verir; sönmüş paneli kaynakla onarma (`E`) `50 × Kombo` puan verir. Ardışık eylemler `6.5 sn` içinde **`KOMBO x2–x4`** çarpanı kazandırır. Güvertede beliren **Turbo İtici** (`+45%` hız, `1 sn` şarj) ve **Çift Soğutucu** (`100` dolum, yarı tüketim) güçlendirmeleri toplanabilir. Tuşu basılı tutmak veya aynı panelde tekrarlamak ek ödül vermez. Süre bitmeden tüm paneller onarılırsa kazanılır ve kalan süre/puana göre **1–3 yıldız** verilir. Oksijen süresi `0`’a son onarımdan önce veya son onarımla tam aynı anda ulaşırsa oyun kaybedilir ve tüm eylemler donar. `Esc`/`P` ile duraklatma menüsü (`Devam Et`, `Tekrar`, `Ana Menü`) açılır. Sonuç ekranında yıldızlar, rekor bilgisi ve `Sonraki Bölüm / Tekrar / Menü` düğmeleri yer alır.

## 5  Dünya ve görsel tarz

Temiz, renkli 3D low-poly hypercasual bilim-kurgu yörünge güvertesi estetiği. Ana renk paleti: lacivert-arduvaz istasyon güvertesi (`#1E293B` / `#283548` zemin, `#334155` panel çizgileri ve kenar çerçeveleri), parlayan camgöbeği-beyaz manyetik tamir botu (`#E2F8FF` yuvarlatılmış beyaz-gümüş gövde ve `#22D3EE` parlayan manyetik halka, vizör ve kaynak ucu), canlı turuncu elektrik yangını ve kıvılcımlar (`#FF6B1A` / `#FFB020`), sönmüş hasarlı panelde koyu isli gri-kırmızı uyarı tonu (`#475569` / `#EF4444`), onarılmış panelde net limon/fıstık yeşili (`#4ADE80` / `#22C55E`), merkezde parlayan buz mavisi kriyo-ped (`#38BDF8` / `#BAE6FD`). Arka planda derin uzay yıldız alanı ve kenarda ince kavisli Dünya atmosferi parıltısı (`#090D16` uzay + yumuşak mavi ufuk yayı) yer alsın. Yuvarlatılmış sade geometriler, düz renkli hafif mat yüzeyler, tek yumuşak yönlü ışık (directional light) ve tek temiz gölge kullanılsın. Kaliteyi renk uyumu, net siluetler, dengeli oranlar ve sade kompozisyon versin.

## 6  Görünüm ve oynanacak cihaz

Godot 4’te gerçek 3D geometri ve sabit yükseklikte hareket. Yaklaşık `20 × 20` birimlik yörünge güvertesinin tamamını tek kadrajda gösteren sabit, yukarıdan eğimli ortografik kamera; nesnelerin hem üstü hem yanı net görünsün, kamera takip etmesin veya dönmesin. İlk sürüm bilgisayarda klavyeyle, yatay `16:9` çözünürlükte oynanacak şekilde tasarlansın. Görsel dil ve arayüz mobil hypercasual estetiğinde sade ve okunaklı olsun; ancak v1 sürümünde mobil derleme/yayın gerekmiyor. Bot güverte sınırları içinde kalsın ve alçak zemin kabloları ile borularının üzerinden takılmadan pürüzsüzce geçsin.

## 7  Mutlaka olsun veya olmasın

Türkçe arayüz mutlaka olsun: `Soğutucu / Şarj` (`0/100` çubuk ve değer), `Oksijen Süresi` (`120 sn`), `Puan`, `Hedef` (`0/3`) sayaçları; ekranda `WASD / Oklar: Hareket`, `Space: Söndür`, `E: Kaynak / Onar` tuş ipuçları; `Başla`, `Sonuç` (kazanma/kaybetme özeti), `Yeniden Başlat`, `Ses Aç/Kapat` düğmesi ve `Ses Düzeyi` kontrolü yer alsın. Kriyo-ped üzerinde `2` saniyelik bekleme sırasında net bir dolum ilerleme göstergesi görünsün. Seslerin tamamı kodla sentezlenip oyuna bağlansın (dış ses paketi istenmesin): manyetik süzülme uğultusu döngüsü (hover hum loop), `2` saniyelik kriyo dolum uğultusu ve dolum tamamlanma çanı, soğutucu sprey püskürtme/söndürme sesi, elektrik ark kaynak cızırtısı/onarım sesi, arayüz düğme tıklama sesi, geçersiz eylem uyarı bipi ve kazanma/kaybetme melodileri. Söndürmede soğutucu sis/buhar parçacıkları, kaynakla onarımda ise parlak yeşil parıltı ve hafif büyüme-oturma (glow-pop) animasyonu olsun. Geçersiz eylemde (yetersiz soğutucu, yakında hedef olmaması veya yanmakta olan panele `E` basılması gibi) ekranda kısa Türkçe uyarı metni ve hafif uyarı sesi verilsin (asla başarı sesi çalmasın). Yeniden başlatmada döngü ve efekt sesleri üst üste binmesin. Referans görsellerin kamera açısı, oranları, renkleri ve arayüz düzeni çok yakından uygulansın. Gerçekçi PBR dokular, sahneyi kapatan yoğun duman, açık dünya veya dış hazır 3D model paketleri kesinlikle olmasın.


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
