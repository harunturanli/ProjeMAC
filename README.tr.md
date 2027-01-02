<div align="center">

[English](README.md) | **Türkçe**

<img src="docs/assets/logo.png" alt="ProjeMAC Logo" width="160" />

# ProjeMAC

**macOS için %100 yerel (zero-cloud / offline-first), ultra hızlı Microsoft Project alternatifi.**

Swift 6 + SwiftUI + AppKit (`NSTableView` & `CoreGraphics`) + SQLite (`GRDB.swift`) ile geliştirilmiştir. Her proje taşınabilir tek bir `.mproj` dosyasında saklanır.

[![macOS](https://img.shields.io/badge/macOS-14.0%2B-000000?logo=apple&logoColor=white)](https://github.com/harunturanli/projemac/releases)
[![Apple Silicon ve Intel](https://img.shields.io/badge/Mac-Apple%20Silicon%20%7C%20Intel-2563eb)](https://github.com/harunturanli/projemac/releases/latest)
[![Sürüm](https://img.shields.io/github/v/release/harunturanli/projemac?label=S%C3%BCr%C3%BCm&color=2563eb)](https://github.com/harunturanli/projemac/releases/latest)
[![Swift](https://img.shields.io/badge/Swift-6.0-F05138?logo=swift&logoColor=white)](https://swift.org)
[![Downloads](https://img.shields.io/github/downloads/harunturanli/projemac/total?color=16a34a&logo=github&label=Downloads)](https://github.com/harunturanli/projemac/releases)
[![Size](https://img.shields.io/badge/DMG-~11%20MB-16a34a)](https://github.com/harunturanli/projemac/releases/latest)
[![License: PolyForm Noncommercial 1.0.0](https://img.shields.io/badge/License-PolyForm%20Noncommercial%201.0.0-blue.svg)](LICENSE)

### [⬇️ ProjeMAC Son Sürümü (.dmg) İndir — Apple Silicon ve Intel](https://github.com/harunturanli/projemac/releases/latest/download/ProjeMAC_aarch64.dmg)

[Sürüm notları](CHANGELOG.md)

</div>

---

## Ürün Tanıtımı

ProjeMAC, proje planlarını Mac'inizde hazırlamak ve izlemek için yerel bir uygulamadır. Görev tablosu, Gantt, kaynaklar, maliyetler, baseline karşılaştırması ve Dashboard aynı projede bir aradadır. Hesap açmanız ya da bir sunucuya bağlanmanız gerekmez; MS Project ile XML üzerinden plan alıp verebilirsiniz.

## Ekran Görüntüleri

<div align="center">
  <img src="docs/assets/screenshot-dashboard.png" alt="ProjeMAC Dashboard" width="880" />
  <p><em>Dashboard — ilerleme, bitiş, maliyet, geciken işler, ilerleme eğrisi ve kilometre taşları tek sayfada (örnek proje)</em></p>
</div>

<div align="center">
  <img src="docs/assets/screenshot-gantt-dark.png" alt="ProjeMAC Dark Mode WBS & Gantt" width="880" />
  <p><em>Karanlık Mod — Görev sekmesi: WBS tablosu, Gantt ve görev paneli (örnek proje)</em></p>
</div>

<div align="center">
  <img src="docs/assets/screenshot-tracking-light.png" alt="ProjeMAC Light Mode Tracking Gantt" width="880" />
  <p><em>Açık Mod — Görünüm sekmesi: Tracking Gantt, gri Baseline çubukları ve gün cinsinden sapmalar; görev paneli kapalı (örnek proje)</em></p>
</div>

<div align="center">
  <img src="docs/assets/screenshot-resources.png" alt="ProjeMAC Kaynak Sayfası" width="880" />
  <p><em>Kaynak Sayfası — satırda düzenleme, aşırı yük ve izin uyarıları (örnek proje)</em></p>
</div>

<div align="center">
  <img src="docs/assets/screenshot-calendar.png" alt="ProjeMAC Çalışma Takvimi" width="620" />
  <p><em>Çalışma Takvimi — gün gün çalışma ve mola saatleri; tatiller ikinci sekmede</em></p>
</div>

<div align="center">
  <img src="docs/assets/screenshot-customer.png" alt="ProjeMAC Müşteri Çıktısı" width="880" />
  <p><em>Müşteri Çıktısı — maliyet içermeyen, logolu ve firma adlı PNG (firma ve müşteri uydurmadır)</em></p>
</div>

<div align="center">
  <img src="docs/assets/screenshot-customer-summary.png" alt="ProjeMAC Müşteri Durum Özeti" width="520" />
  <p><em>Müşteri Durum Özeti — Dashboard'un maliyetsiz, logolu, tek sayfalık hâli (firma ve müşteri uydurmadır)</em></p>
</div>

---

## Temel Özellikler

### ⚡ Yüksek Performanslı CPM Çizelgeleme Motoru (`Actor`)
- **2.000+ görevli projelerde < 60 ms** yeniden hesaplama hızı (Release benchmark: ~58 ms).
- Topolojik sıralama (Kahn) ile **Forward Pass (`ES`, `EF`)** ve **Backward Pass (`LS`, `LF`)**.
- 4 bağımlılık türünün tamamı (**`FS`, `SS`, `FF`, `SF`**) + pozitif **Lag** ve negatif **Lead** desteği; özet görevlere verilen bağlar alt görevlere uygulanır.
- 8 görev kısıtının tamamı (**`ASAP`, `ALAP`, `MSO`, `MFO`, `SNET`, `SNLT`, `FNET`, `FNLT`**) ve Otomatik/Manuel planlama modu.
- **Total Slack**, **Free Slack** ve **Kritik Yol (Critical Path)** otomatik vurgusu.
- **Çakışma Çözücü (Violation Resolver):** Döngüsel bağımlılık (`A → B → C → A`) ve imkânsız kısıt veya son tarih çakışmalarında tek tıkla çözüm önerileri.
- **246 Ülkenin Resmi & Dini Tatilleri (2025–2035):** Ülkeyi arayın, yılları seçin, listeye bakıp istediklerinizi ekleyin. Yarım günler dahildir, var olan kayıtlar korunur; tarihi kesinleşmemiş tatiller eklenmez, hangi yıllarda eksik olduğu gösterilir. Çevrimdışı çalışır.
- **Projeye Özel Bölgesel Biçimler:** Tarih, saat, ayraçlar, para birimi, haftanın ilk günü ve hafta sonu, uygulama dilinden bağımsız olarak seçilen ülkeye uyar; ekranda ve çıktılarda kullanılır. Tutarlar hiçbir zaman çevrilmez.

### 📊 Alışkanlık Koruyan Modern Apple Arayüzü
- **Modern Apple Ribbon:** `.ultraThinMaterial` arka plan, SF Symbols, daraltılabilir *Görev*, *Kaynak*, *Proje*, *Görünüm*, *Biçim* ve *Dashboard* sekmeleri; Komut Paleti'nin yanından seçilebilen **Sistem / Açık / Karanlık** görünüm.
- **Düğme Etiketleri:** Düğmelerin üzerine gelince adı, kısayolu ve ne yaptığı seçilen dilde küçük bir pencerede görünür.
- **Excel Hızında WBS Tablosu (`NSTableView`):** Hücre içi düzenleme, `Tab` / `Shift+Tab` ile anında girintileme/çıkıntılama, otomatik WBS kodlama (`1`, `1.1`, `1.1.1`) ve özet görev yuvarlama.
- **Satır Düzenleme:** Çoklu seçim, projeler arasında kes/kopyala/yapıştır, özet görevleri daraltma, sürükleyerek taşıma, alt görevleriyle çoğaltma, sağ tık menüsü ve Başlangıç/Bitiş hücresine tarih yazma.
- **Çalışma Takvimi:** Gün gün çalışma ve mola saatleri, tatiller, yarım günler, ek çalışma günleri ve ülkelere göre hazır tatiller.
- **Hızlı Süre & Öncül Girişi:** `5g` / `5d`, `4s` / `4h`, `2hf`, `0g` (otomatik Kilometre Taşı) ve `2, 3SS+2g, 4FF-1g` sözdizimi.
- **Uygulama içinden güncelleme:** Yeni sürüm çıkınca haber verir; indirmeden ve kurmadan önce ayrı ayrı onayınızı ister. Bunun için her açılışta GitHub'daki sürüm bilgisine bakar, proje verisi göndermez; ProjeMAC > Ayarlar bölümünden kapatılabilir.
- **Arka Planda Çalışma:** Son pencere kapanınca uygulama menü çubuğunda açık kalır ve proje kaldığı yerden döner.
- **Etkileşimli Gantt & Tracking Gantt:** Çubuk sürükleyerek tarih kaydırma, sağ uçtan süre uzatma/kısaltma, ortogonal bağımlılık okları, bolluk çizgisi, Baseline gri çubuğu ve gecikme sapması (`+1.0g`).
- **Dashboard:** Tamamlanma ve beklenen ilerleme, bitiş, kalan süre, maliyet, geciken ve kritik işler, ilerleme eğrisi, aşamalar, kaynak iş yükü ve dikkat gerektirenler tek sayfada; baseline varsa ona göre karşılaştırır, görevlere tıklayınca Gantt'ta açar.
- **`⌘K` Komut Paleti & `⌘I` Inspector:** Komutlara, görünümlere ve görevlere Spotlight hızında erişim; atomik `⌘Z` / `⌘⇧Z` geri al / yinele.

### 💰 Kaynak Sayfası, Maliyet ve Dosya Uyumluluğu
- **Kaynak Sayfası (Resource Sheet):** Satır üzerinde düzenlenen İşgücü, Malzeme ve Maliyet kaynakları; yüzde veya miktarla çoklu görev ataması, kişisel izin günleri, aşırı yük uyarısı ve tek komutla kaynak dengeleme. Maliyetler özet görevlere otomatik toplanır (işgücü: `Sabit + Çalışma Saati × Ücret + Kullanım Başı`; malzeme ve maliyet kaynakları saatle değil, birimle çarpılır).
- **Proje Ayarları:** Proje adı, başlangıç tarihi ve para birimi (TRY, USD, EUR, GBP); başlangıç değişince otomatik görevler yeniden hesaplanır.
- **Taşınabilir `.mproj` Formatı:** Her proje dosyası kendi başına tam bir SQLite (WAL) veritabanıdır; değişiklikler tek işlemde (transaction) yazılır.
- **Tam Yedek ve Geri Yükleme:** Dosya > Tam Yedek Al; bütün projeleri, logoları ve ayarları denetlenmiş tek bir dosyada toplar, istenirse parola ile şifreler (AES-256). Geri yükleme önce içeriği gösterir, güvenlik yedeği alır ve var olan projeleri değiştirmez. Çevrimdışı çalışır.
- **MS Project XML (`.xml` / MSPDI):** Harici bağımlılık olmadan görev, hiyerarşi, bağımlılık, kısıt, kaynak, atama, proje takvimi ve kişisel izinleri içe ve dışa aktarma (baseline, göreve özel takvimler ve kaynağa özel çalışma saatleri aktarılmaz).
- **MS Project `.mpp` Köprüsü (isteğe bağlı):** `mpxj-bridge` yan servisi uygulamayla birlikte gelmez; `Tools/mpxj-bridge/` kaynağından derleyip `ProjeMAC.app/Contents/Helpers/` içine koymanız gerekir. Alternatif: dosyayı MS Project'te `.xml` olarak kaydedin.
- **Müşteri Çıktısı:** Maliyet, ücret, kaynak, izin, not ve kritik yol içermeyen PDF, PNG, Excel, CSV ve MS Project XML; Proje sekmesindeki ayrı menüden. Dashboard'un maliyetsiz hâli olan tek sayfalık **Durum Özeti** de PDF veya PNG olarak alınabilir. Firmanızın ve müşterinin adı ile logosu PDF, PNG, Excel ve baskıların üstünde görünür; iki logo da proje dosyasında saklanır.
- **Excel (XLSX), CSV (UTF-8 BOM) & Baskıya Hazır PDF / PNG:** Gerçek tarih ve sayılar içeren Excel dosyası, Türkçe Excel uyumlu CSV (sütunlar başlıklarından tanınır; kısıtlar ve manuel planlama dahil), çok sayfalı vektör **PDF** (`A4/A3/Letter`) ve tüm görevleri içeren **PNG** Gantt çıktısı (2x Retina; çok uzun projelerde 1x).

---

## Sistem Gereksinimleri

- macOS 14.0 veya üstü
- Apple Silicon ya da Intel işlemcili Mac; aynı indirme ikisinde de çalışır (1.3.2'den sonraki sürümle)

---

## Kurulum

1. [Releases sayfasından](https://github.com/harunturanli/projemac/releases/latest) **`ProjeMAC_aarch64.dmg`** dosyasını indirin.
2. DMG dosyasını açıp **ProjeMAC** uygulamasını **Applications (Uygulamalar)** klasörüne sürükleyin.
3. İlk açılışta macOS *imzasız geliştirici* uyarısı verirse Terminal'de şu komutu çalıştırabilirsiniz:
   ```bash
   xattr -cr /Applications/ProjeMAC.app
   open /Applications/ProjeMAC.app
   ```

## Kullanım

1. İlk açılışta uygulama dilini seçin.
2. **Görev Ekle** ile başlayın, **Örnek Projeyi Yükle** ile hazır bir projeyi deneyin ya da Proje sekmesinden XML veya CSV dosyası içe aktarın.
3. Süreleri ve öncülleri tabloya yazın; tarihler ve kritik yol kendiliğinden hesaplanır.
4. `⌘S` ile projeyi `.mproj` dosyası olarak kaydedin.

Uygulamayı tamamen kapatmak için `⌘Q` ya da menü çubuğundaki simgeden **Çık** kullanılır.

### Klavye Kısayolları

| Kısayol | İşlev |
| :--- | :--- |
| `⌘K` | Hızlı Komut & Görev Paleti |
| `⌘1` – `⌘4` | Gantt / Tracking Gantt / Kaynak Sayfası / Dashboard |
| `⌘+` / `⌘-` | Zaman Ölçeğini Yakınlaştır / Uzaklaştır |
| `⌘R` | Yeniden Hesapla |
| `⌘,` / `⇧⌘,` | Uygulama Ayarları / Proje Ayarları |
| `⌘P` | Yazdır |
| `⌘I` | Sağ Detay Paneli (Inspector) |
| `Tab` / `⇧Tab` veya `⌘]` / `⌘[` | Görevi Girintile (Indent) / Çıkıntıla (Outdent) |
| `⌘L` | Üstteki Görevle Bağla (FS) |
| `⌘X` / `⌘C` / `⌘V` | Görevleri Kes / Kopyala / Yapıştır |
| `⇧` / `⌘` + tıklama | Birden Çok Görev Seç |
| `⌘D` | Görevi Alt Görevleriyle Çoğalt |
| `⌃⌘↑` / `⌃⌘↓` | Görevi Yukarı / Aşağı Taşı |
| `←` / `→` | Özet Görevi Daralt / Genişlet |
| `⌘Z` / `⌘⇧Z` | Geri Al / Yinele |
| `⌘S` | `.mproj` Projesini Kaydet |
| `Delete` | Seçili Görevi Sil |

---

## Desteklenen Diller

Türkçe, İngilizce, Almanca ve Fransızca. Dil ilk açılışta seçilir, sonra üst şeritteki küre düğmesinden değiştirilebilir. Ekranlar, mesajlar, PDF, PNG, CSV ve Dashboard çıktıları seçilen dilde olur; tarih, sayı, para ve süre birimleri de dile uyar. Projeye yazdığınız adlar ve notlar çevrilmez.

---

## Veri Saklama ve Gizlilik

- Projeler yalnızca sizin seçtiğiniz yerdeki `.mproj` dosyalarında durur. Açık projenin çalışma kopyası macOS'in geçici klasöründe tutulur.
- Dil, görünüm ve firma bilgileri gibi ayarlar bu Mac'teki kullanıcı hesabınızda saklanır.
- Hesap, bulut eşitleme ya da kullanım takibi yoktur.
- Uygulama, yeni sürüm için her açılışta GitHub'a bakar ve proje verisi göndermez. ProjeMAC > Ayarlar bölümünden kapatılabilir. Yeni tatil verisi yalnızca "Verileri Güncelle"ye basınca indirilir.
- **Yardım > Hata Bildir** ve **Öneride Bulun**, e-posta uygulamanızda yalnızca uygulama ve macOS sürümünü içeren bir taslak açar. Göndermek size kalır.

---

## Geliştirme Ortamı

Gereksinimler: **macOS 14.0+**, **Xcode 16+** veya **Swift 6.0+**.

```bash
git clone https://github.com/harunturanli/projemac.git
cd projemac
swift test
chmod +x build_app.sh
./build_app.sh
open dist/ProjeMAC.app
```

| Klasör | İçerik |
| :--- | :--- |
| `Core/` | Çizelgeleme, veri, dosya aktarma ve çeviriler |
| `Sources/ProjeMAC/` | macOS uygulaması ve ekranlar |
| `Tests/` | Testler |
| `Tools/` | Kurulum paketi ve isteğe bağlı `.mpp` köprüsü |

Kurulum paketi (PKG içeren DMG) `Tools/installer/build_installer.sh` ile hazırlanır. Betik yayın yapmaz; imzalama, noter onayı ve tek işlemci için derleme seçenekleri dosyanın başında açıklanır. Uygulama dili kurulumda değil, her kullanıcının ilk açılışında seçilir.

---

## Katkıda Bulunma

1. Hata ve öneriler için bir [issue](https://github.com/harunturanli/projemac/issues) açın.
2. Kod katkısı için depoyu fork edin ve değişikliğinizi ayrı bir dalda yapın.
3. Yeni kullanıcı metinlerini `L("…")` ile yazın ve çevirilerini `Core/Localization/Translations.swift` dosyasına dört dilde ekleyin.
4. `swift test` ile testleri çalıştırıp bir pull request açın.

---

## Lisans

ProjeMAC'in **kaynak kodu erişilebilirdir**: kod incelenebilir; ticari olmayan kullanım, değişiklik ve paylaşım [PolyForm Noncommercial License 1.0.0](LICENSE) kapsamında serbesttir.

- **Ticari kullanım için önceden yazılı izin gerekir:** [hrn@trnl.net](mailto:hrn@trnl.net)
- 1.2.2 ve önceki sürümler [MIT Lisansı](docs/licenses/MIT-1.2.2-and-earlier.txt) ile yayınlandı; o sürümlerin kopyalarında bu lisans geçerliliğini korur.
- Üçüncü taraf bileşenler kendi lisanslarına tabidir: [THIRD_PARTY_NOTICES.txt](THIRD_PARTY_NOTICES.txt)

Telif hakkı © 2027 Harun Turanlı / TrnL Software

---

## İletişim ve Diğer Projeler

- E-posta: [hrn@trnl.net](mailto:hrn@trnl.net)
- Hata ve öneriler: [GitHub Issues](https://github.com/harunturanli/projemac/issues)
- Diğer projeler: [github.com/harunturanli](https://github.com/harunturanli?tab=repositories)
