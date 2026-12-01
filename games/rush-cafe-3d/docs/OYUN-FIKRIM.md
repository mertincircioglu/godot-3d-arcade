Oyun Fikrim

GAMEUP  |  HIZLI KAFE 3D (RUSH CAFE 3D) HYPERCASUAL

Oyun fikri bölümünü doldurup belgenin tamamını Claude Code’da Opus 5.5 High’a ver. Ek başlangıç mesajı gerekmez. Claude net olmayan noktaları önce sorsun; yanıtlar netleşince ChatGPT Görsel Oluştur promptlarını versin. Ürettiğin görselleri aynı oturuma geri yükle. Asıl uygulaman eğitimlerin ardından yapılır.

## 1  Oyunun adı

Rush Cafe 3D (Hızlı Kafe 3D)

## 2  Oyuncu kim ve amacı ne

Godot 4’te geliştirilen tek oyunculu, kısa süreli bir 3D arcade barista oyunu. Oyuncu, sıcak ve derli toplu bir kafe tezgâhı ile salonu içinde sevimli bir mini barista bot/şefi yöneterek malzeme kutularından doğru malzemeleri toplar, demleme istasyonunda içecekleri hazırlar ve 90 saniye dolmadan 5 müşteri siparişini servis etmeyi amaçlar. Kısa, hemen anlaşılan ve her başarılı serviste tatmin veren bir 3D hypercasual deneyimi istiyorum.

## 3  Oyuncu neler yapabilsin

WASD veya ok tuşlarıyla kafe zemini üzerinde sabit yükseklikte serbest hareket edilsin; barista bot duvarların, tezgâhların ve istasyonların dışına çıkamasın.

Space tuşuna bir kez basıldığında (yalnızca manuel basış, otomatik alma/servis yok):
- Malzeme kutularının (`Kahve Çekirdeği`, `Süt`, `Kurabiye`) yanındayken el boşsa ilgili malzemeden 1 adet alınsın. Oyuncu aynı anda en fazla 1 ürün tutabilsin. Elde malzeme varken kendi kutusunun yanında Space’e basılarak malzeme geri bırakılabilsin.
- Espresso/Blender istasyonunun (`Demleme İstasyonu`) yanındayken eldeki malzeme (`Kahve Çekirdeği` veya `Süt`) istasyona bırakılsın; istasyonda demleme tamamlanmış ve el boşsa hazır içecek (`Espresso` veya `Latte`) alınsın.
- Servis tezgâhının yanındayken elde hazır bir sipariş ürünü (`Espresso`, `Latte` veya `Kurabiye`) varsa ürün müşteriye servis edilsin.

E tuşuna bir kez basıldığında (yalnızca manuel basış):
- Espresso/Blender istasyonunun yanındayken ve istasyonda geçerli bir tarifin malzemeleri bulunuyorsa demleme başlasın.
  - `Espresso` için: 1 adet `Kahve Çekirdeği`.
  - `Latte` için: 1 adet `Kahve Çekirdeği` + 1 adet `Süt` (sıra fark etmez).
  - `Kurabiye` pişirme veya demleme gerektirmez; `Kurabiye` kutusundan Space ile alınıp doğrudan servis edilir.
- Demleme başladıktan sonra 2 saniye boyunca otomatik olarak ilerlesin ve istasyon üzerinde ilerleme halkası dolsun. Tuşları basılı tutmak veya demleme sürerken tekrar basmak ekstra hız ya da ek bir etki vermesin.

## 4  Hedef ve oyun sonucu

İlerleme ve 3 Günlük Yapı:
- **Gün 1 (Sakin Sabah):** 90 saniye, 5 sipariş (`Espresso`, `Latte`, `Kurabiye`), aynı anda 2 aktif kart, kısa Türkçe öğretici ipucu. Yıldız eşikleri: Kazanma `1★`, `>= 550` puan `2★`, `>= 680` puan `3★`.
- **Gün 2 (Tatlı Öğlen):** 95 saniye, 7 sipariş, yeni tarifler (`Kapuçino`: `1 Kahve Çekirdeği + 2 Süt`, `Pasta`: pasta vitrininden doğrudan servis). Yıldız eşikleri: `1★`, `>= 850` `2★`, `>= 1050` `3★`.
- **Gün 3 (Yoğun Saat):** 100 saniye, 9 sipariş, aynı anda 3 aktif sipariş kartı ve 3 müşteri; kalan süre 45 sn altına indiğinde veya 4. servisten sonra **Yoğun Saat** başlar (sabır %25 hızlı azalır, tüm servislere `+25` yoğun saat bonusu eklenir). Yıldız eşikleri: `1★`, `>= 1250` `2★`, `>= 1550` `3★`.
- Kilit açma ve kayıt: Gün 1 her zaman açıktır; sıradaki gün önceki günden en az `1★` kazanılınca açılır. En yüksek skorlar, yıldızlar ve seçili yükseltme `user://save.cfg` dosyasında kalıcı olarak saklanır.
- Günler arası yükseltme seçimi: Gün 1 ve Gün 2 kazanıldığında sonuç ekranında `Hızlı Demleme (-0.5 sn)`, `Hızlı Hareket (+%20)` veya `+Sabır (+%25)` seçilebilir.

