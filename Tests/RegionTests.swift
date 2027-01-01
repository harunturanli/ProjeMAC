import Foundation
import Testing
@testable import ProjeMAC
@testable import ProjeMACCore

@Suite("Ülke Tatilleri ve Bölgesel Biçimler")
@MainActor
struct RegionTests {
    private func day(_ text: String) -> Int64 { DateText.parse(text, defaultYear: 2027) ?? 0 }
    private func formats(_ country: String?) -> RegionalFormat { RegionalFormat(RegionalSettings(country: country)) }

    private func viewModel() async -> ProjectViewModel {
        let vm = ProjectViewModel(document: ProjectDocument())
        await settle(vm)
        return vm
    }

    // MARK: Tatiller

    @Test("Türkiye verisi: resmi ve dini tatiller, yarım günler; kesinleşmemiş tarihler yok")
    func turkey() throws {
        let catalog = try bundledHolidays()
        let year = catalog.holidays(in: "TR", years: 2027...2027)
        #expect(year.first { $0.name == "Ramazan Bayramı" }?.firstDay == day("09.03.2027"))
        #expect(year.first { $0.name == "Ramazan Bayramı" }?.lastDay == day("11.03.2027"))
        #expect(year.filter { $0.workUntil == 13 * 60 }.map(\.firstDay) == [day("08.03.2027"), day("15.05.2027"), day("28.10.2027")])
        #expect(catalog.holidays(in: "TR", years: 2035...2035).allSatisfy { !$0.name.contains("Ramazan") && !$0.name.contains("Kurban") })
        #expect(catalog.unconfirmedYears(in: "TR", years: 2027...2035) == [2032, 2033, 2034, 2035])
        #expect(catalog.countries.count > 200 && catalog.holidays(in: "ZZ", years: catalog.years).isEmpty)
    }

    @Test("Telafi günleri çalışma günü olarak, çok günlü tatiller tek kayıt olarak gelir")
    func china() throws {
        let days = try bundledHolidays().holidays(in: "CN", years: 2026...2026)
        #expect(days.contains { $0.isWorkingDay && $0.firstDay == day("14.02.2026") })
        #expect(days.contains { $0.lastDay > $0.firstDay })
    }

    @Test("Var olan günler korunur, yalnızca boş günler eklenir ve ikinci ekleme boştur")
    func duplicates() {
        let holiday = HolidayCatalog.Holiday(
            id: "h", name: "Bayram", nativeName: nil, firstDay: day("09.03.2027"), lastDay: day("12.03.2027"), workUntil: nil, isWorkingDay: false
        )
        let own = CalendarException(calendarId: "c", name: "Nöbet", startDate: day("10.03.2027"), endDate: day("10.03.2027") + 86_399, isWorking: true)
        let added = HolidayCatalog.missing(holiday, in: [own], calendarId: "c")
        #expect(added.map(\.startDate) == [day("09.03.2027"), day("11.03.2027")])
        #expect(added.last?.endDate == day("12.03.2027") + 86_399)
        #expect(HolidayCatalog.missing(holiday, in: [own] + added, calendarId: "c").isEmpty)
    }

    @Test("Aynı güne denk gelen iki tatil tek kayıt olur: 19 Mayıs 2027 Kurban Bayramı'ndadır")
    func sameDay() throws {
        let days = HolidayCatalog.missing(try bundledHolidays().holidays(in: "TR", years: 2027...2027), in: [], calendarId: "c")
        #expect(days.filter { $0.startDate <= day("19.05.2027") && $0.endDate >= day("19.05.2027") }.count == 1)
        #expect(zip(days, days.dropFirst()).allSatisfy { $0.endDate < $1.startDate })
    }

    @Test("Bozuk veri reddedilir", arguments: [
        "", "{}", #"{"version":2,"generated":"2027-01-01","firstYear":2025,"lastYear":2026,"names":[],"countries":{"TR":{"h":[]}}}"#,
        #"{"version":1,"generated":"2027-01-01","firstYear":2025,"lastYear":2026,"names":[],"countries":{"TR":{"h":[[20270101,0,1]]}}}"#,
        #"{"version":1,"generated":"2027-01-01","firstYear":2025,"lastYear":2026,"names":[["A","","","",""]],"countries":{"TR":{"h":[[20271301,0,1]]}}}"#
    ])
    func invalidData(text: String) {
        #expect(throws: UserError.self) { try HolidayCatalog(data: Data(text.utf8)) }
    }

