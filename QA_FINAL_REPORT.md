# ProjeMAC 1.3.0 – Nihai QA Raporu

Tarih: 2 Ocak 2027 · Sürüm: 1.3.0 (derleme 11), commit `c9544dd` · Ortam: macOS 27.3.1, Apple M1, 16 GB

## 1. Yönetici özeti

**Karar: NO-GO.** 1.3.0'da "Tam Yedek Al" çalışmıyor. Doğru parolayla bile her seferinde hata veriyor ve dosya oluşmuyor. Sürüm GitHub'da yayında olduğu için düzeltme bir 1.3.1 gerektiriyor.

- Yedek hatası var olan veriyi bozmuyor: projeler ve eski yedekler değişmiyor. Kullanıcı yedek alamıyor ve bu yolla başka Mac'e geçemiyor.
- Hesaplama, kaydetme, projeler arası yalıtım, çıktılar, eski dosyalar ve 1.2.2'den güncelleme sağlam. Bu alanlarda veri kaybı ya da yanlış hesap bulunmadı.
- Uygulama Developer ID ile imzalı ve notarize edilmiş değil; Gatekeeper reddediyor. Bu, güvenlik denetiminden bilinen açık konu.
- 5.000 görevde her değişiklik ekranı birkaç saniye donduruyor. 2.000 göreve kadar kullanılabilir.

## 2. Test kapsamı ve başarı oranı

| Durum | Sayı |
|---|--:|
| PASS | 119 |
| FAIL | 12 |
| BLOCKED | 3 |
| NOT TESTED | 7 |
| **Toplam** | **141** |

- Çalıştırılan testlerde başarı: **%90,8** (119/131).
- Otomatik paketler çıkarılınca: %87,5 (84/96).
- Çalıştırılabilen kapsam: %92,9 (131/141).
- Otomatik testlerin satır kapsamı: toplam %65,9; çekirdek yaklaşık %94, arayüz yaklaşık %54. Arayüzün kalanı canlı testlerle denendi, ama bunlar orana dahil değil.

### Envanter

| Modül | PASS | FAIL | BLOCKED | NOT TESTED |
|---|--:|--:|--:|--:|
| Otomatik paket | 35 | 0 | 0 | 0 |
| Derleme | 1 | 0 | 0 | 1 |
| Menü | 12 | 1 | 0 | 0 |
| Kısayol | 3 | 1 | 0 | 1 |
| Form ve doğrulama | 11 | 0 | 0 | 0 |
| Proje hesapları | 5 | 0 | 0 | 0 |
| Veri | 4 | 2 | 0 | 0 |
| Yaşam döngüsü | 5 | 1 | 0 | 0 |
| Dil ve bölge | 5 | 1 | 0 | 0 |
| Görünüm | 4 | 1 | 0 | 0 |
| Çıktı ve içe aktarma | 7 | 1 | 1 | 0 |
| Yedekleme | 4 | 1 | 1 | 0 |
| Güncelleme ve ağ | 4 | 0 | 0 | 1 |
| Geri bildirim | 2 | 0 | 0 | 0 |
| Performans | 3 | 1 | 0 | 1 |
| Kurulum | 3 | 1 | 1 | 1 |
| Uyumluluk | 3 | 0 | 0 | 0 |
| Güvenlik regresyonu | 8 | 0 | 0 | 1 |
| Kararlılık | 0 | 1 | 0 | 1 |

### Yöntem ve sınırları

- **Otomatik:** projedeki 264 test, ayrı bir kopyada.
- **Ek senaryolar (X-…):** bu görev için yazılan 255 kontrol, ayrı kopyada. Bunların 2'si beklenen sonuçta fark verdi (LOC-06, CMP-02), 1'i BUG-01'i kanıtlıyor.
- **Canlı (M, K, L, F, S, U…):** 1.3.0 kaynağına test sürücüsü eklenmiş release derleme. Sürücü gerçek pencere, menü ve alanları kullanır, fare ve fiziksel klavye kullanmaz. Dosya seçme ve yazdırma pencereleri taklit edildi.
- **Yayındaki ikili:** ilk açılış, çevrimdışı açılış, bozuk dosya, boşta yük ve paket denetimleri.
- Uygulama kaynak kodu değiştirilmedi. Örnek veri kullanıldı.
- **Yalıtım hatası:** ilk açılış testinde yayındaki uygulama kısa süre gerçek kimliğiyle çalıştı ve kullanıcının tercih dosyasına yazdı. Görülen tek değişiklik, Aç penceresinin hatırladığı son klasör. Projelere dokunulmadı. Sonraki testler ayrı kimlikle yapıldı.
- Kısayol testinde sürücü iki kez takıldı, dört kez çöktü. Yalnızca sürücünün tuş taraması çalışırken de takılma oldu; tarama daraltılınca yinelenmedi. Bu yüzden uygulama hatası sayılmadı, ama kök neden kesin olarak bulunmadı.