Puanlama, sabır, bahşiş, kombo ve güçlendirme:
- Doğru servis edilen her sipariş 100 temel puan kazandırır.
- Bir önceki doğru servisten sonraki 18 saniye içinde hatasız ardışık servislerde kombo çarpanı artar (`KOMBO x2` +25, `x3` +50, `x4` +75).
- Her aktif sipariş kartında müşteri sabır çubuğu yer alır. Sabır `%60` üzerindeyken yapılan hızlı serviste `+30` bahşiş eklenir; sabır `0` olursa müşteri sabırsızlanır ve kombo sıfırlanır.
- Zemin üzerinde dönen **Altın Çekirdek (Turbo)** güçlendirmesi toplandığında 8 saniye boyunca `+%35` hareket hızı ve `2×` hızlı demleme sağlar.
- `Esc` veya `P` ile duraklatma menüsü (`Devam Et`, `Tekrar`, `Ana Menü`) açılır; duraklatmada süre, sabır ve tüm eylemler donar.

Tekrar ve istismar engelleri:
- Boş elle servis tezgâhında Space’e basmak, ham malzeme (`Kahve Çekirdeği`, `Süt`) ya da aktif sipariş kartlarında bulunmayan bir ürünle servis denemek puan vermez, siparişi ilerletmez, komboyu sıfırlar ve kısa uyarı verir.
- Aynı siparişte veya tamamlanmış hedeflerde tuşu basılı tutmak ya da Space/E’ye art arda basmak fazladan puan, ürün veya demleme hızı vermez.
- Gerekli malzeme yokken istasyonda E’ye basmak demlemeyi başlatmaz; demleme tamamlanmadan ürün alınamaz.

Kazanma, kaybetme ve eşitlik kuralı:
- Süre bitmeden günün tüm siparişleri servis edilirse oyuncu kazanır.
- Süre 0 saniyeye indiğinde tüm siparişler tamamlanmamışsa veya süre 0’a düştüğü an ile son servis aynı anda gerçekleşirse oyuncu kaybeder.
- Oyun bittiği anda tüm oyuncu hareketleri, tuş eylemleri, demleme ilerlemesi ve sayaç durur; yıldızlı sonuç ekranı (`Sonraki Bölüm`, `Tekrar`, `Menü`) açılır.

Yeniden başlatma durumu:
- `Yeniden Başlat` veya `Tekrar` düğmesine basıldığında aktif günün tüm durumu sıfırlanır: puan 0, süre günün başlangıç süresi, siparişler 0/N, elde tutulan ürün `Boş`, demleme istasyonu boş, Turbo sıfırlanmış ve barista başlangıç noktasına dönmüş olur.

## 5  Dünya ve görsel tarz

Sıcak, samimi, renkli 3D hypercasual kafe estetiği. Pastel meşe ve krem ahşap tezgâhlar (`#F6EDE2` krem, `#D9B68C` pastel meşe), zengin espresso kahverengisi kahve ekipmanları ve çekirdek vurguları (`#4B2E22`), nane yeşili mini barista bot/önlük (`#6FD6B3` nane yeşili, beyaz-krem şef detaylarıyla) ve mercan pembesi pastane/kurabiye ile menü vurguları (`#FF7E6B`). Yuvarlatılmış basit low-poly 3D geometriler, düz renkli hafif mat yüzeyler, stilize buhar püskürmeleri, tek sıcak yumuşak yönlü ışık ve zeminde tek sade gölge. Tezgâh üstü fincanlar, kahve değirmeni, süt sürahisi, kurabiye tepsisi ve servis alanındaki stilize müşteri figürleri sade ve okunaklı oranlarla kalitenin renk uyumu ve temiz kompozisyondan gelmesini sağlasın.

## 6  Görünüm ve oynanacak cihaz

Godot 4’te gerçek 3D geometri ve kafe zemin düzleminde sabit yükseklikte hareket. Yaklaşık 18 × 18 birimlik kafe zeminini ve tüm tezgâh/istasyon yerleşimini tek kadrajda gösteren sabit, yukarıdan eğimli ortografik kamera. Nesnelerin hem üstü hem yan/ön yüzü net görünsün; kamera oyuncuyu takip etmesin veya dönmesin. Masaüstü bilgisayarda klavyeyle, yatay 16:9 pencerede oynansın. Mobil arcade estetiğinde temiz ve iri okunabilir arayüz istiyorum; ilk sürümde (v1) mobil derleme gerekmiyor.

## 7  Mutlaka olsun veya olmasın

Türkçe arayüz: üst bölümde `Süre: 90 sn`, `Puan: 0`, `Sipariş: 0/5` sayaçları, aktif sipariş kartları (en fazla 2 kart) ve `Elde: Boş` ürün göstergesi; alt bölümde `WASD / Ok`, `Space` ve `E` tuş ipuçları. `Başla`, `Sonuç` (Kazandın / Süre Doldu), `Yeniden Başlat`, `Ses Aç/Kapat` düğmesi ve `Ses Düzeyi` kontrolü olsun.

Sesler kodla sentezlenip oyuna bağlansın:
- Barista bot hareket ederken hafif ayak sesi / tekerlek vızıltısı döngüsü
- Malzeme veya hazır ürün alırken kısa pıt/pop sesi
- 2 saniyelik espresso demleme tıslaması ve bitişte hazır zili (`ding`)
- Doğru siparişi servis ederken kasa/zil çanı (kombo durumunda belirgin yüksek ton)
- Arayüz düğme tıklama sesi
- Yanlış ürün, dolu el veya geçersiz eylemde hafif uyarı vızıltısı
- Kazanma ve kaybetme jingle’ları

Görsel geri bildirimler: istasyon üzerinde 2 saniyelik demleme ilerleme halkası ve yükselen buhar parçacıkları; doğru serviste mutlu müşteri zıplama (pop) animasyonu; geçersiz eylemde kısa Türkçe uyarı metni (`Elin dolu!`, `Malzeme eksik!`, `Yanlış ürün!`) ve hafif uyarı sesi. Gerçekçi dokular, dış model/ses paketleri, açık dünya veya kamera takibi olmasın; tek yumuşak ışık ve sade 3D nesnelerle kalınsın.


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
