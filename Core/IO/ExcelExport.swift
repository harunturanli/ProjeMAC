import CoreGraphics
import Foundation

/// The task table as an Excel workbook with real dates and numbers, and both logos above it.
public enum ExcelExport {
    private struct Column {
        let title: String
        /// In characters, as Excel counts it
        let width: Int
        var pixels: Int { width * 7 + 5 }
    }

    /// Positions in `cellXfs` of `styles`
    private enum Style: Int {
        case plain, header, date, percent, money, bold, title, company, customer
    }

    public static func workbook(
        project: Project, tasks: [TaskItem], dependencies: [TaskDependency], letterhead: Letterhead = Letterhead(), includesCosts: Bool = true,
        formats: RegionalFormat = RegionalFormat()
    ) -> Data {
        var columns = [
            Column(title: "ID", width: 6), Column(title: L("WBS"), width: 10), Column(title: L("Görev Adı"), width: 46),
            Column(title: L("Süre"), width: 12), Column(title: L("Başlangıç"), width: 14), Column(title: L("Bitiş"), width: 14),
            Column(title: L("Öncüller"), width: 16), Column(title: L("% Tamamlanma"), width: 17)
        ]
        if includesCosts {
            columns += [Column(title: L("Maliyet (\(project.currencyCode))"), width: 18), Column(title: L("Sabit Maliyet"), width: 16)]
        }
        let last = columns.count - 1
        var rows: [String] = []
        func add(_ cells: [String], height: Int? = nil, outline: Int = 0) {
            let size = height.map { " ht=\"\($0)\" customHeight=\"1\"" } ?? ""
            let level = outline > 0 ? " outlineLevel=\"\(min(outline, 7))\"" : ""
            rows.append("<row r=\"\(rows.count + 1)\"\(size)\(level)>\(cells.joined())</row>")
        }
        func place(_ column: Int) -> String { "r=\"\(name(column))\(rows.count + 1)\"" }
        func text(_ value: String, _ column: Int, _ style: Style = .plain) -> String {
            value.isEmpty ? "" : "<c \(place(column)) s=\"\(style.rawValue)\" t=\"inlineStr\"><is><t xml:space=\"preserve\">\(MSPDIXMLExporter.escapeXML(value))</t></is></c>"
        }
        func number(_ value: Double, _ column: Int, _ style: Style = .plain) -> String {
            "<c \(place(column)) s=\"\(style.rawValue)\"><v>\(value.isFinite ? value : 0)</v></c>"
        }

        // Without logos and names the sheet begins with the project
        let logos = drawing(letterhead, columns: columns)
        if logos != nil { add([], height: 45) }
        if !letterhead.companyName.isEmpty || !letterhead.customerName.isEmpty {
            add([text(letterhead.companyName, 0, .company), text(letterhead.customerName, last, .customer)], height: 20)
        }
        add([text(project.name, 0, .title)], height: 26)
        add([])
        add(columns.enumerated().map { text($1.title, $0, .header) })
        let headerRow = rows.count

        let rowNumbers = Dictionary(uniqueKeysWithValues: tasks.enumerated().map { ($1.id, $0 + 1) })
        for (i, task) in tasks.enumerated() {
            var cells = [
                number(Double(i + 1), 0), text(task.wbsCode, 1), text(task.name, 2, task.taskType == .summary ? .bold : .plain),
                text(DurationAndPredecessorParser.formatDuration(task.durationMinutes, hoursPerDay: project.hoursPerDay), 3),
                number(day(task.startDate), 4, .date), number(day(task.endDate), 5, .date),
                text(DurationAndPredecessorParser.formatPredecessors(
                    for: task.id, dependencies: dependencies, rowNumberByTaskId: rowNumbers, hoursPerDay: project.hoursPerDay
                ), 6),
                number(task.percentComplete / 100, 7, .percent)
            ]
            if includesCosts { cells += [number(task.fixedCost + task.calculatedCost, 8, .money), number(task.fixedCost, 9, .money)] }
            add(cells, outline: task.outlineLevel)
        }

        let deepest = min(tasks.map(\.outlineLevel).max() ?? 0, 7)
        let widths = columns.enumerated().map { "<col min=\"\($0 + 1)\" max=\"\($0 + 1)\" width=\"\($1.width)\" customWidth=\"1\"/>" }.joined()
        let sheet = """
        \(declaration)<worksheet \(mainSpace) \(relationSpace)><sheetPr><outlinePr summaryBelow="0"/><pageSetUpPr fitToPage="1"/></sheetPr>\
        <sheetViews><sheetView showGridLines="0" workbookViewId="0"><pane ySplit="\(headerRow)" topLeftCell="A\(headerRow + 1)" activePane="bottomLeft" state="frozen"/></sheetView></sheetViews>\
        <sheetFormatPr defaultRowHeight="15"\(deepest > 0 ? " outlineLevelRow=\"\(deepest)\"" : "")/><cols>\(widths)</cols><sheetData>\(rows.joined())</sheetData>\
        <pageMargins left="0.5" right="0.5" top="0.5" bottom="0.5" header="0.3" footer="0.3"/><pageSetup paperSize="9" orientation="landscape" fitToWidth="1" fitToHeight="0"/>\
        \(logos == nil ? "" : "<drawing r:id=\"rId1\"/>")</worksheet>
        """

        let sheetName = L("Görevler")
        var files: [(String, Data)] = [
            ("[Content_Types].xml", Data(contentTypes(hasDrawing: logos != nil).utf8)),
            ("_rels/.rels", Data(relations([("officeDocument", "xl/workbook.xml")]).utf8)),
            ("xl/workbook.xml", Data("""
            \(declaration)<workbook \(mainSpace) \(relationSpace)><sheets><sheet name="\(MSPDIXMLExporter.escapeXML(sheetName))" sheetId="1" r:id="rId1"/></sheets>\
            <definedNames><definedName name="_xlnm.Print_Titles" localSheetId="0">'\(MSPDIXMLExporter.escapeXML(sheetName))'!$\(headerRow):$\(headerRow)</definedName></definedNames></workbook>
            """.utf8)),
            ("xl/_rels/workbook.xml.rels", Data(relations([("worksheet", "worksheets/sheet1.xml"), ("styles", "styles.xml")]).utf8)),
            ("xl/styles.xml", Data(styles(formats).utf8)),
            ("xl/worksheets/sheet1.xml", Data(sheet.utf8))
        ]
        if let logos {
            files.append(("xl/worksheets/_rels/sheet1.xml.rels", Data(relations([("drawing", "../drawings/drawing1.xml")]).utf8)))
            files.append(("xl/drawings/drawing1.xml", Data(logos.xml.utf8)))
            let images = logos.images.indices.map { ("image", "../media/image\($0 + 1).png") }
            files.append(("xl/drawings/_rels/drawing1.xml.rels", Data(relations(images).utf8)))
            for (i, image) in logos.images.enumerated() { files.append(("xl/media/image\(i + 1).png", image)) }
        }
        return ZipArchive.make(files)
    }