    @Test("Önbellekteki veri yalnızca sağlam ve daha yeniyse kullanılır")
    func cache() throws {
        func text(_ date: String) -> Data {
            Data(#"{"version":1,"generated":"\#(date)","firstYear":2025,"lastYear":2026,"names":[["A","","","",""]],"countries":{"TR":{"h":[[20260101,0,1]]}}}"#.utf8)
        }
        try withTemporaryFile(text("2027-01-01"), ext: "json") { bundled in
            for (data, expected) in [(text("2027-02-01"), "2027-02-01"), (text("2026-02-01"), "2027-01-01"), (Data("x".utf8), "2027-01-01")] {
                try withTemporaryFile(data, ext: "json") { cache in
                    let used = try HolidayStore.read(bundled: bundled, cache: cache).generated
                    #expect(used == expected)
                }
            }
        }
    }

    // MARK: Biçimler

    @Test("Ülke biçimleri dilden bağımsızdır")
    func countries() {
        let monday = Fixture.monday // 5 Ocak 2026
        for language in AppLanguage.allCases {
            AppLanguage.$override.withValue(language) {
                let (tr, us, de) = (formats("TR"), formats("US"), formats("DE"))
                #expect(tr.date(monday) == "05.01.2026" && us.date(monday) == "01/05/2026" && de.date(monday) == "05.01.2026")
                #expect(tr.number(1_234.5) == "1.234,5" && us.number(1_234.5) == "1,234.5")
                #expect(us.time(13 * 60 + 5) == "1:05 PM" && us.time(0) == "12:00 AM" && tr.time(13 * 60 + 5) == "13:05")
                #expect(us.firstWeekday == 1 && tr.firstWeekday == 2 && us.weekdays == [6, 0, 1, 2, 3, 4, 5])
                #expect(tr.defaultCurrency == "TRY" && us.defaultCurrency == "USD" && de.defaultCurrency == "EUR")
                #expect(us.money(35_000, currencyCode: "TRY") == "₺35,000" && de.money(35_000, currencyCode: "EUR") == "35.000\u{A0}€")
            }
        }
        #expect(formats("SA").weekend == [4, 5])
        #expect(formats("EG").number(12.5).allSatisfy { $0.isASCII }, "Rakamlar her ülkede 0-9 olmalı")
    }

    @Test("Ülke seçilmemişse her şey eskisi gibi dile uyar", arguments: AppLanguage.allCases)
    func withoutCountry(language: AppLanguage) {
        AppLanguage.$override.withValue(language) {
            let plain = RegionalFormat()
            #expect(plain.locale == language.locale && plain.date(Fixture.monday) == DateText.format(Fixture.monday))
            #expect(plain.weekend == [5, 6] && plain.defaultCurrency == "TRY")
        }
    }

    @Test("Yazılan tarih ve sayı geri okunur", arguments: ["TR", "US", "DE", "FR", "CH", "IN", "JP", "SE", "SA", "GB"])
    func roundTrip(country: String) {
        let formats = formats(country)
        for epoch in [day("05.01.2027"), day("31.12.2028")] { #expect(formats.parseDate(formats.date(epoch), defaultYear: 2000) == epoch) }
        for value in [0, 0.5, 999, 1_234, 123_456.75, 12_345_678] { #expect(formats.parseNumber(formats.number(value)) == value) }
    }

    @Test("Kendi seçilen biçimler ülke değişince korunur; iki ayraç aynı olamaz")
    func ownChoices() {
        var settings = RegionalSettings(country: "US")
        settings.datePattern = "yyyy-MM-dd"
        settings.groupingSeparator = ","
        settings.country = "DE"
        let formats = RegionalFormat(settings)
        #expect(formats.date(Fixture.monday) == "2026-01-05")
        #expect(formats.decimalSeparator == "," && formats.groupingSeparator == ".")
    }

    // MARK: Proje

    @Test("Bölge dosyada saklanır ve geri alınır; tutarlı projede para birimi değişmez")
    func project() async throws {
        let vm = await viewModel()
        vm.loadSmallProject()
        await settle(vm)
        let currency = vm.project.currencyCode
        let costs = vm.tasks.map(\.calculatedCost)
        #expect(vm.currency(for: RegionalSettings(country: "US")) == currency)
        let week = try #require(vm.activeCalendar?.workingWeek)
        vm.updateCalendar(week: week, exceptions: [], region: RegionalSettings(country: "US"))
        await settle(vm)
        #expect(vm.tasks.map(\.calculatedCost) == costs && vm.project.currencyCode == currency)
        #expect(try ProjectStateRepository(db: vm.document.database).fetchRegion(projectId: vm.project.id).country == "US")
        vm.performUndo()
        await settle(vm)
        #expect(vm.region == RegionalSettings())
        #expect(try ProjectStateRepository(db: vm.document.database).fetchRegion(projectId: vm.project.id) == RegionalSettings())
    }

    @Test("Boş projede para birimi ve hafta sonu ülkeye uyar; elle seçilenler korunur")
    func emptyProject() async throws {
        let vm = await viewModel()
        let saudi = RegionalSettings(country: "SA")
        #expect(vm.currency(for: saudi) == "SAR")
        let week = vm.week(.standard, for: saudi)
        #expect(week.days.map(\.isEmpty) == [false, false, false, false, true, true, false])
        var own = WorkingWeek.standard
        own.sat = own.mon
        #expect(vm.week(own, for: saudi) == own)
        vm.project.currencyCode = "EUR"
        #expect(vm.currency(for: saudi) == "EUR")
    }
}