## 3. Hata listesi

P0: yayını durdurur · P1: yayından önce çözülmeli · P2: sonraki sürümde · P3: düşük

| No | Öncelik | Hata | Etki | Neden ve öneri |
|---|---|---|---|---|
| BUG-01 | P0 | Tam Yedek Al her seferinde "eksik ya da bozuk" diyor | Yedek alınamıyor, başka Mac'e taşıma yapılamıyor | `BackupWindow.swift:242` okunan içerik listesini bellektekiyle karşılaştırıyor. Tarih dosyaya saniye duyarlığında yazıldığı için kesirli saniye kayboluyor ve eşitlik sağlanmıyor. Tarih baştan tam saniyeye yuvarlanmalı; pencerenin bu adımına test eklenmeli |
| BUG-09 | P1 | Gatekeeper uygulamayı reddediyor | İndirenler ilk açılışta engelle karşılaşır | Developer ID ve notarization gerekli (SEC-02) |
| BUG-02 | P2 | 5.000 görevde her değişiklik ekranı 1,6–4,7 sn donduruyor | Büyük projede akıcı çalışılamıyor | Ana iş parçacığında maliyetler yeniden hesaplanıyor ve proje baştan yazılıyor; süre görev sayısından hızlı artıyor |
| BUG-03 | P2 | En küçük pencerede Kaynak Sayfası iki yandan kesiliyor | Kaynak adları okunmuyor | Detay paneli açıkken içerik 1024 noktaya sığmıyor. Geçici çözüm: paneli kapatmak ya da pencereyi büyütmek |
| BUG-04 | P2 | Bozuk projede neden gösterilmiyor | Kullanıcı ne yapacağını bilemiyor | Açıklama yalnızca alttaki hatada var; macOS penceresi göstermiyor |
| BUG-05 | P3 | ⌘+ Türkçe Q klavyede kullanılamıyor | Yakınlaştırma yalnızca menüden | ⇧⌘4 ekran görüntüsüyle çakışıyor; ek kısayol verilmeli |
| BUG-06 | P3 | Dil değişince bazı menü öğeleri eski dilde | Karışık dilli menü, yeniden başlatınca düzeliyor | `MenuState.swift` bu öğeleri tanımıyor |
| BUG-07 | P3 | Dil seçme penceresi açıkken sistemden çıkış reddediliyor | Oturum kapatma bekleyebilir | Pencere çıkış isteğini engelliyor |
| BUG-08 | P3 | Sıfır baytlık dosya uyarısız boş proje oluyor | Boşalmış dosya fark edilmeyebilir | Açarken uyarı verilmeli |
| BUG-10 | P3 | NSTableView yeniden giriş uyarısı | macOS bunun ileride çökmeye dönüşeceğini yazıyor | Tablo güncellemesi temsilci çağrısının dışına alınmalı |
| BUG-11 | P3 | Ukrayna için 2027 tatili yok | Kullanıcı elle eklemeli | Kullanılan veri kaynağından geliyor |
| BUG-12 | P3 | PDF'te en sağdaki kilometre taşı kenardan taşıyor | Görsel | Sağ kenara pay eklenmeli |

Gözlem: otomatik testler tercihler klasöründe dört küçük boş dosya bırakıyor. Uygulamayı etkilemiyor.

## 4. Test sonuçları