    /// Days since 1900, as Excel counts them. Only the day, like everywhere else in the table.
    private static func day(_ epoch: Int64) -> Double { (Double(epoch) / 86_400).rounded(.down) + 25_569 }

    private static func name(_ column: Int) -> String { String(UnicodeScalar(UInt8(65 + column))) }

    // MARK: Logos

    /// The company's logo at the left edge of the table, the customer's at the right edge. Nil without any.
    private static func drawing(_ letterhead: Letterhead, columns: [Column]) -> (xml: String, images: [Data])? {
        let box = CGSize(width: 200, height: 52)
        let tableWidth = columns.map(\.pixels).reduce(0, +)
        var images: [Data] = []
        var anchors = ""
        for (image, isCustomer) in [(letterhead.logoImage, false), (letterhead.customerLogoImage, true)] {
            guard let image, let png = LogoImage.png(from: image) else { continue }
            images.append(png)
            let size = Letterhead.fit(width: CGFloat(image.width), height: CGFloat(image.height), in: box)
            var column = 0
            var x = isCustomer ? max(0, tableWidth - Int(size.width.rounded(.up))) : 0
            while column < columns.count - 1, x >= columns[column].pixels {
                x -= columns[column].pixels
                column += 1
            }
            func emu(_ pixels: CGFloat) -> Int { Int((pixels * 9525).rounded()) }
            let extent = "cx=\"\(max(1, emu(size.width)))\" cy=\"\(max(1, emu(size.height)))\""
            let title = MSPDIXMLExporter.escapeXML(isCustomer ? L("Müşteri Logosu") : L("Firma Logosu"))
            anchors += """
            <xdr:oneCellAnchor><xdr:from><xdr:col>\(column)</xdr:col><xdr:colOff>\(emu(CGFloat(x)))</xdr:colOff><xdr:row>0</xdr:row>\
            <xdr:rowOff>\(emu((60 - size.height) / 2))</xdr:rowOff></xdr:from><xdr:ext \(extent)/><xdr:pic><xdr:nvPicPr>\
            <xdr:cNvPr id="\(images.count + 1)" name="\(title)" descr="\(title)"/><xdr:cNvPicPr><a:picLocks noChangeAspect="1"/></xdr:cNvPicPr></xdr:nvPicPr>\
            <xdr:blipFill><a:blip r:embed="rId\(images.count)"/><a:stretch><a:fillRect/></a:stretch></xdr:blipFill>\
            <xdr:spPr><a:xfrm><a:off x="0" y="0"/><a:ext \(extent)/></a:xfrm><a:prstGeom prst="rect"><a:avLst/></a:prstGeom></xdr:spPr>\
            </xdr:pic><xdr:clientData/></xdr:oneCellAnchor>
            """
        }
        guard !images.isEmpty else { return nil }
        let spaces = "xmlns:xdr=\"http://schemas.openxmlformats.org/drawingml/2006/spreadsheetDrawing\" xmlns:a=\"http://schemas.openxmlformats.org/drawingml/2006/main\""
        return ("\(declaration)<xdr:wsDr \(spaces) \(relationSpace)>\(anchors)</xdr:wsDr>", images)
    }

