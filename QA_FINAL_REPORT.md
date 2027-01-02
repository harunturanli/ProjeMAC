# ProjeMAC – Nihai QA Raporu (düzeltmelerden sonra)

Tarih: 2 Ocak 2027 · Kod: commit `c7eca32` (1.3.0 + düzeltmeler) · Ortam: macOS 27.3.1, Apple M1, 16 GB

## 1. Yönetici özeti

**Karar: CONDITIONAL GO.** P0 hatası kapandı: Tam Yedek Al çalışıyor ve yedek pencereden geri yüklenebiliyor. Koşul, Developer ID imzası ile notarization eksiğinin giderilmesi ya da bu riskin bilerek kabul edilmesi.

- 12 hatanın **11'i düzeltildi**. Açık kalan tek hata BUG-09 (P1): Apple Developer hesabı gerektiriyor.
- 5.000 görevde ekran donması 1,6–4,7 saniyeden 0,15–0,40 saniyeye indi.
- **1.3.0'da bu hatalar var.** Dokuz düzeltme 1.3.1, BUG-10 ve BUG-11 1.3.2 ile geldi.

## 2. Test kapsamı ve başarı oranı

| Durum | Sayı |
|---|--:|
| PASS | 132 |
| FAIL | 1 |
| BLOCKED | 2 |
| NOT TESTED | 7 |
| **Toplam** | **142** |

- Çalıştırılan testlerde başarı: **%99,2** (132/133).
- Otomatik paketler çıkarılınca: %99,0 (96/97).
- Çalıştırılabilen kapsam: %93,7 (133/142).
- Otomatik testlerin satır kapsamı: toplam %65,9; çekirdek yaklaşık %94, arayüz yaklaşık %54. Arayüzün kalanı canlı testlerle denendi, ama bunlar orana dahil değil.

### Envanter

| Modül | PASS | FAIL | BLOCKED | NOT TESTED |
|---|--:|--:|--:|--:|
| Otomatik paket | 36 | 0 | 0 | 0 |
| Derleme | 1 | 0 | 0 | 1 |
| Menü | 13 | 0 | 0 | 0 |
| Kısayol | 4 | 0 | 0 | 1 |
| Form ve doğrulama | 11 | 0 | 0 | 0 |
| Proje hesapları | 5 | 0 | 0 | 0 |
| Veri | 6 | 0 | 0 | 0 |
| Yaşam döngüsü | 6 | 0 | 0 | 0 |
| Dil ve bölge | 6 | 0 | 0 | 0 |
| Görünüm | 5 | 0 | 0 | 0 |
| Çıktı ve içe aktarma | 8 | 0 | 1 | 0 |
| Yedekleme | 6 | 0 | 0 | 0 |
| Güncelleme ve ağ | 4 | 0 | 0 | 1 |
| Geri bildirim | 2 | 0 | 0 | 0 |
| Performans | 4 | 0 | 0 | 1 |
| Kurulum | 3 | 1 | 1 | 1 |
| Uyumluluk | 3 | 0 | 0 | 0 |
| Güvenlik regresyonu | 8 | 0 | 0 | 1 |
| Kararlılık | 1 | 0 | 0 | 1 |

### Yöntem ve sınırları

