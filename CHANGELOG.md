# Sürüm Notları

## 2.0.0

- ProjeMAC artık Intel işlemcili Mac'lerde de çalışıyor. Aynı indirme hem Apple Silicon hem Intel içindir; en düşük sürüm macOS 14 olarak kaldı.
- Kullananlar uygulama içinden güncelleyebilir; proje dosyalarının biçimi değişmedi.

## 1.3.2

- Büyük XML ve CSV dosyaları arka planda okunuyor; okuma sırasında pencere donmuyor.
- Ukrayna için tatil listesinin neden boş olduğu doğru yazılıyor: sıkıyönetim süresince resmi tatiller iş günü sayılıyor.
- Ülke, tatil, yedek ve kaynak listeleri, macOS 27'nin ileride çökmeye dönüşeceğini bildirdiği bir uyarıya artık yol açmıyor.

## 1.3.1

- "Tam Yedek Al" düzeltildi: 1.3.0'da her seferinde "Yedek dosyası eksik ya da bozuk" diyor ve dosya oluşturmuyordu.
- Binlerce görevli projelerde düzenleme, silme, geri alma ve kaydırma çok daha hızlı; ekran artık saniyelerce donmuyor.
- Kaynak Sayfası dar pencerede kesilmiyor, yana kaydırılıyor.
- Açılamayan proje dosyasında neden gösteriliyor. İçi boş dosya artık boş proje olarak açılmıyor, uyarı çıkıyor.
- Yakınlaştırma kısayolu Türkçe Q klavyede çalışıyor: `⌘=`.
- Dil değişince menü çubuğundaki Ayarlar, Çoğalt ve diğer standart dosya komutları da hemen çevriliyor.
- İlk açılıştaki dil sorusu, bilgisayarı kapatmayı ya da oturumdan çıkmayı engellemiyor.
- Tatil verisi olmayan ülkeler de seçilebiliyor ve durum açıkça yazılıyor.
- PDF ve PNG çıktılarında son gündeki kilometre taşı sayfanın dışına taşmıyor.

## 1.3.0