    // MARK: Fixed parts

    private static let declaration = "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>\n"
    private static let mainSpace = "xmlns=\"http://schemas.openxmlformats.org/spreadsheetml/2006/main\""
    private static let relationSpace = "xmlns:r=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships\""

    private static func relations(_ targets: [(type: String, target: String)]) -> String {
        let items = targets.enumerated().map {
            "<Relationship Id=\"rId\($0 + 1)\" Type=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships/\($1.type)\" Target=\"\($1.target)\"/>"
        }
        return "\(declaration)<Relationships xmlns=\"http://schemas.openxmlformats.org/package/2006/relationships\">\(items.joined())</Relationships>"
    }

    private static func contentTypes(hasDrawing: Bool) -> String {
        let office = "application/vnd.openxmlformats-officedocument"
        let drawing = "<Override PartName=\"/xl/drawings/drawing1.xml\" ContentType=\"\(office).drawing+xml\"/>"
        return """
        \(declaration)<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">\
        <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Default Extension="xml" ContentType="application/xml"/>\
        <Default Extension="png" ContentType="image/png"/><Override PartName="/xl/workbook.xml" ContentType="\(office).spreadsheetml.sheet.main+xml"/>\
        <Override PartName="/xl/worksheets/sheet1.xml" ContentType="\(office).spreadsheetml.worksheet+xml"/>\
        <Override PartName="/xl/styles.xml" ContentType="\(office).spreadsheetml.styles+xml"/>\(hasDrawing ? drawing : "")</Types>
        """
    }