| Test ID | Modül | Senaryo | Beklenen sonuç | Gerçekleşen sonuç | Durum | Öncelik | Kanıt veya açıklama |
|---|---|---|---|---|---|---|---|
| AUT-01 | Otomatik paket | Aşama 1 — Veritabanı Şeması ve Repository Testleri | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 264 test / 35 paket, 40 sn |
| AUT-02 | Otomatik paket | Aşama 2 — Baseline Variance Testleri | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 264 test / 35 paket, 40 sn |
| AUT-03 | Otomatik paket | Aşama 2 — CalendarCalculator Birim Testleri | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 264 test / 35 paket, 40 sn |
| AUT-04 | Otomatik paket | Aşama 2 — SchedulingEngine (CPM, Bağımlılıklar, Çakışma, Performans) | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 264 test / 35 paket, 40 sn |
| AUT-05 | Otomatik paket | Aşama 3 — Süre, Öncül Ayrıştırıcı ve Undo Testleri | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 264 test / 35 paket, 40 sn |
| AUT-06 | Otomatik paket | Aşama 4 — MSPDI XML, CSV ve MPXJ Sidecar Testleri | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 264 test / 35 paket, 40 sn |
| AUT-07 | Otomatik paket | Aşama 5 — Vektör PDF/PNG Baskı ve 2.000 Görev Performans Doğrulaması | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 264 test / 35 paket, 40 sn |
| AUT-08 | Otomatik paket | Dashboard | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 264 test / 35 paket, 40 sn |
| AUT-09 | Otomatik paket | Diller | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 264 test / 35 paket, 40 sn |
| AUT-10 | Otomatik paket | Düğme etiketleri | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 264 test / 35 paket, 40 sn |
| AUT-11 | Otomatik paket | Görünüm Modu | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 264 test / 35 paket, 40 sn |
| AUT-12 | Otomatik paket | Güncelleme | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 264 test / 35 paket, 40 sn |
| AUT-13 | Otomatik paket | Günlük Düzenleme | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 264 test / 35 paket, 40 sn |
| AUT-14 | Otomatik paket | Güvenlik | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 264 test / 35 paket, 40 sn |
| AUT-15 | Otomatik paket | Kaynak Dengeleme | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 264 test / 35 paket, 40 sn |
| AUT-16 | Otomatik paket | Kaynak Düzenleme | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 264 test / 35 paket, 40 sn |
| AUT-17 | Otomatik paket | Kişisel İzinler | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 264 test / 35 paket, 40 sn |
| AUT-18 | Otomatik paket | MS Project XML Takvimi | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 264 test / 35 paket, 40 sn |
| AUT-19 | Otomatik paket | MS Project XML İzinleri | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 264 test / 35 paket, 40 sn |
| AUT-20 | Otomatik paket | Menü ve gezinme görünümü | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 264 test / 35 paket, 40 sn |
| AUT-21 | Otomatik paket | Müşteri Anteti | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 264 test / 35 paket, 40 sn |
| AUT-22 | Otomatik paket | Müşteri Çıktısı | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 264 test / 35 paket, 40 sn |
| AUT-23 | Otomatik paket | Para Birimi Yazımı | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 264 test / 35 paket, 40 sn |
| AUT-24 | Otomatik paket | Proje Ayarları | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 264 test / 35 paket, 40 sn |
| AUT-25 | Otomatik paket | QA bulguları — Hesap ve dosya | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 264 test / 35 paket, 40 sn |
| AUT-26 | Otomatik paket | QA bulguları — Proje | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 264 test / 35 paket, 40 sn |
| AUT-27 | Otomatik paket | Regresyonlar — Ekran | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 264 test / 35 paket, 40 sn |
| AUT-28 | Otomatik paket | Regresyonlar — İçe/Dışa Aktarma, Görev İşlemleri ve Hesaplama | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 264 test / 35 paket, 40 sn |
| AUT-29 | Otomatik paket | Tam Yedek ve Geri Yükleme | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 264 test / 35 paket, 40 sn |
| AUT-30 | Otomatik paket | Uçtan Uca Tüm Fonksiyon Denetimi | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 264 test / 35 paket, 40 sn |
| AUT-31 | Otomatik paket | Veri Kaybı Regresyonları — Kaydet ve Yeniden Aç | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 264 test / 35 paket, 40 sn |
| AUT-32 | Otomatik paket | Yeni Proje | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 264 test / 35 paket, 40 sn |
| AUT-33 | Otomatik paket | Çalışma Takvimi | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 264 test / 35 paket, 40 sn |
| AUT-34 | Otomatik paket | Çoklu Seçim ve Pano | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 264 test / 35 paket, 40 sn |
| AUT-35 | Otomatik paket | Ülke Tatilleri ve Bölgesel Biçimler | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 264 test / 35 paket, 40 sn |
| BLD-01 | Derleme | Debug ve release derleme, tür denetimi | Hatasız derlenir | Hatasız; debug derlemede 16 uyarı satırı (çoğu aktör yalıtımı) | PASS | - | `swift build`; Swift derleyicisi tür denetimini de yapar |
| BLD-02 | Derleme | Lint | Kural ihlali yok | Çalıştırılmadı | NOT TESTED | - | Projede lint ayarı, bu Mac'te lint aracı yok |
| MEN-01 | Menü | Boş projede göreve bağlı komutlar | Soluk görünür | Soluk | PASS | - | Canlı, M-01 |
| MEN-02 | Menü | Örnek projeyi yükle; dolu projede komut soluk | Yüklenir, sonra soluk | Beklendiği gibi | PASS | - | M-02, M-03 |
| MEN-03 | Menü | Görev, kilometre taşı, özet görev ekle; çoğalt; geri al; yinele | Liste ve geri alma doğru | Doğru | PASS | - | M-04 – M-09 |
| MEN-04 | Menü | Yukarı/aşağı taşı, girintile/çıkıntıla, bağla/bağı kaldır | Sıra, düzey ve bağ değişir | Doğru | PASS | - | M-10 – M-13 |
| MEN-05 | Menü | İlerleme %0–100, elle planlama | Değer göreve işlenir | Doğru | PASS | - | M-14, M-15 |
| MEN-06 | Menü | Görünümler, zaman ölçeği, filtreler | Ekran değişir; sınırda komut soluk | Doğru | PASS | - | M-16 – M-20 |
| MEN-07 | Menü | Gantt biçim anahtarları, detay paneli, daralt/genişlet, şerit | Açılır ve kapanır | Doğru | PASS | - | M-21 – M-23 |
| MEN-08 | Menü | Takvim, proje ayarları, tatil, firma pencereleri | Açılır, Esc kapatır, menü o sırada soluk | Doğru | PASS | - | M-24 |
| MEN-09 | Menü | Komut paleti | Açılır, arar, Enter çalıştırır, Esc kapatır | Doğru | PASS | - | M-25, F-11 |
| MEN-10 | Menü | Baseline kaydet/temizle, kaynak dengele, yeniden hesapla | Veri güncellenir | Doğru | PASS | - | M-26, M-27, K-16 |
| MEN-11 | Menü | Kes, kopyala, yapıştır, sil, tümünü seç | Seçime uygulanır | Doğru | PASS | - | M-38; ayrı bir pano kullanıldı |
| MEN-12 | Menü | Hakkında, Ayarlar, Yardım | Doğru pencere ve adres | Doğru | PASS | - | M-33, M-35, M-37, ekran görüntüsü |
| MEN-13 | Menü | Çalışırken dil değişince bütün menü çevrilir | Hepsi yeni dilde | Ayarlar…, Çoğalt, Farklı Kaydet…, Tümünü Kapat, Son Kullanılanı Aç ve pencere başlığındaki "Adsız" eski dilde kalıyor; yeniden başlatınca menü düzeliyor | FAIL | P3 | BUG-06 |
| KEY-01 | Kısayol | ⌥⌘N, ⌘Z, ⇧⌘Z, ⌘D | İlgili komut çalışır | Çalıştı | PASS | - | K-01 – K-04. İlk koşudaki hata test sürücüsündendi; gerçek tuş kodlarıyla geçti |
| KEY-02 | Kısayol | ⌘1–4, ⌘K, ⌘I, ⌘L, ⇧⌘L, ⌥⌘T, ⌘P, ⇧⌘E, ⌘?, ⌘R | İlgili komut çalışır | Çalıştı | PASS | - | K-05 – K-07, K-10, K-12 – K-16 |
| KEY-03 | Kısayol | ⌘- uzaklaştır | Ölçek bir adım uzaklaşır | Uzaklaştı | PASS | - | K-08 |
| KEY-04 | Kısayol | ⌘+ yakınlaştır, Türkçe Q klavye | Tek kısayolla yakınlaşır | Bu klavyede ⌘+ yalnızca ⇧⌘4 ile yazılıyor; bu, macOS'un ekran görüntüsü kısayolu | FAIL | P3 | BUG-05; eşdeğer menü öğesiyle 49 tuş kodu denendi |
| KEY-05 | Kısayol | ⌘[, ⌘] ve ⇧⌘, uygulamada | İlgili komut çalışır | Sürücü bu tuşları üretemedi. Eşdeğer menü öğesi ⌥⌘8, ⌥⌘9 ve ⇧⌘, tuşlarıyla eşleşti; menü komutları ayrıca geçti | NOT TESTED | - | Gerçek klavyeyle denenmeli |
| FRM-01 | Form ve doğrulama | Proje adı boş; Enter; Esc | Boş ad kaydedilmez; Enter kaydeder; Esc atar | Doğru | PASS | - | F-01 – F-03 |
| FRM-02 | Form ve doğrulama | Firma ve müşteri adı, logolar | Kaydedilir, yeni projede hatırlanır | Doğru | PASS | - | F-04, F-05 |
| FRM-03 | Form ve doğrulama | Görsel olmayan dosya logo olarak | Reddedilir | Reddedildi | PASS | - | F-06 |
| FRM-04 | Form ve doğrulama | Takvim penceresini değiştirmeden onayla | Veri değişmez | Değişmedi | PASS | - | F-07 |
| FRM-05 | Form ve doğrulama | Kaynak ekle; boş ad | Eklenir; boş ad eklenmez | Doğru | PASS | - | F-08, F-09 |
| FRM-06 | Form ve doğrulama | Kaynak ücreti: -5, abc, 12,5 | İlk ikisi mesajla reddedilir, üçüncüsü kaydedilir | Doğru | PASS | - | F-10. İlk koşudaki hata sürücüdendi, düzeltilip yinelendi |
| FRM-07 | Form ve doğrulama | İlerleme yüzdesi: 0, 100, 150, -5, 100,01, 1e3, NaN, boş, harf | Yalnızca geçerli olan alınır | Doğru | PASS | - | X-PCT, 11 senaryo |
| FRM-08 | Form ve doğrulama | Süre: -1g, 99999999g, birim hatası, boş | Reddedilir; geçerliler okunur | Doğru | PASS | - | X-DUR, 16 senaryo |
| FRM-09 | Form ve doğrulama | Maliyet: eksi, çok büyük, harf, hatalı ayırıcı | Reddedilir | Doğru | PASS | - | X-COST, 5 senaryo |
| FRM-10 | Form ve doğrulama | Öncül: kendisi, olmayan satır, 0, hatalı tür | Reddedilir | Doğru | PASS | - | X-PRED, 8 senaryo |
| FRM-11 | Form ve doğrulama | Ad: boş; 10.000 harf, emoji, sağdan sola yazı, SQL/HTML | Boş reddedilir, diğerleri aynen saklanır | Doğru | PASS | - | X-NAME |
| CAL-01 | Proje hesapları | 40 rastgele ağ, toplam 1.000 görev | Bağımsız yazılmış CPM ile aynı | Aynı | PASS | - | X-CPM |
| CAL-02 | Proje hesapları | İşgücü, kullanım ve malzeme maliyeti | Elle hesaplananla aynı | 925 = 925 | PASS | - | X-MAL |
| CAL-03 | Proje hesapları | Döngüsel bağ | Bildirilir, kaydedilebilir, öneri çözer | Doğru | PASS | - | X-CYC |
| CAL-04 | Proje hesapları | Kaynak sil, geri al, ücret değiştir | Atama ve maliyet birlikte güncellenir | Doğru | PASS | - | X-RES |
| CAL-05 | Proje hesapları | 6 tohum × 150 rastgele işlem, tümünü geri al + yinele | Değişmezler korunur, dosya ekranla aynı | Doğru | PASS | - | X-FUZZ, 12 senaryo |
| DAT-01 | Veri | İki proje açıkken düzenle ve geri al | Diğer proje ve dosyası değişmez | Değişmedi | PASS | - | X-ISO, L-10, L-11 |
| DAT-02 | Veri | Kaydet, kapat, yeniden aç | Proje, görev, bağ, kaynak, atama, logo, baseline aynen | Aynı | PASS | - | X-PER |
| DAT-03 | Veri | Bozuk dosya: metin, yarım, başlığı veya ortası bozuk | Açılmaz, dosya değişmez | Açılmadı | PASS | - | X-BAD |
| DAT-04 | Veri | Bozuk dosyada ekrandaki mesaj | Neden söylenir | Yalnızca "“bad.mproj” belgesi açılamadı." yazıyor | FAIL | P2 | BUG-04; ekran görüntüsü |
| DAT-05 | Veri | Sıfır baytlık .mproj | Kullanıcı uyarılır | Uyarısız, boş proje olarak açılıyor | FAIL | P3 | BUG-08 |
| DAT-06 | Veri | Yazılamayan konuma CSV, PDF, XLSX, PNG, XML | Anlaşılır hata | Anlaşılır hata | PASS | - | X-WERR, 6 senaryo |
| LIF-01 | Yaşam döngüsü | Kırmızı düğme, ⌘W, Dosya > Kapat | Pencere gizlenir, kaydeder, uygulama açık kalır | Doğru | PASS | - | L-02, L-03, L-05, L-06 |
| LIF-02 | Yaşam döngüsü | Dock ve menü çubuğu simgesinden geri gelme | Aynı pencere, seçim ve geri alma korunur | Doğru | PASS | - | L-04, L-07. L-04 ilk koşuda bir kez başarısız oldu; sonraki koşuda geçti, nedeni bulunamadı |
| LIF-03 | Yaşam döngüsü | Hücreye yazarken pencereyi kapat | Yazılan kaydedilir | Kaydedildi | PASS | - | L-08 |
| LIF-04 | Yaşam döngüsü | İki pencere, birini kapat, küçült, geri getir | Doğru pencere kapanır ve kaydeder | Doğru | PASS | - | L-12, L-13 |
| LIF-05 | Yaşam döngüsü | Kaydet ve çık; yeniden aç | Bekleyen değişiklik dosyada | Doğru | PASS | - | L-15 ve çıkış sonrası dosya denetimi |
| LIF-06 | Yaşam döngüsü | İlk açılıştaki dil penceresi açıkken sistemden çıkış isteği | Uygulama kapanır | İstek reddediliyor | FAIL | P3 | BUG-07 |
| LOC-01 | Dil ve bölge | TR, EN, DE, FR ekranları | Metinler çevrilmiş, okunur | Görülen ekranlarda doğru | PASS | - | Ekran görüntüleri; örnek projenin içeriği Türkçe |
| LOC-02 | Dil ve bölge | İlk açılışta dil sorusu | Sorulur, seçim saklanır | Doğru | PASS | - | Yayındaki ikili |
| LOC-03 | Dil ve bölge | TR, US, DE, FR, CH, IN, JP, SA, GB biçimleri | Sayı, tarih, para doğru | Doğru | PASS | - | X-REG |
| LOC-04 | Dil ve bölge | 257 bölgenin sayı biçimi | Yazılan geri okunur | Okundu | PASS | - | X-REG |
| LOC-05 | Dil ve bölge | Türkiye 2027 tatilleri | Resmi tatiller doğru günlerde | Doğru | PASS | - | X-HOL, ekran görüntüsü |
| LOC-06 | Dil ve bölge | Her ülkenin 2027 tatilleri | Yerleşimli her ülkede veri var | Ukrayna'da veri yok; kalan 10 boş bölge ada, üs ya da ülke dışı kod | FAIL | P3 | BUG-11 |
| UI-01 | Görünüm | Açık ve koyu mod | Yazı ve düğmeler okunur | Okunur | PASS | - | Gantt, izleme, kaynak, dashboard; koyu: TR, DE |
| UI-02 | Görünüm | 1900×1000 pencere | Taşma yok | Taşma yok | PASS | - | TR ekranları görüldü; EN, DE, FR'de bu boyutta yalnızca ekranın açıldığı denetlendi |
| UI-03 | Görünüm | En küçük pencere (1024×708), Gantt ve dashboard | Taşma yok | Taşma yok; şeridin kalanı kaydırılarak açılıyor | PASS | - | 4 dil |
| UI-04 | Görünüm | En küçük pencere, Kaynak Sayfası ve detay paneli açık | Ad sütunu okunur | Ekran iki yandan kesiliyor; ad sütunu "Pro…", "Yaz…" kadar daralıyor | FAIL | P2 | BUG-03; 4 dilde aynı |
| UI-05 | Görünüm | Pencere en küçük boyutun altına inmez | İnmez | İnmedi | PASS | - | S-02 |
| OUT-01 | Çıktı ve içe aktarma | PDF, PNG, XLSX, CSV, XML: 4 dil × 3 bölge, normal ve müşteri | 120 dosya geçerli | 120 dosya geçerli; CSV'de formül yok | PASS | - | X-OUT |
| OUT-02 | Çıktı ve içe aktarma | Müşteri çıktısında gizlilik | Maliyet, not ve kaynak yok | Yok | PASS | - | X-OUT |
| OUT-03 | Çıktı ve içe aktarma | Logolar PDF ve Excel'de | Görünür | Var | PASS | - | X-OUT, PDF önizleme |
| OUT-04 | Çıktı ve içe aktarma | PDF sayfa düzeni | Öğeler sayfa içinde | En sağdaki kilometre taşı kenardan biraz taşıyor | FAIL | P3 | BUG-12 |
| OUT-05 | Çıktı ve içe aktarma | Boş proje çıktıları; Vazgeç | Hata yok; Vazgeç dosya yazmaz | Doğru | PASS | - | X-OUT, M-31 |
| OUT-06 | Çıktı ve içe aktarma | Yazdır | Baskı işi hazırlanır | Hazırlandı | PASS | - | M-32; kâğıda basılmadı |
| OUT-07 | Çıktı ve içe aktarma | XML ve CSV içe aktarma | Görevler gelir; CSV sona ekler | Doğru | PASS | - | M-30 |
| OUT-08 | Çıktı ve içe aktarma | Bozuk CSV, XML, .mpp | Proje değişmez, mesaj çıkar | Doğru | PASS | - | X-IMP, 5 senaryo |
| OUT-09 | Çıktı ve içe aktarma | Gerçek .mpp dosyası içe aktarma | Görevler gelir | Çalıştırılamadı | BLOCKED | - | Yayındaki pakette dönüştürücü yok; uygulama bunu açıkça söylüyor |
| BAK-01 | Yedekleme | Kısa ya da farklı parola | Yedekleme başlamaz | Başlamadı | PASS | - | F-12, F-13 |
| BAK-02 | Yedekleme | Menüden Tam Yedek Al, doğru parola | Şifreli dosya oluşur | Her seferinde "Yedek dosyası eksik ya da bozuk. Hiçbir şey değiştirilmedi." Dosya oluşmuyor | FAIL | P0 | BUG-01; ekranda 3 koşu, çekirdekte 40/40 deneme |
| BAK-03 | Yedekleme | Yedek çekirdeği: 30 proje, şifreli, başka klasöre | Baytları aynı geri gelir | Aynı | PASS | - | X-BAK. Penceredeki son denetimi içermez |
| BAK-04 | Yedekleme | Menüden geri yükleme: yanlış ve doğru parola | Yanlış reddedilir; proje, firma ve logo gelir | Doğru; 30 proje | PASS | - | F-15, F-16. Yedek dosyası test koduyla üretildi |
| BAK-05 | Yedekleme | Aynı yedeği ikinci kez yükle | Kopya üretmez | Üretmedi | PASS | - | X-BAK |
| BAK-06 | Yedekleme | Bilgisayar taşıma uçtan uca: menüden yedek al, öteki Mac'te yükle | Projeler taşınır | Çalıştırılamadı | BLOCKED | P0 | BUG-01 ilk adımı engelliyor |
| UPD-01 | Güncelleme ve ağ | 1.3.0 canlı denetim | "Güncel" der | Dedi | PASS | - | U-01, GitHub |
| UPD-02 | Güncelleme ve ağ | 1.2.2 → yayındaki 1.3.0 gerçek güncelleme | Sorar, indirir, doğrular, değiştirir | 21 sn; sonuç yayındaki uygulamayla birebir aynı, imza sağlam | PASS | - | 1.2.2 kaynağından derlenen kopya; otomatik yeniden açılma kapatılmıştı |
| UPD-03 | Güncelleme ve ağ | Güncellemeden sonra otomatik yeniden açılma | Yeni sürüm açılır | Denenmedi | NOT TESTED | - | Yeni sürüm gerçek ayarları kullanacağı için kapatıldı |
| UPD-04 | Güncelleme ve ağ | Ağ kapalıyken açılış, düzenleme, denetim | Uygulama çalışır, mesaj çıkar | Çalıştı; ağ hatalarının 5 metni de anlaşılır | PASS | - | U-01, U-02, X-NET. Ağ izinle kesildi, Wi-Fi kapatılmadı |
| UPD-05 | Güncelleme ve ağ | Tatil verisini canlı güncelle | Sonuç bildirilir | Bildirildi, yeni veri yok | PASS | - | U-02 |
| FBK-01 | Geri bildirim | Hata Bildir, Öneride Bulun | Doğru adrese e-posta taslağı | Doğru | PASS | - | M-33; adres yakalandı, e-posta gönderilmedi |
| FBK-02 | Geri bildirim | Taslakta özel veri | Proje ya da kullanıcı bilgisi yok | Yok | PASS | - | M-34 |
| PRF-01 | Performans | Boştayken CPU ve bellek | Belirgin yük yok | 10 sn'de 0,02 sn CPU; 86 MB | PASS | - | Yayındaki ikili |
| PRF-02 | Performans | 2.000 görev: aç, düzenle, sil, geri al | Kullanılabilir | Açma 0,6 sn; işlemler 1,1–1,5 sn | PASS | - | Release derleme |
| PRF-03 | Performans | 5.000 görev: düzenleme akıcılığı | Ekran donmaz | Her değişiklikte ekran 1,6–4,7 sn donuyor; işlem 2,3–7,1 sn, kaydırma adımı ort. 277 ms | FAIL | P2 | BUG-02 |
| PRF-04 | Performans | 10.000 görev: kaydet, aç, dışa aktar | Çökmeden tamamlanır | Tamamlandı; düzenleme 12 sn, özet silme 28 sn | PASS | - | X-BIG, debug derleme; release süresi ölçülmedi |
| PRF-05 | Performans | Saatlerce açık kalınca bellek | Artmaz | Denenmedi | NOT TESTED | - | Uzun süreli izleme yapılmadı |
| INS-01 | Kurulum | İki DMG bağlanır, içerik ve imza bütünlüğü | Açılır, imza sağlam | Sağlam; kurulum paketindeki uygulama DMG'dekiyle aynı | PASS | - | `hdiutil`, `codesign` |
| INS-02 | Kurulum | Gatekeeper değerlendirmesi | Kabul edilir | Reddediliyor: Developer ID ve notarization yok | FAIL | P1 | BUG-09; bilinen SEC-02 |
| INS-03 | Kurulum | PKG ile gerçek kurulum | Kurulur | Çalıştırılmadı | BLOCKED | - | Yönetici parolası gerekiyor ve kullanıcının kurulu uygulamasını değiştirir |
| INS-04 | Kurulum | Uygulamayı sil | Projeler kalır | 30 projenin 30'u kaldı. Yedekler, tercihler ve ağ önbelleği de kalıyor | PASS | - | Test kopyası silindi; README'de kaldırma bölümü yok |
| INS-05 | Kurulum | İlk açılış, temiz ayarlarla | Dil sorusu, sonra boş proje | Doğru | PASS | - | Yayındaki ikili |
| INS-06 | Kurulum | macOS 14 ve 15 | Çalışır | Denenmedi | NOT TESTED | - | Yalnızca macOS 27.3.1, Apple M1 |
| CMP-01 | Uyumluluk | v1.0.1 ve v1.2.2 dosyalarını aç, düzenle | Görev, tarih, maliyet, bağ, baseline aynı | Aynı | PASS | - | X-OLD; dosyaları o sürümler yazdı |
| CMP-02 | Uyumluluk | v1.0.1 dosyası yeniden hesaplanınca | Yalnızca belgelenen değişiklik | 4 satırın bitişi önceki iş gününün sonuna geldi; CHANGELOG'da yazılı | PASS | - | X-OLD |
| CMP-03 | Uyumluluk | 1.3.0 dosyası 1.2.2'de | Açılır ya da açıkça reddedilir | Açıldı, 12 görev okundu | PASS | - | Veritabanı katmanında |
| SEC-R01 | Güvenlik regresyonu | SEC-01 güncelleme doğrulaması | Yalnızca geçerli paket kurulur | Testler geçti; yayın anahtarı yok, bu yüzden yalnızca özet denetleniyor | PASS | - | UpdateTests; açık kalan kısım SECURITY_AUDIT.md'de |
| SEC-R02 | Güvenlik regresyonu | SEC-03, 04, 09, 13 aşırı değer, derinlik, SQL tetikleyici, boyut | Çökmeden reddedilir | Geçti | PASS | - | SecurityTests |
| SEC-R03 | Güvenlik regresyonu | SEC-05 geçici kopyalar | Gizli ve kapanınca silinir | Geçti | PASS | - | SecurityTests; canlı çıkışta kopya kalmadı |
| SEC-R04 | Güvenlik regresyonu | SEC-07 CSV formülü | Metin olarak yazılır | Geçti | PASS | - | SecurityTests, X-OUT |
| SEC-R05 | Güvenlik regresyonu | SEC-08 dönüştürücü sınırları | Süre ve boyut aşımı durdurulur | Geçti | PASS | - | Sahte dönüştürücüyle |
| SEC-R06 | Güvenlik regresyonu | SEC-10 yedek şifreleme varsayılanı | Seçili gelir | Seçili | PASS | - | Ekran görüntüsü; yedek alınamıyor, BUG-01 |
| SEC-R07 | Güvenlik regresyonu | SEC-14 yarım PNG | Reddedilir | Geçti | PASS | - | LetterheadTests |
| SEC-R08 | Güvenlik regresyonu | SEC-15 yedek güncelleme denetimini kapatacaksa uyarı | Uyarı görünür | Ekranda denenmedi | NOT TESTED | - | Kodda koşul var, otomatik test yok |
| SEC-R09 | Güvenlik regresyonu | SEC-02, SEC-16 hardened runtime ve kitaplık yolu | Açık; yalnızca sistem yolu | Açık; yalnızca `/usr/lib/swift` | PASS | - | `codesign`, `otool` |
| STB-01 | Kararlılık | Çalışma sırasında AppKit uyarısı | Uyarı yok | "reentrant operation in its NSTableView delegate" uyarısı yazılıyor | FAIL | P3 | BUG-10 |
| ACC-01 | Kararlılık | VoiceOver ve yalnızca klavyeyle gezinme | Bütün düğmeler okunur | Ekran okuyucuyla denenmedi | NOT TESTED | - | Düğme etiketleri AUT paketinde denetleniyor |