- Lisans değişti: bu sürümden itibaren PolyForm Noncommercial 1.0.0. Kaynak kod erişilebilir kalıyor, ticari kullanım yazılı izin gerektiriyor (hrn@trnl.net). 1.2.2 ve önceki sürümler MIT lisansıyla kalıyor.
- ProjeMAC artık Türkçenin yanında İngilizce, Almanca ve Fransızca. Dil, üst şeritte görünüm modunun yanındaki küre düğmesinden seçiliyor ve açık bütün pencerelerde hemen değişiyor. macOS'in kendi eklediği bazı menü satırları uygulama yeniden açılınca değişiyor.
- Ekranlar, mesajlar, Dashboard, PDF, PNG, CSV, müşteri çıktıları, tatil adları ve örnek proje seçilen dilde. Tarih, sayı, para ve süre birimleri de dile uyuyor (`5g`, `5d`, `5T`, `5j`). Projenize yazdığınız adlar ve notlar çevrilmiyor.
- Süre birimleri ve CSV başlıkları hangi dilde yazılmış olursa olsun tanınıyor. İngilizce CSV'de sütunlar virgülle ayrılıyor.
- İlk açılışta uygulama dilini soruyor; Türkçe seçili geliyor. Güncelleyenlerde dil ve ayarlar korunuyor.
- Yeni kurulum paketi: karşılama, lisans, kurulum ve tamamlanma adımları dört dilde.
- Düğmelerin üzerine gelince adını, kısayolunu ve ne yaptığını anlatan küçük bir etiket açılıyor; seçilen dilde ve etkin olmayan düğmelerde de.
- Son pencere kapatılınca ProjeMAC menü çubuğunda çalışmaya devam ediyor. Dock, Finder ya da menü çubuğundan açınca proje, seçim ve geri alma adımlarıyla kaldığı yerden dönüyor. Uygulama Çık ya da `⌘Q` ile kapanıyor.
- ProjeMAC'in ikinci bir kopyası açılmıyor; açılmak istenen dosya çalışan kopyaya gidiyor.
- Menü çubuğu yeniden düzenlendi: Dosya, Düzen, Görünüm, Proje, Araçlar, Pencere ve Yardım. Yapılamayacak komutlar soluk görünüyor. Dil, görünüm ve güncelleme seçenekleri yeni Ayarlar penceresinde (`⌘,`).
- Hata iletileri artık seçilen dilde ve anlaşılır cümlelerle gösteriliyor; veritabanı ve sistem ayrıntıları yalnızca macOS günlüğüne yazılıyor.
- Yeni Hakkında penceresi: sürüm ve derleme numarası, geliştirici ve iletişim bilgileri, lisans metinleri, geri bildirim ve diğer projeler.
- Her projede firma ve müşteri logosu: ikisi de proje dosyasının içinde saklanıyor, PDF, PNG, Excel, Durum Özeti ve baskıların üstünde görünüyor. Eski projeler bu Mac'teki firma logosunu devralıyor.
- Excel (XLSX) çıktısı ve yazdırma (`⌘P`) eklendi.
- Dosya menüsüne "Tam Yedek Al" ve "Yedekten Geri Yükle" eklendi: bütün projeler, logolar ve ayarlar tek dosyada yeni Mac'e taşınıyor. Yedek isteğe bağlı olarak parola ile şifreleniyor; geri yükleme öncesinde güvenlik yedeği alınıyor ve var olan projeler değiştirilmiyor.
- Resmi ve dini tatiller artık 246 ülke için eklenebiliyor: ülke aranıyor, yıllar seçiliyor, liste önizlenip istenen günler ekleniyor. Takvimdeki kayıtlar korunuyor. Tarihi kesinleşmemiş dini bayramlar artık eklenmiyor; Türkiye için bu, 2032 Ramazan Bayramı ile 2033 ve sonrası. Daha önce eklenmiş olanlar takvimde kalıyor.
- Proje Ayarları'nda bölgesel biçimler: tarih, saat, ondalık ve binlik ayracı, haftanın ilk günü ve hafta sonu, uygulama dilinden bağımsız olarak projeye göre seçiliyor. Tutarlar ve para birimi kendiliğinden çevrilmiyor.
- Güncelleme denetimi artık her açılışta arka planda yapılıyor ve çalışmanızı bölmüyor; internet yoksa sessizce geçiliyor. Yeni sürüm ayrı bir pencerede yenilikleriyle gösteriliyor; indirme ve kurulum için ayrı ayrı onay isteniyor. Taslak ve ön sürümler önerilmiyor. "Güncellemeleri Kontrol Et…" Yardım menüsünde de var.
- Yardım menüsüne "Hata Bildir" ve "Öneride Bulun" eklendi; e-posta uygulamanızda hazır bir taslak açılıyor.
- Dar pencerede üst şeritteki düğmeler sekmelerin üstüne binmiyor.
- Güvenlik: bozuk ya da kötü niyetle hazırlanmış XML, CSV, proje ve tatil dosyaları uygulamayı artık kapatamıyor; geçersiz değer ya da yabancı SQL içeren proje dosyaları açılmıyor.
- Açık projelerin geçici kopyalarını yalnızca kullanıcı okuyabiliyor; kopyalar proje kapanınca ve uygulamadan çıkınca siliniyor.
- CSV'de formül gibi başlayan görev adları Excel'de metin olarak kalıyor.
- Tam yedekte şifreleme seçili geliyor; şifreli bir yedek geri yüklenirken alınan güvenlik yedeği de şifreleniyor.
- Güncelleyici, yayıncının imzasını denetleyebiliyor.
- Şerit ve komut paleti yenilendi: simgeler işlevine göre renkli, seçili sekme ve görünüm belirgin, açık ekranın sekmesi her zaman işaretli. Seçim macOS'in vurgu rengine uyuyor. Her proje son bakılan sekme ve görünümle açılıyor.

## 1.2.2

- "Örnek Projeyi Yükle" artık 46 satırlık "ERP Geçişi ve Ofis Taşınması" projesini getiriyor: dört bağ türü, tüm kısıtlar, manuel görev, iş, malzeme ve maliyet kaynakları, ilerleme ve Türkiye tatilleri örnekleriyle. Tarihler projenizin başlangıcına göre hesaplanıyor.

## 1.2.1

