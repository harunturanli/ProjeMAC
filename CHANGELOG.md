# Sürüm Notları

## Yayınlanmadı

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