    /// A project with a region of its own gives the dates its form. Separators of numbers always come from the Excel of the reader.
    private static func styles(_ regional: RegionalFormat) -> String {
        func font(_ size: Int, bold: Bool = false) -> String { "<font>\(bold ? "<b/>" : "")<sz val=\"\(size)\"/><name val=\"Calibri\"/><family val=\"2\"/></font>" }
        func format(number: Int = 0, font: Int = 0, fill: Int = 0, border: Int = 0, align: String? = nil) -> String {
            let start = "<xf numFmtId=\"\(number)\" fontId=\"\(font)\" fillId=\"\(fill)\" borderId=\"\(border)\" xfId=\"0\" applyNumberFormat=\"1\" applyFont=\"1\" applyFill=\"1\" applyBorder=\"1\""
            return align.map { "\(start) applyAlignment=\"1\"><alignment horizontal=\"\($0)\"/></xf>" } ?? "\(start)/>"
        }
        let hasOwnDates = regional.settings.country != nil || regional.settings.datePattern != nil
        // A plain slash would become the separator of the reader's region
        let dateCode = regional.datePattern.lowercased().replacingOccurrences(of: "/", with: "\\/")
        // In the order of `Style`. 14 is the short date of the reader's own region, 4 is 1,234.50
        let formats = [
            format(), format(font: 1, fill: 2, border: 1), format(number: hasOwnDates ? 165 : 14), format(number: 164), format(number: 4), format(font: 1),
            format(font: 2), format(font: 3), format(font: 3, align: "right")
        ]
        let noBorder = "<border><left/><right/><top/><bottom/><diagonal/></border>"
        let line = "<border><left/><right/><top/><bottom style=\"thin\"><color rgb=\"FF9CA3AF\"/></bottom><diagonal/></border>"
        return """
        \(declaration)<styleSheet \(mainSpace)><numFmts count="2"><numFmt numFmtId="164" formatCode="0.0%"/><numFmt numFmtId="165" formatCode="\(dateCode)"/></numFmts>\
        <fonts count="4">\(font(11))\(font(11, bold: true))\(font(16, bold: true))\(font(12, bold: true))</fonts>\
        <fills count="3"><fill><patternFill patternType="none"/></fill><fill><patternFill patternType="gray125"/></fill>\
        <fill><patternFill patternType="solid"><fgColor rgb="FFE5E7EB"/><bgColor indexed="64"/></patternFill></fill></fills>\
        <borders count="2">\(noBorder)\(line)</borders><cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>\
        <cellXfs count="\(formats.count)">\(formats.joined())</cellXfs><cellStyles count="1"><cellStyle name="Normal" xfId="0" builtinId="0"/></cellStyles></styleSheet>
        """
    }
}

/// A ZIP file without compression, which is all that a workbook needs.
enum ZipArchive {
    static func make(_ files: [(name: String, data: Data)]) -> Data {
        var result = Data()
        var directory = Data()
        for (name, data) in files {
            let path = Data(name.utf8)
            let offset = UInt32(result.count)
            // Version 2.0, no flags, stored, 1 January 1980
            var fields = Data()
            for value in [20, 0, 0, 0, 0x21] as [UInt16] { fields.append(littleEndian: value) }
            for value in [crc32(data), UInt32(data.count), UInt32(data.count)] { fields.append(littleEndian: value) }
            fields.append(littleEndian: UInt16(path.count))
            fields.append(littleEndian: UInt16(0))

            result.append(littleEndian: UInt32(0x0403_4B50))
            result.append(fields)
            result.append(path)
            result.append(data)

            directory.append(littleEndian: UInt32(0x0201_4B50))
            directory.append(littleEndian: UInt16(20))
            directory.append(fields)
            // No comment, first disk, no attributes
            for value in [0, 0, 0] as [UInt16] { directory.append(littleEndian: value) }
            directory.append(littleEndian: UInt32(0))
            directory.append(littleEndian: offset)
            directory.append(path)
        }
        let start = UInt32(result.count)
        result.append(directory)
        result.append(littleEndian: UInt32(0x0605_4B50))
        for value in [0, 0, UInt16(files.count), UInt16(files.count)] as [UInt16] { result.append(littleEndian: value) }
        result.append(littleEndian: UInt32(directory.count))
        result.append(littleEndian: start)
        result.append(littleEndian: UInt16(0))
        return result
    }

    private static let table: [UInt32] = (0..<256).map { byte in
        (0..<8).reduce(UInt32(byte)) { value, _ in value & 1 == 1 ? 0xEDB8_8320 ^ (value >> 1) : value >> 1 }
    }

    static func crc32(_ data: Data) -> UInt32 {
        ~data.reduce(~UInt32(0)) { table[Int(($0 ^ UInt32($1)) & 0xFF)] ^ ($0 >> 8) }
    }
}

private extension Data {
    mutating func append<T: FixedWidthInteger>(littleEndian value: T) {
        Swift.withUnsafeBytes(of: value.littleEndian) { append(contentsOf: $0) }
    }
}