- Birbirine bağlı yüzlerce görevden oluşan zincirler ve aşırı büyük sayılar uygulamayı artık kapatmıyor.
- Yazarken `⌘S`, pencereyi kapatma ve çıkış, hücrede ya da ayrıntı panelinde yazılmakta olan metni de kaydediyor. Ayrıntı panelinde başka göreve geçmek de yazılanı kaydediyor.
- Yazarken `⌘Z` önce yazılan metni geri alıyor. Not yazmak tek geri alma adımı; bir şey değiştirmeyen düzenlemeler adım oluşturmuyor.
- Kilometre taşları öncüllerinin bittiği günde kalıyor, sonraki iş gününe kaymıyor. Bir kilometre taşıyla biten projelerin bitişi bu yüzden öne gelebilir.
- Özet görevlerin yüzdesi alt görevlerin sürelerine göre hesaplanıyor ve Dashboard ile aynı.
- Alt görevleri silinen ya da dışarı alınan özet, kendi süresi ve ilerlemesiyle yeniden normal görev oluyor.
- Elle planlanan bir görev öncülünden önce başlıyorsa uyarı ve tek tıkla düzeltme gösteriliyor.
- Baseline kaydetme ve temizleme geri alınabiliyor. Başka bir proje içe aktarılınca eski baseline kaldırılıyor.
- Anlaşılmayan süre, yüzde ve tutarlar ile boş görev adı mesajla reddediliyor. Süreler yazıyla da girilebiliyor (`2 hafta`, `5 saat`), yüzde küsuratlı olabiliyor, sabit maliyetin kuruşları korunuyor.
- CSV: kullanılamayan hücreler bildiriliyor, Windows-1254 kodlu dosyalar açılıyor, kısıtlar ve manuel planlama da aktarılıyor.
- Görev içermeyen ya da MS Project'e ait olmayan XML dosyaları projeyi artık boşaltmıyor.
- Gantt: kilometre taşları sürüklenebiliyor, üç yıldan uzun projeler sonuna kadar çiziliyor, Yıl ölçeğinin başlığı okunuyor, "Bugün" çizgisi yerel saate uyuyor. Sürükleme bir kısıtı kaldırırsa ya da mümkün değilse söyleniyor.
- Kısıtlar Türkçe adlarıyla gösteriliyor. Kaynaklar dosyada eklendikleri sırada kalıyor; aynı adla eklenen kaynakta uyarı çıkıyor. Süzgece uymayan yeni görev, süzgeci kapatıp görünüyor.

## 1.2.0

- Dashboard sekmesi eklendi: tamamlanma ve beklenen ilerleme, bitiş, kalan süre, maliyet, geciken ve kritik işler, ilerleme eğrisi, görev durumu, kilometre taşları, aşamalar, maliyet dağılımı, kaynak iş yükü ve dikkat gerektirenler tek sayfada. Kaydedilmiş bir baseline varsa karşılaştırma ona göre yapılır. Görevlere tıklayınca Gantt'ta açılır.
- Müşteri çıktılarına "Durum Özeti" eklendi: Dashboard'un logolu, firma ve müşteri adlı, tek sayfalık PDF veya PNG'si. İlerleme, tarihler, kilometre taşları ve aşamalar yer alır; maliyet, kaynak ve kritik yol yer almaz.

## 1.1.0