- **Otomatik:** projedeki 274 test; 10'u bu düzeltmeler için eklendi.
- **Ek senaryolar (X-…):** düzeltilmiş kodda yeniden çalıştırıldı. Tek fark CMP-02 (belgelenmiş davranış). Bu senaryolar 1.3.1 kodunda çalıştırıldı; 1.3.2 için yinelenmedi.
- **Canlı (M, K, L, F, S, U…):** düzeltilmiş kaynağa test sürücüsü eklenmiş release derleme. Sürücü gerçek pencere, menü ve alanları kullanır, fare ve fiziksel klavye kullanmaz. Dosya seçme ve yazdırma pencereleri taklit edildi.
- **Yayındaki ikili:** ilk açılış, çevrimdışı açılış, bozuk dosya, boşta yük ve paket denetimleri.
- **Yeniden çalıştırılanlar:** otomatik paketler, menü, kısayol, form, yaşam döngüsü, veri, yedekleme, performans, çıktı, uyumluluk, ekran görüntüleri, derleme ve Gatekeeper.
- **İlk turdan aktarılanlar:** gerçek güncelleme (UPD-02), DMG denetimi, kaldırma, yayındaki ikiliyle ilk açılış. Bu bölümlerin kodu değişmedi. Satır kapsamı da ilk turun ölçümü.
- **Başarısız canlı koşular:** yaşam döngüsü, menü ve form testleri bazı koşularda başarısız oldu. Görülen iki neden test ortamındaydı: macOS önceki denemelerin pencerelerini geri açıyordu ve odak başka bir pencerede kalıyordu. İki neden giderilince üç test de geçti (yaşam döngüsü 16/16, form 12/12). Menü testinde kalan beş kısayol satırı yapay tuş kullanıyor; dördü gerçek tuş kodlarıyla geçti, ⇧⌘, KEY-05'te denenmedi olarak duruyor. Ayrıntı kaydı olmayan ilk iki başarısız koşunun nedeni aynı belirtilere dayanan bir çıkarımdır.
- **1.3.2 turu:** otomatik testler, menü, form, yaşam döngüsü, yedekleme, 5.000 görev ve dört dilde ekran görüntüleri yinelendi. Ekran kilitliydi; macOS bu durumda hiçbir uygulamayı öne getirmediği için test sürücüsü anahtar pencereyi uygulama içinde belirledi. Kısayollar gerçek tuş kodlarıyla bu turda yinelenmedi.
- Gerçek kullanıcı projeleri kullanılmadı; testler ayrı kimlik ve ayrı ev klasörüyle çalıştı. İlk turdaki yalıtım hatası (Aç penceresinin hatırladığı klasörün değişmesi) yinelenmedi.

## 3. Hata listesi

P0: yayını durdurur · P1: yayından önce çözülmeli · P2: sonraki sürümde · P3: düşük

| No | Öncelik | Hata | Durum | Yapılan ya da kalan | Commit |
|---|---|---|---|---|---|
| BUG-01 | P0 | Tam Yedek Al her seferinde "eksik ya da bozuk" diyor | Düzeltildi | Yedeğin tarihi dosyadaki gibi tam saniye tutuluyor; yazma ve denetleme testli ortak koda alındı | `5947e5d` |
| BUG-09 | P1 | Gatekeeper uygulamayı reddediyor | **Açık** | Kodla çözülemez: Apple Developer hesabı, Developer ID sertifikası ve notarization gerekiyor (SEC-02) | – |
| BUG-02 | P2 | 5.000 görevde her değişiklik ekranı donduruyor | Düzeltildi | Toplu değişiklikler tek seferde yayımlanıyor, yalnızca değişen satırlar yazılıyor, Gantt yalnızca görünen satırları çiziyor | `d9a780c` |
| BUG-03 | P2 | En küçük pencerede Kaynak Sayfası kesiliyor | Düzeltildi | Sığmayınca yana kaydırılıyor | `b74d9a9` |
| BUG-04 | P2 | Bozuk projede neden gösterilmiyor | Düzeltildi | Neden macOS penceresinde yazıyor | `5bc3a46` |
| BUG-05 | P3 | ⌘+ Türkçe Q klavyede kullanılamıyor | Düzeltildi | Bu klavyelerde kısayol ⌘= | `4a63d74` |
| BUG-06 | P3 | Dil değişince bazı menü öğeleri eski dilde | Düzeltildi | Standart dosya öğeleri ve Ayarlar çevriliyor; macOS'in kendi öğeleri (Paylaş, Servisler…) yeniden açılınca değişiyor | `4a63d74` |
| BUG-07 | P3 | Dil seçme penceresi açıkken çıkış reddediliyor | Düzeltildi | Pencere artık çıkışı engellemiyor | `22ecb5d` |
| BUG-08 | P3 | Sıfır baytlık dosya uyarısız boş proje oluyor | Düzeltildi | Bozuk dosya uyarısı çıkıyor | `5bc3a46` |
| BUG-10 | P3 | NSTableView yeniden giriş uyarısı | Düzeltildi | macOS 27'de SwiftUI `List`, satırları ekrana sığmayınca bu uyarıyı yazıyor; en yalın listede de yeniden üretildi. Uygulamadaki beş liste aynı görünen `Table` ya da düz satırlarla değiştirildi | `c7eca32` |
| BUG-11 | P3 | Ukrayna için tatil verisi yok | Düzeltildi | Eksik veri değilmiş: kaynak veri, sıkıyönetim yasasına dayanarak Ukrayna'da tatil günü göstermiyor. Ekran artık bunu yazıyor; 1.3.1'deki "veri yok" açıklaması yanlıştı | `a2032e3` |
| BUG-12 | P3 | PDF'te son kilometre taşı kenardan taşıyor | Düzeltildi | Sağ kenara pay eklendi | `a2a21c9` |

