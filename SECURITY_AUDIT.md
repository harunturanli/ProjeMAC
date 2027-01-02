# ProjeMAC Güvenlik Denetimi

| | |
|---|---|
| Tarih | 2 Ocak 2027 |
| İncelenen sürüm | Yerel `main`, commit `4a6ed7a` (yayındaki v1.2.2'den sonraki, yayınlanmamış geliştirmeler dahil) |
| Yöntem | Kaynak kod incelemesi, yalıtılmış kopyada derleme ve test, kavram kanıtı testleri, imza ve paket incelemesi, açık güvenlik duyurusu sorgusu |
| Kaynak kodda değişiklik | Denetimde yok; düzeltmeler sonradan `efc78c0` – `3226204` commit'leriyle yapıldı |

## Düzeltme durumu (2 Ocak 2027)

Aşağıdaki bölümlerdeki kanıtlar, denetimin yapıldığı `4a6ed7a` sürümüne aittir. Güncel durum her bulgunun "Durum" satırındadır.

| Önem | Fixed | Partially Fixed | Open | Not Applicable |
|---|:-:|:-:|:-:|:-:|
| Critical | 0 | 0 | 0 | 0 |
| High | 0 | 2 | 0 | 0 |
| Medium | 4 | 0 | 1 | 0 |
| Low | 4 | 2 | 1 | 0 |
| Informational | 2 | 0 | 2 | 0 |
| **Toplam** | **10** | **4** | **4** | **0** |

BLK-01, BLK-02 ve BLK-03: **Fixed** (`efc78c0`; yarım PNG `0533478`).

**Yayın kararı: henüz uygun değil.** SEC-01 ve SEC-02, güncelleme anahtarı ve Developer ID oluşturulana kadar engel olmayı sürdürüyor.

Doğrulama: 260 testin tamamı geçti. Kurulum paketi ve DMG üretildi, imza bütünlüğü ve kitaplık yolları denetlendi; paket kurulmadı, üretilen uygulama açılmadı ve arayüz elle denenmedi.

## 1. Yönetici özeti (denetim anı)

**Karar: bu haliyle yayına uygun değil.**

Uygulamanın tasarımı gizlilik açısından iyi: veriler yerelde kalıyor, telemetri yok, kaynakta gizli anahtar bulunmadı, ağ trafiği HTTPS ve yalnızca GitHub'a gidiyor. Kritik bulgu yok. Yayını engelleyen konular şunlar:

1. **Kod derlenmiyor.** `4a6ed7a` iki derleme hatası içeriyor; kurulum paketi betiği de bu Mac'te yarıda kesiliyor (bölüm 3).
2. **Yayıncının kimliği doğrulanamıyor.** Uygulama Developer ID ile imzalı değil ve notarize edilmiyor. Güncelleyici de imza sahibini denetlemiyor; tüm güven tek bir GitHub hesabına dayanıyor (SEC-01, SEC-02).
3. **Hazırlanmış bir dosya uygulamayı çökertebiliyor** (SEC-03).

### Bulgu sayıları

| Critical | High | Medium | Low | Informational | Toplam |
|:-:|:-:|:-:|:-:|:-:|:-:|
| 0 | 2 | 5 | 7 | 4 | **18** |

Derleme ve paketleme engelleri güvenlik bulgusu sayılmadı; ayrıca listelendi.

### Doğrulama durumlarının anlamı

- **Doğrulandı:** Yalıtılmış testle ya da üretilen dosya üzerinde görüldü.
- **Kısmen doğrulandı:** Temel davranış görüldü, en kötü sonucu denenmedi.
- **Kod incelemesi:** Kaynakta açıkça görülüyor, çalıştırılarak denenmedi.

## 2. Mimari ve güven sınırları

Tek süreçli, yerel bir SwiftUI/AppKit uygulaması. Her proje bir SQLite dosyası (`.mproj`). Dosya açılınca geçici klasöre kopyalanıyor, kopya üzerinde çalışılıyor.

| Sınır | Güvenilmeyen girdi | Denetim |
|---|---|---|
| Dosya → uygulama | `.mproj`, MSPDI XML, CSV, yedek, logo | Biçim denetimi var; sayısal sınırlar eksik (SEC-03, SEC-04) |
| Ağ → uygulama | GitHub sürüm bilgisi, DMG, tatil verisi | HTTPS, adres izin listesi, SHA-256; yayıncı imzası yok (SEC-01) |
| Uygulama → alt süreç | `hdiutil`, `ditto`, `codesign`, `sh`, isteğe bağlı `mpxj-bridge` | Sabit yollar, ayrı parametreler; kabuk metnine veri eklenmiyor |
| Uygulama → dışa aktarılan dosya | Görev adları | XML ve XLSX'te kaçış var, CSV'de formül koruması yok (SEC-07) |
| Kurulum paketi → sistem | Root yetkili `postinstall` | Kısa, sabit yollu; sahiplik devri (SEC-12) |

## 3. Yayın engelleri (güvenlik dışı)

| ID | Engel | Kanıt | Öneri | Durum |
|---|---|---|---|---|
| BLK-01 | Uygulama derlenmiyor | GRDB'de bulunmayan `primaryResultCode` kullanılıyor (`Core/Localization/UserMessage.swift:51`, `Core/Backup/BackupArchive.swift:294`); `Core/IO/ExcelExport.swift:246`'da `withUnsafeBytes` belirsiz. Testlerde ayrıca `Tests/RegionTests.swift:75` derlenmiyor | `resultCode` kullanmak, `Swift.withUnsafeBytes` yazmak, test satırında `try` ifadesini dışarı almak | Doğrulandı; kopyada bu düzeltmelerle derlendi |
| BLK-02 | Kurulum paketi betiği duruyor | `Tools/installer/build_installer.sh`: `BundleIsRelocatable` anahtarı `pkgbuild --analyze` çıktısında yok, `PlistBuddy Set` hata veriyor | Anahtar yoksa `Add` ile eklemek | Doğrulandı (macOS 27.3) |
| BLK-03 | 249 testten ikisi başarısız | Çevrilmemiş metin taraması `CountryList.swift:21`'deki tek harfe takılıyor; yarım PNG reddedilmiyor (SEC-14) | Harfi izin listesine almak; SEC-14'ü düzeltmek | Doğrulandı |

## 4. Bulgular

### SEC-01 — Güncelleyici yayıncının kimliğini doğrulamıyor
- **Durum:** Partially Fixed. `e1d82d6`. Güncelleyici, uygulamada açık anahtar varsa Ed25519 imzasını, uygulama Developer ID ile imzalıysa aynı Team ID'yi zorunlu tutuyor; uymayan paket kurulmuyor. **Anahtar ve sertifika oluşturulana kadar bu denetimler devrede değil**, eski davranış sürüyor (bölüm 9).
- **Önem:** High
- **Bileşen:** Güncelleme; `Core/Update/UpdateInstaller.swift:53`, `Core/Update/AppRelease.swift`, `Sources/ProjeMAC/App/AppUpdater.swift`
- **Kanıt:** SHA-256 değeri ve dosya aynı kaynaktan, GitHub sürüm yanıtından geliyor. `codesign --verify --deep --strict` yalnızca dosyanın bozulmadığına bakıyor; imza sahibi için koşul (`-R` ya da Team ID) yok. Ad-hoc imzalı sahte bir uygulama paketi, mevcut güncelleme testinde doğrulamadan geçip kuruluyor. Kodda Gatekeeper değerlendirmesi de yok.
- **Olası etki:** GitHub hesabını ya da sürüm yükleme yetkisini ele geçiren biri, güncellemeyi onaylayan kullanıcılarda kod çalıştırabilir.
- **Öneri:** Developer ID'ye geçince imzayı sabit Team ID koşuluyla doğrulamak. Ek olarak güncelleme bilgisini, açık anahtarı uygulamada duran ayrı bir Ed25519 anahtarıyla imzalamak; özel anahtarı GitHub dışında tutmak. İlk geçiş sürümünü ayrıca planlamak.
- **Doğrulama:** Doğrulandı

### SEC-02 — Developer ID imzası, notarization ve hardened runtime yok
- **Durum:** Partially Fixed. `e1d82d6`. Hardened runtime açıldı, üretilen pakette doğrulandı. `RELEASE=1` kimlik, notarization profili ya da güncelleme anahtarı eksikse duruyor. Developer ID imzası ve notarization hâlâ yok.
- **Önem:** High
- **Bileşen:** Dağıtım; `build_app.sh`, `Tools/installer/build_installer.sh`
- **Kanıt:** Hem mevcut 1.2.2 derlemesi hem yeni derleme `flags=0x2(adhoc)`, `TeamIdentifier=not set`; `spctl` mevcut uygulamayı ve deneme paketini reddediyor. Yereldeki DMG imzasız. Bu Mac'te kod imzalama kimliği yok. Betikler kimlik verilirse doğru yolu izliyor, verilmezse yalnızca uyarıyor.
- **Olası etki:** Kullanıcı Gatekeeper'ı aşmaya alışıyor ve sahte bir kopyayı ayırt edemiyor. Hardened runtime olmadığı için aynı kullanıcıyla çalışan zararlı yazılım sürece kitaplık yükletebilir.
- **Öneri:** Apple Developer hesabıyla uygulamayı, DMG'yi ve PKG'yi imzalayıp notarize etmek. Yayın modunda kimlik yoksa betiği durdurmak.
- **Doğrulama:** Doğrulandı

### SEC-03 — Aşırı sayısal değerler uygulamayı çökertiyor
- **Durum:** Fixed. `0533478`. XML sayıları sınırlandı; aralık dışı değer içeren proje dosyaları açıklayıcı bir hatayla reddediliyor.
- **Önem:** Medium
- **Bileşen:** İçe aktarma ve dosya açma; `Core/IO/MSPDIXMLImporter.swift:150,206,235`, `Core/Models/Project.swift:26`, çizelge motoru
- **Kanıt:** Ayrı süreçte çalışan dört test `SIGTRAP` ile sonlandı: XML'de en küçük 64 bit `OutlineLevel`; XML'de en büyük 64 bit `MinutesPerDay`; `.mproj` içinde `hours_per_day = 1e300`; `.mproj` içinde en büyük 64 bit tarih. Aynı düzendeki sınır içi iki karşılaştırma testi (9999 yılı, çok büyük süre) çökmedi.
- **Olası etki:** Başkasından alınan dosya uygulamayı kapatır; açık projelerdeki son değişiklikler kaybolabilir. Swift taşmada süreci durdurduğu için kod çalıştırma belirtisi yok.
- **Öneri:** İçe aktarma ve veritabanı okuma sınırında tarih, süre, saat, seviye ve birimleri tek bir doğrulama katmanından geçirmek; aralık dışını anlaşılır hatayla reddetmek. `Double`→`Int` için `Int(exactly:)` ya da sınırlama kullanmak.
- **Doğrulama:** Doğrulandı (çekirdek kodda; pencere üzerinden denenmedi)

### SEC-04 — Sınırsız görev seviyesi belleği tüketebilir
- **Durum:** Fixed. `0533478`. İçe aktarmada seviye en çok 100; daha derin görevler son seviyeye alınıyor.
- **Önem:** Medium
- **Bileşen:** `Core/IO/MSPDIXMLImporter.swift:235`, `Core/Engine/SummaryRollupEngine.swift:87`
- **Kanıt:** Seviye sınırlanmıyor. Tek görevde 4.000.000 seviyesi kabul edildi; 8 MB'lık WBS kodu üretti ve 0,47 sn sürdü. 200 bin, 1 milyon ve 4 milyon ölçümlerinde artış doğrusal.
- **Olası etki:** Birkaç yüz baytlık bir XML, çok büyük bir seviye ile uygulamayı kilitleyebilir ya da belleği doldurabilir.
- **Öneri:** Seviyeyi gerçekçi bir değerle (örneğin 100) sınırlamak ve her görevi öncekinden en fazla bir seviye derine almak.
- **Doğrulama:** Kısmen doğrulandı (bellek tükenmesi bilerek denenmedi)

### SEC-05 — Projelerin açık metin geçici kopyaları silinmiyor
- **Durum:** Fixed. `ca573aa`. Klasör 0700, dosya 0600; proje kapanınca, çıkışta ve çökmeden sonraki açılışta siliniyor. Eski sürümlerin bıraktığı klasörler, başka bir kopya kullanıyor olabileceği için kendiliğinden silinmiyor (bölüm 9).
- **Önem:** Medium
- **Bileşen:** `Sources/ProjeMAC/App/ProjectDocument.swift:24,64`
- **Kanıt:** Belge bellekten bırakıldıktan sonra `project.mproj` kopyası duruyor (test edildi, dosya izni 644). Kodda silme yok. Bu Mac'in geçici klasöründe 7.774 `ProjeMAC-*` girdisi sayıldı; klasörlerin toplamı yaklaşık 958 MB. Önemli bir bölümü test çalıştırmalarından gelebilir; içerikleri açılmadı.
- **Olası etki:** Kullanıcı projeyi silse ya da şifreli bir yere taşısa bile maliyet, kaynak ve müşteri bilgileri diskte kalır. Üst klasör yalnızca kullanıcıya açık (700) ve bu Mac'te FileVault etkin; bu, riski azaltıyor.
- **Öneri:** Belge kapanınca klasörü silmek, açılışta başka süreç tarafından kullanılmayan eski kopyaları temizlemek, klasörü 700 ve dosyayı 600 izniyle oluşturmak.
- **Doğrulama:** Doğrulandı

### SEC-06 — App Sandbox kullanılmıyor
- **Durum:** Open. Sandbox; dosya erişimi, güncelleyici ve dönüştürücünün yeniden tasarlanmasını gerektiriyor. Ayrı bir mimari çalışma.
- **Önem:** Medium
- **Bileşen:** `build_app.sh`; entitlements dosyası yok
- **Kanıt:** Derlenen uygulamada hiçbir entitlement yok.
- **Olası etki:** Dosya ayrıştırmada bulunacak bir açık, macOS'in ayrıca koruduğu konumlar dışında kullanıcının bütün dosyalarına erişebilir.
- **Öneri:** Sandbox'ı `user-selected.read-write` ve `network.client` izinleriyle denemek. Uygulamanın kendini değiştirmesi ve Mac genelinde proje araması yeniden tasarlanmalı. Kısa vadede hardened runtime'ı istisnasız açmak.
- **Doğrulama:** Doğrulandı

### SEC-07 — CSV çıktısında formül enjeksiyonu
- **Durum:** Fixed. `ca573aa`. Formül gibi başlayan ad ve WBS hücreleri kesme işaretiyle yazılıyor; içe aktarınca aynen geri geliyor.
- **Önem:** Medium
- **Bileşen:** `Core/IO/SpreadsheetIO.swift:286`; müşteri CSV'si de aynı kodu kullanıyor
- **Kanıt:** Adı `=1+1` olan görev, hem iç hem müşteri CSV'sinde hücrenin başında `=` ile yazıldı.
- **Olası etki:** Dışarıdan içe aktarılan bir görev adı, CSV'yi Excel'de açan kişide formül olarak çalışabilir; bağlantı ya da veri sızdırma denemesine yol açabilir. XLSX çıktısı metin hücresi kullandığı için etkilenmiyor.
- **Öneri:** `=`, `+`, `-`, `@`, sekme ve satır başı ile başlayan metin hücrelerinin önüne `'` koymak, içe aktarırken geri almak. Tek başına `\r` içeren hücreleri de tırnaklamak.
- **Doğrulama:** Doğrulandı (çıktıda; Excel'de açılmadı)

### SEC-08 — MPP dönüştürücüsünün bağımlılığında bilinen açıklar
- **Durum:** Partially Fixed. `3226204`. MPXJ 16.12.2 (OSV'de duyuru yok), yalnızca MPP okuyucusu, süre ve çıktı sınırı. Gradle bu Mac'te olmadığı için dönüştürücü **derlenmedi**; bağımlılık doğrulama dosyası da eklenmedi.
- **Önem:** Low (bileşen uygulamayla dağıtılmıyor)
- **Bileşen:** `Tools/mpxj-bridge/build.gradle.kts` (MPXJ 13.2.0)
- **Kanıt:** OSV üç duyuru veriyor: [CVE-2026-61570](https://osv.dev/vulnerability/GHSA-5vvx-3h34-f3gj) (XXE, yüksek; 16.4.1'de düzeltilmiş), [CVE-2026-65829](https://osv.dev/vulnerability/GHSA-7952-gx68-cjqr) (dizin aşımı; 16.5.0), [CVE-2024-49771](https://osv.dev/vulnerability/GHSA-j945-c44v-97g6) (dizin aşımı; 13.5.1). Derlenen pakette `Helpers` klasörü boş.
- **Olası etki:** Dönüştürücü bir gün eklenirse, `UniversalProjectReader` her biçimi kabul ettiği için hazırlanmış dosya okuma ya da yazma açığı doğurabilir.
- **Öneri:** Kullanılmıyorsa kaldırmak. Kullanılacaksa en az 16.5.0'a geçmek, yalnızca MPP okuyucusunu kullanmak, süre ve çıktı sınırı koymak, bağımlılık doğrulamasını açmak.
- **Doğrulama:** Sürüm eşleşmesi doğrulandı; açıklar denenmedi

### SEC-09 — Proje dosyasındaki yabancı SQL tetikleyicileri çalışıyor
- **Durum:** Fixed. `0533478`. Tetikleyici, görünüm ve sanal tablo içeren dosyalar açılmıyor; `trusted_schema` kapalı. SQLite savunma kipi ayrıca açılmadı.
- **Önem:** Low
- **Bileşen:** `Core/Database/DatabaseManager.swift`
- **Kanıt:** Test dosyasına eklenen tetikleyici, görev kaydedilirken çalıştı ve proje adını değiştirdi. Dosya şeması denetlenmiyor; `trusted_schema` ve savunma kipi ayarlanmıyor.
- **Olası etki:** Hazırlanmış bir dosya, kullanıcı düzenlerken kendi verisini gizlice değiştirebilir. Etkinin dosya dışına çıktığına dair bulgu yok.
- **Öneri:** Açarken beklenmeyen tetikleyici ve görünümleri reddetmek, `PRAGMA trusted_schema=OFF` kullanmak, SQLite savunma kipini açmak.
- **Doğrulama:** Doğrulandı

### SEC-10 — Yedekler varsayılan olarak, güvenlik kopyaları her zaman şifresiz
- **Durum:** Fixed. `3226204`. Şifreleme seçili geliyor, şifresiz seçimde uyarı var. Şifreli yedek geri yüklenirken güvenlik yedeği aynı parolayla şifreleniyor; şifresizde bunun şifrelenmediği ekranda yazıyor. Son beş kopya kuralı değişmedi. Arayüz elle denenmedi.
- **Önem:** Low
- **Bileşen:** `Sources/ProjeMAC/Features/Backup/BackupData.swift` (`makeSafetyCopy`), `BackupWindow.swift`
- **Kanıt:** Şifreleme seçeneği kapalı başlıyor. Geri yükleme öncesi alınan kopya parolasız üretiliyor; son beşi saklanıyor. Yedek listesi projelerin klasör yollarını da içeriyor.
- **Olası etki:** Yedek dosyasını ele geçiren herkes bütün projeleri okuyabilir. Şifreli yedek kullanan biri, şifresiz kopya kaldığını fark etmeyebilir.
- **Öneri:** Şifrelemeyi önermek, şifresiz seçimde kısa bir uyarı göstermek, güvenlik kopyalarını süreyle silmek ya da Keychain'deki bir anahtarla şifrelemek.
- **Doğrulama:** Kod incelemesi

### SEC-11 — GitHub deposunda yayın korumaları eksik
- **Durum:** Partially Fixed. `3226204`. `SECURITY.md` eklendi. Dal koruması, değiştirilemez sürümler, imzalı commit ve 2FA GitHub ayarı gerektiriyor; otomatik test eklenmedi.
- **Önem:** Low (SEC-01 ile birlikte etkisi artar)
- **Bileşen:** Herkese açık depo ve sürümler
- **Kanıt:** Açık API: `main` korumasız, son yayımlanan commit imzasız, v1.2.2 sürümü değiştirilebilir. Depoda `SECURITY.md` ve otomatik denetim yok.
- **Olası etki:** Ele geçirilen bir erişim, yayındaki dosyayı ve `main` dalından okunan tatil verisini sessizce değiştirebilir.
- **Öneri:** Dal koruması, değiştirilemez sürümler, commit imzası, donanım anahtarlı 2FA, güvenlik bildirimi adresi ve derleme/test otomasyonu.
- **Doğrulama:** Doğrulandı (hesabın 2FA durumu görülemez)

### SEC-12 — Kurulum sonrası uygulama kullanıcıya ait oluyor
- **Durum:** Open. Yetkili ve imza doğrulayan bir güncelleyici gerektiriyor; Developer ID'ye bağlı.
- **Önem:** Low
- **Bileşen:** `Tools/installer/scripts/postinstall`
- **Kanıt:** Root yetkili betik uygulamanın sahipliğini oturumdaki yöneticiye veriyor. Bunu uygulama içi güncelleme gerektiriyor ve elle sürüklemekle aynı sonucu veriyor.
- **Olası etki:** Aynı kullanıcıyla çalışan zararlı yazılım uygulamayı parola sorulmadan değiştirebilir.
- **Öneri:** Developer ID sonrası, açılışta kendi imzasını denetlemek; uzun vadede yetkili ve imza doğrulayan bir güncelleyici kullanmak.
- **Doğrulama:** Kod incelemesi (paket kurulmadı)

### SEC-13 — İçe aktarılan dosyalarda boyut sınırı yok
- **Durum:** Fixed. `0533478`, `3226204`, `3c356cf`. Dosya boyutu ve yıl sınırları eklendi; tatil verisi önce diske iniyor. XML ve CSV arka planda okunup ayrıştırılıyor. Okunan görevlerin projeye eklenmesi pencerede yapılıyor; çok büyük dosyada bu adım kısa bir bekleme yaratabilir (ölçülmedi).
- **Önem:** Low
- **Bileşen:** `ProjectViewModel.swift` içe aktarma işlevleri, `ProjectDocument.swift`, `HolidayStore.swift`, `HolidayCatalog.swift`
- **Kanıt:** XML, CSV, `.mproj` ve yedek tümüyle belleğe okunuyor; XML ve CSV ana iş parçacığında işleniyor. Tatil verisinde 20 MB sınırı indirme bittikten sonra uygulanıyor; `lastYear` için 900 milyar değeri kabul edildi.
- **Olası etki:** Çok büyük dosya uygulamayı dondurabilir.
- **Öneri:** Okumadan önce boyut denetimi, kayıt sayısı sınırı, arka planda ayrıştırma; yılları 1900–2200 ile sınırlamak.
- **Doğrulama:** Yıl aralığı doğrulandı; diğerleri kod incelemesi

### SEC-14 — Yarım PNG logo kabul ediliyor
- **Durum:** Fixed. `0533478`. Görsel tam çözülüyor; yarım PNG, JPEG, TIFF, GIF ve HEIC reddediliyor. Yarım BMP sistemce ayırt edilemiyor.
- **Önem:** Low
- **Bileşen:** `Core/IO/Letterhead.swift` (`LogoImage.checked`)
- **Kanıt:** Yarısı kesilmiş PNG kabul edildi; metin ve boş dosya reddedildi. Mevcut bir test de bu nedenle başarısız.
- **Olası etki:** Bozuk logo müşteri çıktısına girebilir. Görsel yeniden kodlandığı için ham dosya saklanmıyor.
- **Öneri:** Durumu, görsel tam çözüldükten sonra denetlemek ya da PNG sonlandırıcısını aramak.
- **Doğrulama:** Doğrulandı

### SEC-15 — Yedek, güncelleme denetimini kapatabilir
- **Durum:** Fixed. `3226204`. Yedek denetimi kapatacaksa geri yükleme ekranı uyarıyor. Arayüz elle denenmedi.
- **Önem:** Informational
- **Bileşen:** `BackupData.apply`
- **Kanıt:** Varsayılan olarak açık olan "Ayarları da geri yükle", yedekteki güncelleme tercihini uyguluyor. Ekranda tercih adıyla belirtiliyor, değeri gösterilmiyor.
- **Olası etki:** Başkasından alınan yedek güvenlik güncellemelerini durdurabilir.
- **Öneri:** Denetimi kapatacaksa bunu açıkça göstermek.
- **Doğrulama:** Kod incelemesi

### SEC-16 — Derleyici klasörü kitaplık arama yolunda
- **Durum:** Fixed. `e1d82d6`. Üretilen pakette yalnızca `/usr/lib/swift` kaldı.
- **Önem:** Informational
- **Bileşen:** Derlenen uygulama
- **Kanıt:** `LC_RPATH` içinde Xcode araç zinciri klasörü ve `@loader_path` var.
- **Olası etki:** Yazma yetkisi gerektirdiği için tek başına açık değil; kitaplık doğrulaması olmadığında gereksiz bir yüzey.
- **Öneri:** Paketlerken Xcode yolunu `install_name_tool -delete_rpath` ile kaldırmak, hardened runtime kullanmak.
- **Doğrulama:** Doğrulandı

### SEC-17 — Commit geçmişinde kişisel e-posta
- **Durum:** Open. Git e-posta ayarı kullanıcıya ait; geçmiş değiştirilmedi. Bu düzeltmelerin commit'leri de aynı adresi taşıyor.
- **Önem:** Informational
- **Bileşen:** Git geçmişi
- **Kanıt:** Bütün commit'ler aynı kişisel adresi taşıyor (burada yazılmadı); depo herkese açık.
- **Olası etki:** İstenmeyen e-posta ve hedefli oltalama.
- **Öneri:** Yeni commit'lerde GitHub'ın `noreply` adresini kullanmak. Geçmişi yeniden yazmak gerekmez.
- **Doğrulama:** Doğrulandı

### SEC-18 — Kopyalanan görevler maliyet ve kaynak bilgisini de taşıyor
- **Durum:** Open. Kabul edilen davranış: gizli işaretleme düz metin kopyalamayı da etkilerdi.
- **Önem:** Informational
- **Bileşen:** `ProjectViewModel+Clipboard.swift`
- **Kanıt:** Özel pano türü görevlerin tamamını ve kaynak ücretlerini JSON olarak içeriyor; düz metin yalnızca görünen sütunları içeriyor.
- **Olası etki:** Pano geçmişi tutan uygulamalar bu veriyi saklayabilir.
- **Öneri:** Özel türü `org.nspasteboard.ConcealedType` ile işaretlemeyi değerlendirmek ya da belgelemek.
- **Doğrulama:** Kod incelemesi

## 5. Kapsam sonuçları

| # | Alan | Sonuç |
|---|---|---|
| 1 | Mimari ve güven sınırları | Bölüm 2 |
| 2 | Sandbox ve entitlements | SEC-06 |
| 3 | İmza, Gatekeeper, notarization | SEC-02 |
| 4 | Dosya sistemi ve izinler | SEC-05, SEC-12. Geri yükleme adları klasör dışına çıkamıyor ve var olan dosyayı değiştirmiyor |
| 5 | Yerel veritabanı | SEC-03, SEC-09. SQL parametreli; dosyalar şifresiz, koruma FileVault'a dayanıyor |
| 6 | Hassas veri ve Keychain | Saklanan parola ya da anahtar yok; Keychain gerekmiyor. SEC-05, SEC-10 |
| 7 | Günlük ve hata gizliliği | İyi: ayrıntılar `.private`, ekranda teknik metin yok |
| 8 | Girdi doğrulama | SEC-03, SEC-04, SEC-13, SEC-14. Dış XML varlığı okunmadı, varlık çoğaltma saldırısı 0,01 saniyeden kısa sürede reddedildi |
| 9 | İçe/dışa aktarma, yedek | SEC-07, SEC-10, SEC-15. Parolalı yedek AES-256-GCM ve 600.000 turlu PBKDF2 kullanıyor |
| 10 | Güncelleme | SEC-01. Sürüm düşürme engelli, indirme ve kurulum ayrı onaylı |
| 11 | Bağımlılıklar | GRDB 7.12.1 ve `holidays` 0.111 için OSV'de duyuru yok. SEC-08 |
| 12 | Ağ ve TLS | Yalnızca HTTPS, ATS istisnası yok, yönlendirmeler GitHub ile sınırlı, çerez ve önbellek yok |
| 13 | IPC ve native bridge | XPC, URL şeması, AppleScript ya da web görünümü yok. Alt süreç parametreleri güvenli |
| 14 | Gizli anahtarlar | Kaynakta ve git geçmişinde desen taramasıyla bulunmadı |
| 15 | Kurulum paketi | BLK-02, SEC-02, SEC-12 |
| 16 | Gizlilik ve telemetri | Telemetri yok. Açılıştaki güncelleme denetimi GitHub'a IP adresi ve `ProjeMAC` adını gösterir; kapatılabilir |

## 6. Test kapsamı

- Depo yalıtılmış bir klasöre kopyalandı. Derlenebilmesi için BLK-01 düzeltmeleri **yalnızca kopyada** yapıldı; sonuçlar bu kopyaya aittir.
- Mevcut testler: 249 testten 247'si geçti, 2'si başarısız (BLK-03).
- Denetim için yazılan 14 kavram kanıtı testi yapay verilerle çalıştırıldı; depoya eklenmedi.
- Yayın derlemesi üretildi; imza, entitlement, kitaplık ve gömülü yol denetimi yapıldı. Gömülü kullanıcı klasörü yolu bulunmadı.
- Paket bileşeni üretildi ve incelendi, kurulmadı.
- GitHub ve OSV'nin yalnızca herkese açık bilgileri okundu.

## 7. Gerçekleştirilemeyen kontroller

- **Notarization ve Developer ID:** Kimlik bulunmadığı için denenemedi.
- **Yayındaki v1.2.2 DMG'si:** İndirilmedi. Yereldeki DMG'nin özeti yayındakinden farklı; SEC-02 yereldeki 1.2.2 uygulamasına dayanıyor.
- **Tam kurulum paketi:** BLK-02 nedeniyle üretilemedi; kurulum ve `postinstall` çalıştırılmadı.
- **Canlı güncelleme ve ağda araya girme testi:** Üretime dokunmamak için yapılmadı; TLS değerlendirmesi kod ve yapılandırmaya dayanıyor.
- **Pencere üzerinden elle test:** Yapılmadı.
- **Kapsamlı fuzzing ve bellek denetleyicisi:** Yapılmadı; yalnızca hedefli sınır değerleri denendi.
- **GitHub hesap ayarları** (2FA, erişim anahtarları): Dışarıdan görülemez.
- **Java dönüştürücüsü:** Derlenmedi.

## 8. Yayın uygunluğu ve düzeltme sırası (denetim anı)

**Yayına uygun değil.**

| Sıra | Yapılacak | Ne zaman |
|---|---|---|
| 1 | BLK-01, BLK-02, BLK-03 | Yayından önce, zorunlu |
| 2 | SEC-03, SEC-04, SEC-05, SEC-07 | Yayından önce |
| 3 | SEC-02, ardından SEC-01 | Yayından önce. Yapılamazsa riskin yazılı kabulü ve kullanıcıya açık bilgi gerekir |
| 4 | SEC-11, SEC-09, SEC-10, SEC-13, SEC-14 | Sonraki sürüm |
| 5 | SEC-06, SEC-12 | Planlı mimari çalışma |
| 6 | SEC-08 | MPP dönüştürücüsü eklenmeden önce |
| 7 | SEC-15 – SEC-18 | Uygun zamanda |

Düzeltmelerden sonra testler yeniden çalıştırılmalı, kavram kanıtları kalıcı teste dönüştürülmeli ve imzalı paket temiz bir Mac'te denenmelidir.

## 9. Elle yapılması gerekenler

1. **Güncelleme anahtarı (SEC-01):** `swift Tools/installer/update_key.swift create` komutunu bir kez çalıştırın ve oluşan `update_public_key.txt` dosyasını commit edin. Özel anahtar Keychain'de kalır; yedeğini alın, kaybolursa anahtarlı sürümler yeni güncelleme kabul etmez. Her sürümde `.dmg.sig` dosyasını DMG ile birlikte yükleyin. 1.2.2 ve öncesi anahtarı bilmediği için ilk geçiş güncellemesini imza denetimi olmadan kurar.
2. **Apple Developer hesabı (SEC-02, SEC-12):** Developer ID Application ve Installer sertifikaları ile notarization profili. Ardından paketi `RELEASE=1` ile üretin ve temiz bir Mac'te deneyin.
3. **GitHub ayarları (SEC-11):** `main` için dal koruması, değiştirilemez sürümler, 2FA ve imzalı commit.
4. **Git e-postası (SEC-17):** Yeni commit'ler için GitHub `noreply` adresi.
5. **Eski geçici kopyalar (SEC-05):** Önceki sürümlerden kalan `ProjeMAC-…` klasörleri kullanıcının geçici klasöründe duruyor. İçlerine bakılıp ProjeMAC kapalıyken silinebilir.
6. **MPP dönüştürücüsü (SEC-08):** Kullanılacaksa Gradle ile derleyip denemek ve bağımlılık doğrulamasını açmak.