- Özet görevler ▾ işaretine tıklayarak veya sol/sağ ok tuşuyla daraltılıp genişletilebiliyor. Durum projeyle saklanır; PDF, PNG ve CSV çıktıları tüm görevleri içermeye devam eder.
- Görevler sürükleyerek veya `⌃⌘↑` / `⌃⌘↓` ile taşınabiliyor; alt görevler birlikte gider.
- `⌘D` seçili görevi alt görevleri, iç bağları ve kaynaklarıyla çoğaltır. İlerleme sıfırdan başlar.
- Birden çok görev `⇧` veya `⌘` ile seçilebiliyor; silme, taşıma, çoğaltma, girintileme, bağlama ve ilerleme seçimin tamamına uygulanır.
- Görevler `⌘X`, `⌘C`, `⌘V` ile kesilip kopyalanıyor ve açık projeler arasında yapıştırılabiliyor. Kesilen görev ilerlemesini ve bağlarını korur, kopya sıfırdan başlar. Kopyalananlar Excel'e tablo olarak yapışır.
- Görev tablosuna sağ tık menüsü, menü çubuğuna "Görev" menüsü eklendi.
- Başlangıç ve Bitiş tabloda yazılarak değiştirilebiliyor (`15.01.2027`, `15.1`). Bitişi değiştirmek süreyi değiştirir.
- Proje sekmesine "Çalışma Takvimi" ekranı eklendi: çalışma günleri, başlangıç, bitiş ve mola saatleri gün gün ayarlanıyor; tatil, yarım gün ve ek çalışma günü eklenip düzenlenebiliyor. Günlük süre 7,5 saat gibi küsuratlı olabilir.
- Türkiye tatillerine arifeler ve 28 Ekim yarım gün olarak eklendi. Tatilleri daha önce yüklenmiş projelerde komutu yeniden çalıştırmak yalnızca eksikleri ekler.
- Takvim ve tatil değişiklikleri geri alınabiliyor. Gantt, hafta sonu yerine takvimdeki çalışılmayan günleri gölgelendiriyor.
- MS Project XML aktarımı çalışma saatlerini, tatilleri ve özel günleri de yazıp okuyor. Her yıl aynı tarihte yinelenen tatiller yıllara açılır; diğer yinelenen kayıtlar alınmaz ve sayısı bildirilir.
- Kaynak Sayfası düzenlenebilir: ad, tür, kapasite ve ücretler satırın üzerinde değiştirilir; her kaynağın toplam çalışması ve maliyeti görünür.
- Atamaya yüzde (malzeme ve maliyet kaynaklarında miktar) girilebiliyor.
- Kapasitesinden fazla çalışan kaynaklar Kaynak Sayfası'nda, görev tablosunda ve ayrıntı panelinde tarihleriyle uyarılıyor.
- Ücret, sabit maliyet ve CSV maliyetleri Türkçe yazımla doğru okunuyor: `1.500` artık 1,5 değil bin beş yüz, `1.500,50` da geçerli.
- "Kaynakları Dengele" komutu aşırı yüklü görevleri kaynakları boşalana kadar erteler. Başlamış, elle planlanmış ve sabit tarihli görevler yerinde kalır; sonuç tek adımda geri alınır.
- Kaynaklara tam veya yarım gün izin eklenebiliyor. İzne denk gelen görevler uyarılır, "Kaynakları Dengele" onları izin sonrasına erteler.
- MS Project XML aktarımı kişisel izinleri de yazıp okuyor. Kaynağa özel çalışma saatleri alınmaz ve sayısı bildirilir.
- "Müşteri Çıktısı" menüsü müşteriye verilebilecek PDF, PNG, Excel (CSV) ve MS Project XML dosyaları hazırlar: tüm görevler yer alır; maliyet, ücret, kaynak, izin, not ve kritik yol yer almaz.
- Şerit düğmeleri artık simge ile yazı arasındaki boşluğa tıklanınca da çalışıyor.
- Müşteri PDF ve PNG çıktılarının üstünde firma adı, logo ve müşteri adı gösterilebiliyor. Firma bilgileri bir kez girilir, müşteri adı projeyle saklanır.

## 1.0.5

- Yeni projeler artık örnek görev ve kaynak olmadan, boş açılıyor. Boş tabloda ilk görevi eklemek veya isteğe bağlı örnek projeyi yüklemek için düğmeler var.

## 1.0.4

- ProjeMAC menüsüne "Güncellemeleri Denetle…" eklendi. Yeni sürüm varsa yenilikleri gösterir; onaylarsanız indirir, doğrular, kurar ve uygulamayı yeniden açar.
- Uygulama açılışta günde en fazla bir kez kendiliğinden denetler. Aynı menüden kapatılabilir.

## 1.0.3

- Komut Paleti'nin yanındaki düğmeyle görünüm seçilebiliyor: Sistem, Açık veya Karanlık. Seçim uygulama kapanınca da korunur.
- Yenilenen tasarım: ortalı sekmeler, simge grupları, kartlı görev paneli, tamamlanan kısmı içinde gösteren Gantt çubukları ve "Bugün" etiketi.
- Kritik görevler kırmızı yazı yerine kırmızı satır zeminiyle gösteriliyor; tutarlar `₺35.000` biçiminde yazılıyor.
- Tablo ve Gantt satırları tam hizalı.