Kalıcı testler: `BackupTests` (`5947e5d`) ve `FinalQAFixTests` (`7980138`). BUG-03, BUG-07 ve BUG-10 yalnızca canlı denendi, kalıcı otomatik testleri yok.

Gözlem: otomatik testler tercihler klasöründe dört küçük boş dosya bırakıyor. Uygulamayı etkilemiyor.

## 4. Test sonuçları

| Test ID | Modül | Senaryo | Beklenen sonuç | Gerçekleşen sonuç | Durum | Öncelik | Kanıt veya açıklama |
|---|---|---|---|---|---|---|---|
| AUT-01 | Otomatik paket | Aşama 1 — Veritabanı Şeması ve Repository Testleri | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 274 test / 36 paket, 35 sn |
| AUT-02 | Otomatik paket | Aşama 2 — Baseline Variance Testleri | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 274 test / 36 paket, 35 sn |
| AUT-03 | Otomatik paket | Aşama 2 — CalendarCalculator Birim Testleri | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 274 test / 36 paket, 35 sn |
| AUT-04 | Otomatik paket | Aşama 2 — SchedulingEngine (CPM, Bağımlılıklar, Çakışma, Performans) | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 274 test / 36 paket, 35 sn |
| AUT-05 | Otomatik paket | Aşama 3 — Süre, Öncül Ayrıştırıcı ve Undo Testleri | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 274 test / 36 paket, 35 sn |
| AUT-06 | Otomatik paket | Aşama 4 — MSPDI XML, CSV ve MPXJ Sidecar Testleri | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 274 test / 36 paket, 35 sn |
| AUT-07 | Otomatik paket | Aşama 5 — Vektör PDF/PNG Baskı ve 2.000 Görev Performans Doğrulaması | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 274 test / 36 paket, 35 sn |
| AUT-08 | Otomatik paket | Dashboard | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 274 test / 36 paket, 35 sn |
| AUT-09 | Otomatik paket | Diller | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 274 test / 36 paket, 35 sn |
| AUT-10 | Otomatik paket | Düğme etiketleri | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 274 test / 36 paket, 35 sn |
| AUT-11 | Otomatik paket | Görünüm Modu | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 274 test / 36 paket, 35 sn |
| AUT-12 | Otomatik paket | Güncelleme | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 274 test / 36 paket, 35 sn |
| AUT-13 | Otomatik paket | Günlük Düzenleme | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 274 test / 36 paket, 35 sn |
| AUT-14 | Otomatik paket | Güvenlik | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 274 test / 36 paket, 35 sn |
| AUT-15 | Otomatik paket | Kaynak Dengeleme | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 274 test / 36 paket, 35 sn |
| AUT-16 | Otomatik paket | Kaynak Düzenleme | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 274 test / 36 paket, 35 sn |
| AUT-17 | Otomatik paket | Kişisel İzinler | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 274 test / 36 paket, 35 sn |
| AUT-18 | Otomatik paket | MS Project XML Takvimi | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 274 test / 36 paket, 35 sn |
| AUT-19 | Otomatik paket | MS Project XML İzinleri | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 274 test / 36 paket, 35 sn |
| AUT-20 | Otomatik paket | Menü ve gezinme görünümü | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 274 test / 36 paket, 35 sn |
| AUT-21 | Otomatik paket | Müşteri Anteti | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 274 test / 36 paket, 35 sn |
| AUT-22 | Otomatik paket | Müşteri Çıktısı | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 274 test / 36 paket, 35 sn |
| AUT-23 | Otomatik paket | Para Birimi Yazımı | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 274 test / 36 paket, 35 sn |
| AUT-24 | Otomatik paket | Proje Ayarları | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 274 test / 36 paket, 35 sn |
| AUT-25 | Otomatik paket | QA bulguları — Hesap ve dosya | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 274 test / 36 paket, 35 sn |
| AUT-26 | Otomatik paket | QA bulguları — Proje | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 274 test / 36 paket, 35 sn |
| AUT-27 | Otomatik paket | Regresyonlar — Ekran | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 274 test / 36 paket, 35 sn |
| AUT-28 | Otomatik paket | Regresyonlar — İçe/Dışa Aktarma, Görev İşlemleri ve Hesaplama | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 274 test / 36 paket, 35 sn |
| AUT-29 | Otomatik paket | Tam Yedek ve Geri Yükleme | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 274 test / 36 paket, 35 sn |
| AUT-30 | Otomatik paket | Uçtan Uca Tüm Fonksiyon Denetimi | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 274 test / 36 paket, 35 sn |
| AUT-31 | Otomatik paket | Veri Kaybı Regresyonları — Kaydet ve Yeniden Aç | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 274 test / 36 paket, 35 sn |
| AUT-32 | Otomatik paket | Yeni Proje | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 274 test / 36 paket, 35 sn |
| AUT-33 | Otomatik paket | Çalışma Takvimi | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 274 test / 36 paket, 35 sn |
| AUT-34 | Otomatik paket | Çoklu Seçim ve Pano | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 274 test / 36 paket, 35 sn |
| AUT-35 | Otomatik paket | Ülke Tatilleri ve Bölgesel Biçimler | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 274 test / 36 paket, 35 sn |
| AUT-36 | Otomatik paket | Son QA düzeltmeleri | Paketteki bütün testler geçer | Geçti | PASS | - | `swift test`, 274 test / 36 paket, 35 sn |
| BLD-01 | Derleme | Debug ve release derleme, tür denetimi | Hatasız derlenir | Hatasız; release paketi de üretildi, imza bütünlüğü sağlam | PASS | - | `swift build`; Swift derleyicisi tür denetimini de yapar |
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
| MEN-13 | Menü | Çalışırken dil değişince bütün menü çevrilir | Hepsi yeni dilde | ProjeMAC komutları ve standart dosya öğeleri hemen çevriliyor; Paylaş, Servisler, Otomatik Doldur, Dikte, Emoji ve "Adsız" macOS'e ait, yeniden açılınca değişiyor | PASS | - | BUG-06 düzeltildi; canlı menü dökümü, FinalQAFixTests |
| KEY-01 | Kısayol | ⌥⌘N, ⌘Z, ⇧⌘Z, ⌘D | İlgili komut çalışır | Çalıştı | PASS | - | K-01 – K-04. İlk koşudaki hata test sürücüsündendi; gerçek tuş kodlarıyla geçti |
| KEY-02 | Kısayol | ⌘1–4, ⌘K, ⌘I, ⌘L, ⇧⌘L, ⌥⌘T, ⌘P, ⇧⌘E, ⌘?, ⌘R | İlgili komut çalışır | Çalıştı | PASS | - | K-05 – K-07, K-10, K-12 – K-16 |
| KEY-03 | Kısayol | ⌘- uzaklaştır | Ölçek bir adım uzaklaşır | Uzaklaştı | PASS | - | K-08 |
| KEY-04 | Kısayol | ⌘+ yakınlaştır, Türkçe Q klavye | Tek kısayolla yakınlaşır | Menüde ⌘= görünüyor ve Türkçe Q'da ⇧⌘0 ile çalışıyor | PASS | - | BUG-05 düzeltildi; K-08, gerçek tuş kodlarıyla |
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
| DAT-04 | Veri | Bozuk dosyada ekrandaki mesaj | Neden söylenir | "“bad.mproj” belgesi açılamadı. Dosya bozuk ya da bir ProjeMAC projesi değil." | PASS | - | BUG-04 düzeltildi; ekran görüntüsü |
| DAT-05 | Veri | Sıfır baytlık .mproj | Kullanıcı uyarılır | Aynı uyarı çıkıyor | PASS | - | BUG-08 düzeltildi; ekran görüntüsü |
| DAT-06 | Veri | Yazılamayan konuma CSV, PDF, XLSX, PNG, XML | Anlaşılır hata | Anlaşılır hata | PASS | - | X-WERR, 6 senaryo |
| LIF-01 | Yaşam döngüsü | Kırmızı düğme, ⌘W, Dosya > Kapat | Pencere gizlenir, kaydeder, uygulama açık kalır | Doğru | PASS | - | L-02, L-03, L-05, L-06 |
| LIF-02 | Yaşam döngüsü | Dock ve menü çubuğu simgesinden geri gelme | Aynı pencere, seçim ve geri alma korunur | Doğru | PASS | - | L-04, L-07. Başarısız koşuların nedeni bulundu: bölüm 2, yöntem |
| LIF-03 | Yaşam döngüsü | Hücreye yazarken pencereyi kapat | Yazılan kaydedilir | Kaydedildi | PASS | - | L-08 |
| LIF-04 | Yaşam döngüsü | İki pencere, birini kapat, küçült, geri getir | Doğru pencere kapanır ve kaydeder | Doğru | PASS | - | L-12, L-13 |
| LIF-05 | Yaşam döngüsü | Kaydet ve çık; yeniden aç | Bekleyen değişiklik dosyada | Doğru | PASS | - | L-15 ve çıkış sonrası dosya denetimi |
| LIF-06 | Yaşam döngüsü | İlk açılıştaki dil penceresi açıkken sistemden çıkış isteği | Uygulama kapanır | Uygulama kapandı; dil kaydedilmedi, sonraki açılışta yine soruyor | PASS | - | BUG-07 düzeltildi; canlı |
| LOC-01 | Dil ve bölge | TR, EN, DE, FR ekranları | Metinler çevrilmiş, okunur | Görülen ekranlarda doğru | PASS | - | Ekran görüntüleri; örnek projenin içeriği Türkçe |
| LOC-02 | Dil ve bölge | İlk açılışta dil sorusu | Sorulur, seçim saklanır | Doğru | PASS | - | Yayındaki ikili |
| LOC-03 | Dil ve bölge | TR, US, DE, FR, CH, IN, JP, SA, GB biçimleri | Sayı, tarih, para doğru | Doğru | PASS | - | X-REG |
| LOC-04 | Dil ve bölge | 257 bölgenin sayı biçimi | Yazılan geri okunur | Okundu | PASS | - | X-REG |
| LOC-05 | Dil ve bölge | Türkiye 2027 tatilleri | Resmi tatiller doğru günlerde | Doğru | PASS | - | X-HOL, ekran görüntüsü |
| LOC-06 | Dil ve bölge | Her ülkenin 2027 tatilleri | Yerleşimli her ülkede veri ya da açıklama var | Ukrayna'da sıkıyönetim nedeniyle tatil günü olmadığı yazıyor | PASS | - | BUG-11 düzeltildi; ekran görüntüsü, FinalQAFixTests |
| UI-01 | Görünüm | Açık ve koyu mod | Yazı ve düğmeler okunur | Okunur | PASS | - | Gantt, izleme, kaynak, dashboard; koyu: TR, DE |
| UI-02 | Görünüm | 1900×1000 pencere | Taşma yok | Taşma yok | PASS | - | TR ekranları görüldü; EN, DE, FR'de bu boyutta yalnızca ekranın açıldığı denetlendi |
| UI-03 | Görünüm | En küçük pencere (1024×708), Gantt ve dashboard | Taşma yok | Taşma yok; şeridin kalanı kaydırılarak açılıyor | PASS | - | 4 dil |
| UI-04 | Görünüm | En küçük pencere, Kaynak Sayfası ve detay paneli açık | Ad sütunu okunur | Adlar okunuyor; sığmayan sütunlar yana kaydırılıyor | PASS | - | BUG-03 düzeltildi; 4 dilde ekran görüntüsü |
| UI-05 | Görünüm | Pencere en küçük boyutun altına inmez | İnmez | İnmedi | PASS | - | S-02 |
| OUT-01 | Çıktı ve içe aktarma | PDF, PNG, XLSX, CSV, XML: 4 dil × 3 bölge, normal ve müşteri | 120 dosya geçerli | 120 dosya geçerli; CSV'de formül yok | PASS | - | X-OUT |
| OUT-02 | Çıktı ve içe aktarma | Müşteri çıktısında gizlilik | Maliyet, not ve kaynak yok | Yok | PASS | - | X-OUT |
| OUT-03 | Çıktı ve içe aktarma | Logolar PDF ve Excel'de | Görünür | Var | PASS | - | X-OUT, PDF önizleme |
| OUT-04 | Çıktı ve içe aktarma | PDF sayfa düzeni | Öğeler sayfa içinde | Son kilometre taşı sayfanın içinde | PASS | - | BUG-12 düzeltildi; PDF önizleme, FinalQAFixTests |
| OUT-05 | Çıktı ve içe aktarma | Boş proje çıktıları; Vazgeç | Hata yok; Vazgeç dosya yazmaz | Doğru | PASS | - | X-OUT, M-31 |
| OUT-06 | Çıktı ve içe aktarma | Yazdır | Baskı işi hazırlanır | Hazırlandı | PASS | - | M-32; kâğıda basılmadı |
| OUT-07 | Çıktı ve içe aktarma | XML ve CSV içe aktarma | Görevler gelir; CSV sona ekler | Doğru | PASS | - | M-30 |
| OUT-08 | Çıktı ve içe aktarma | Bozuk CSV, XML, .mpp | Proje değişmez, mesaj çıkar | Doğru | PASS | - | X-IMP, 5 senaryo |
| OUT-09 | Çıktı ve içe aktarma | Gerçek .mpp dosyası içe aktarma | Görevler gelir | Çalıştırılamadı | BLOCKED | - | Yayındaki pakette dönüştürücü yok; uygulama bunu açıkça söylüyor |
| BAK-01 | Yedekleme | Kısa ya da farklı parola | Yedekleme başlamaz | Başlamadı | PASS | - | F-12, F-13 |
| BAK-02 | Yedekleme | Menüden Tam Yedek Al, doğru parola | Şifreli dosya oluşur | Oluştu ve denetimden geçti | PASS | - | BUG-01 düzeltildi; F-14, çekirdekte 40/40 |
| BAK-03 | Yedekleme | Yedek çekirdeği: 30 proje, şifreli, başka klasöre | Baytları aynı geri gelir | Aynı | PASS | - | X-BAK. Penceredeki son denetimi içermez |
| BAK-04 | Yedekleme | Menüden geri yükleme: yanlış ve doğru parola | Yanlış reddedilir; proje, firma ve logo gelir | Doğru; 30 proje | PASS | - | F-15, F-16. Yedek dosyası test koduyla üretildi |
| BAK-05 | Yedekleme | Aynı yedeği ikinci kez yükle | Kopya üretmez | Üretmedi | PASS | - | X-BAK |
| BAK-06 | Yedekleme | Bilgisayar taşıma uçtan uca: menüden yedek al, öteki Mac'te yükle | Projeler taşınır | Pencereden alınan şifreli yedek, temiz bir kullanıcı klasörüne pencereden yüklendi: proje ve firma bilgisi geldi | PASS | - | Aynı Mac'te, ayrı ev klasörüyle; ikinci bir Mac denenmedi |
| UPD-01 | Güncelleme ve ağ | 1.3.0 canlı denetim | "Güncel" der | Dedi | PASS | - | U-01, GitHub |
| UPD-02 | Güncelleme ve ağ | 1.2.2 → yayındaki 1.3.0 gerçek güncelleme | Sorar, indirir, doğrular, değiştirir | 21 sn; sonuç yayındaki uygulamayla birebir aynı, imza sağlam | PASS | - | 1.2.2 kaynağından derlenen kopya; otomatik yeniden açılma kapatılmıştı |
| UPD-03 | Güncelleme ve ağ | Güncellemeden sonra otomatik yeniden açılma | Yeni sürüm açılır | Denenmedi | NOT TESTED | - | Yeni sürüm gerçek ayarları kullanacağı için kapatıldı |
| UPD-04 | Güncelleme ve ağ | Ağ kapalıyken açılış, düzenleme, denetim | Uygulama çalışır, mesaj çıkar | Çalıştı; ağ hatalarının 5 metni de anlaşılır | PASS | - | U-01, U-02, X-NET. Ağ izinle kesildi, Wi-Fi kapatılmadı |
| UPD-05 | Güncelleme ve ağ | Tatil verisini canlı güncelle | Sonuç bildirilir | Bildirildi, yeni veri yok | PASS | - | U-02 |
| FBK-01 | Geri bildirim | Hata Bildir, Öneride Bulun | Doğru adrese e-posta taslağı | Doğru | PASS | - | M-33; adres yakalandı, e-posta gönderilmedi |
| FBK-02 | Geri bildirim | Taslakta özel veri | Proje ya da kullanıcı bilgisi yok | Yok | PASS | - | M-34 |
| PRF-01 | Performans | Boştayken CPU ve bellek | Belirgin yük yok | 10 sn'de 0,02 sn CPU; 86 MB | PASS | - | Yayındaki ikili |
| PRF-02 | Performans | 2.000 görev: aç, düzenle, sil, geri al | Kullanılabilir | Açma 0,3 sn; işlemler 0,4–0,6 sn, donma 0,1–0,2 sn (önce işlemler 1,1–1,5 sn) | PASS | - | Release derleme |
| PRF-03 | Performans | 5.000 görev: düzenleme akıcılığı | Ekran donmaz | Donma 0,15–0,40 sn (önce 1,6–4,7); işlem 0,5–0,7 sn (önce 2,3–7,1); kaydırma adımı ort. 43 ms (önce 277) | PASS | - | BUG-02 düzeltildi; release derleme, aynı proje ve ölçüm |
| PRF-04 | Performans | 10.000 görev: kaydet, aç, dışa aktar | Çökmeden tamamlanır | Tamamlandı; düzenleme 2,3 sn (önce 12), özet silme 2,0 sn (önce 28) | PASS | - | X-BIG, debug derleme |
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
| SEC-R06 | Güvenlik regresyonu | SEC-10 yedek şifreleme varsayılanı | Seçili gelir | Seçili | PASS | - | F-14: varsayılan ayarla şifreli yedek alındı |
| SEC-R07 | Güvenlik regresyonu | SEC-14 yarım PNG | Reddedilir | Geçti | PASS | - | LetterheadTests |
| SEC-R08 | Güvenlik regresyonu | SEC-15 yedek güncelleme denetimini kapatacaksa uyarı | Uyarı görünür | Ekranda denenmedi | NOT TESTED | - | Kodda koşul var, otomatik test yok |
| SEC-R09 | Güvenlik regresyonu | SEC-02, SEC-16 hardened runtime ve kitaplık yolu | Açık; yalnızca sistem yolu | Açık; yalnızca `/usr/lib/swift` | PASS | - | `codesign`, `otool` |
| STB-01 | Kararlılık | Çalışma sırasında AppKit uyarısı | Uyarı yok | Uyarı çıkmıyor; sonradan dolan ve içeriği değişen listelerle denendi | PASS | - | BUG-10 düzeltildi; canlı günlükler |
| ACC-01 | Kararlılık | VoiceOver ve yalnızca klavyeyle gezinme | Bütün düğmeler okunur | Ekran okuyucuyla denenmedi | NOT TESTED | - | Düğme etiketleri AUT paketinde denetleniyor |