## 5. Eksik testler

**Engellenen**
- Gerçek `.mpp` dosyası: dönüştürücü yayındaki pakette yok.
- PKG ile kurulum: yönetici parolası gerekiyor.
- Menüden yedek alıp başka Mac'e taşıma: BUG-01.

**Yapılmayan**
- Başka bir Mac, macOS 14 ve 15, ikinci ekran
- Fiziksel klavye ve fare, VoiceOver, kâğıda yazdırma
- Gerçek e-posta uygulamasıyla gönderim
- Güncelleme sonrası otomatik yeniden açılma
- Saatlerce açık kalınca bellek kullanımı; release derlemede 10.000 görev
- Lint; yedeğin güncelleme denetimini kapatma uyarısı

## 6. Yayın engelleri

1. **BUG-01:** Tam Yedek Al düzeltilmeli ve pencereden uçtan uca yeniden test edilmeli.
2. **BUG-09 / SEC-01 / SEC-02:** Developer ID, notarization ve güncelleme anahtarı yok. Geniş dağıtım için engel. Sürüm bu haliyle dağıtılacaksa, riskin bilerek kabul edilmesi gerekir.

## 7. Karar

**NO-GO**

BUG-01 düzeltilip BAK-02 ve BAK-06 geçerse karar **CONDITIONAL GO** olur; koşul, imza eksiğinin (BUG-09) kabul edilmesi ya da giderilmesidir. Yayındaki 1.3.0'ı kullananlar düzeltmeye kadar `.mproj` dosyalarını elle kopyalayarak yedek almalıdır.