## 1.0.2

### Yeni: Proje Ayarları
- Proje adı, başlangıç tarihi ve para birimi artık değiştirilebiliyor. Ekran **Proje** sekmesinden, sol üstteki proje adına tıklayarak veya `⌘K` ile açılır.
- Başlangıç tarihi değişince otomatik planlanan görevler yeniden hesaplanır. Seçilen gün tatilse ilk iş günü pencerede gösterilir.
- Değişikliklerin tamamı tek `⌘Z` ile geri alınır.

### Bilmeniz gerekenler
- Para birimi değişince girilmiş tutarlar kurla çevrilmez.
- Manuel planlanan görevler ve tarih kısıtları yeni başlangıç tarihiyle kaymaz.

## 1.0.1

Hata düzeltme sürümü. 1.0.0'da veri kaybına yol açabilen hatalar giderildiği için tüm kullanıcıların güncellemesi önerilir.

### Veri güvenliği
- Silme, geri alma ve içe aktarma işlemleri artık dosyaya eksiksiz ve tek işlemde yazılıyor.
- Kaydedilmemiş değişiklikler macOS'a bildiriliyor; belge kapatılırken otomatik kaydediliyor veya uyarı çıkıyor.
- Hesaplama sürerken yapılan değişiklikler kaybolmuyor.

### Çizelgeleme ve maliyet
- Özet görevlere verilen bağımlılıklar uygulanıyor; uygulanamayan bağ türlerinde uyarı çıkıyor.
- `ALAP` görevlerin bitişi ertesi sabaha kaymıyor ve ardılıyla çakışmıyor.
- Öncülü olmayan görevlerde de aşılan son tarihler (`SNLT`, `FNLT`) bildiriliyor.
- Malzeme ve maliyet kaynakları çalışma saatiyle çarpılmıyor.
- Türkiye tatilleri ikinci kez yüklendiğinde çoğalmıyor.

### İçe ve dışa aktarma
- PDF ve PNG çıktısında görev adları, tarihler ve zaman ekseni görünüyor; PNG tüm görevleri içeriyor.
- MS Project XML: kısıt tarihi ve manuel planlama modu korunuyor; baseline içeren dosyalarda süre ve bağımlılıklar bozulmuyor.
- CSV: sütunlar başlıklarından tanınıyor, uygulamanın kendi CSV dosyası doğru içe aktarılıyor. Dışa aktarmaya "Sabit Maliyet" sütunu eklendi.

### Arayüz
- Tablo ve Gantt satırları hizalı, içerik pencereden taşmıyor; Gantt üzerinde dikey kaydırma çalışıyor.
- Hücreye yazarken ekran yenilenince metin silinmiyor.
- Geçersiz öncül girildiğinde mevcut bağlar korunuyor ve uyarı çıkıyor.
- Girintileme ve çıkıntılama alt görevleri de taşıyor.
- Komut paletinde `ESC` ve Türkçe karakterli arama çalışıyor; seçilen görev tabloda görünür hale geliyor.
- Geri Al / Yinele Düzen menüsünde; kayıt penceresinde "Vazgeç" dendikten sonra da çalışıyor.

### Güncellemeden önce bilmeniz gerekenler
- Malzeme veya maliyet kaynağı kullanan projelerde **toplam maliyet değişebilir**.
- Özet göreve bağlı görevlerin **tarihleri kayabilir**; bu bağlar önceden yok sayılıyordu.
- Çıkıntılanan görevin altındaki kardeş görevler artık onun alt görevi olur.
- 1.0.0'da iki kez yüklenmiş tatil kayıtları otomatik silinmez.

### Bilinen sınırlar
- `.mpp` dosyaları için gereken dönüştürücü uygulamayla birlikte gelmez. Dosyayı MS Project'te `.xml` olarak kaydedip içe aktarabilirsiniz.
- XML aktarımında takvim ve baseline bilgisi taşınmaz.

## 1.0.0

İlk sürüm.