## 5. Eksik testler

**Engellenen**
- Gerçek `.mpp` dosyası: dönüştürücü yayındaki pakette yok.
- PKG ile kurulum: yönetici parolası gerekiyor.

**Yapılmayan**
- Başka bir Mac (yedek taşıma aynı Mac'te, ayrı ev klasörüyle denendi), macOS 14 ve 15, ikinci ekran
- Fiziksel klavye ve fare, VoiceOver, kâğıda yazdırma
- Gerçek e-posta uygulamasıyla gönderim
- Güncelleme sonrası otomatik yeniden açılma
- Saatlerce açık kalınca bellek kullanımı; release derlemede 10.000 görev
- Lint; yedeğin güncelleme denetimini kapatma uyarısı

## 6. Kalan güvenlik ve QA bulguları

Güvenlik bulgularının ayrıntısı `SECURITY_AUDIT.md` içinde. 18 bulgunun 10'u kapalı, 4'ü kısmen kapalı, 4'ü açık. Son tur SEC-13'ü kapattı; kalanların hepsi hesap, anahtar, GitHub ayarı ya da ayrı bir mimari karar gerektiriyor.

| Konu | Bulgular | Önem | Yayına etkisi |
|---|---|---|---|
| Yayıncı kimliği: Developer ID, notarization, güncelleme anahtarı | BUG-09, SEC-01, SEC-02 | P1 / High | **Koşul.** Giderilmeli ya da risk kabul edilmeli. İndirenler Gatekeeper engeliyle karşılaşır; güncellemede yayıncı imzası denetlenmez, yalnızca HTTPS ve SHA-256 var |
| Kurulan uygulamanın kullanıcıya ait olması | SEC-12 | Açık | Engel değil; çözümü Developer ID'ye bağlı |
| App Sandbox yok | SEC-06 | Açık | Engel değil; ayrı mimari çalışma |
| GitHub deposunun yayın korumaları | SEC-11 | Kısmen | Engel değil, ama SEC-01 açıkken güncellemelerin güveni bu hesaba dayanıyor: 2FA ve dal koruması önerilir |
| MPP dönüştürücüsü | SEC-08, OUT-09 | Kısmen | Engel değil; dönüştürücü pakette yok. Eklenmeden önce derlenip denenmeli |
| Geçmişte kişisel e-posta; kopyalanan görevde maliyet bilgisi | SEC-17, SEC-18 | Açık | Engel değil; ilki kullanıcının Git ayarı, ikincisi kabul edilen davranış |

## 7. Karar

**CONDITIONAL GO**

Kodda bilinen P0 ya da P2 hata kalmadı. Geniş dağıtım için tek koşul imza konusu. 1.3.0 kullananlar güncelleyene kadar `.mproj` dosyalarını elle kopyalayarak yedek almalıdır.
