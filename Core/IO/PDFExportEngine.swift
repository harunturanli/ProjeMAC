import CoreGraphics
import CoreText
import Foundation
import ImageIO
import UniformTypeIdentifiers

public enum PaperSize: String, CaseIterable, Sendable {
    case a4 = "A4"
    case a3 = "A3"
    case letter = "Letter"

    /// Dimensions in PDF points (72 DPI) in portrait orientation.
    public var portraitSize: CGSize {
        switch self {
        case .a4: return CGSize(width: 595.28, height: 841.89)
        case .a3: return CGSize(width: 841.89, height: 1190.55)
        case .letter: return CGSize(width: 612, height: 792)
        }
    }
}

public struct PDFExportOptions: Sendable {
    public var paperSize: PaperSize
    public var landscape: Bool
    public var highlightCritical: Bool

    public init(paperSize: PaperSize = .a4, landscape: Bool = true, highlightCritical: Bool = true) {
        self.paperSize = paperSize
        self.landscape = landscape
        self.highlightCritical = highlightCritical
    }

    public var pageSize: CGSize {
        let s = paperSize.portraitSize
        return landscape ? CGSize(width: s.height, height: s.width) : s
    }
}

public enum PDFExportEngine {
    /// Generates a multi-page vector PDF containing project header, WBS table and Gantt chart.
    public static func exportPDF(
        project: Project,
        tasks: [TaskItem],
        options: PDFExportOptions = PDFExportOptions(),
        letterhead: Letterhead = Letterhead(),
        formats: RegionalFormat = RegionalFormat()
    ) throws -> Data {
        let pageSize = options.pageSize
        var mediaBox = CGRect(origin: .zero, size: pageSize)
        let pdfData = NSMutableData()

        guard let consumer = CGDataConsumer(data: pdfData as CFMutableData),
              let ctx = CGContext(consumer: consumer, mediaBox: &mediaBox, nil) else {
            throw UserError(L("Sayfa çizilemedi."), detail: "PDF context")
        }

        let margin: CGFloat = 32
        let headerHeight: CGFloat = 46
        let footerHeight: CGFloat = 22
        let rowHeight: CGFloat = 20
        let top = margin + (letterhead.isEmpty ? 0 : letterheadHeight)
        let logos = (company: letterhead.logoImage, customer: letterhead.customerLogoImage)
        let usableHeight = pageSize.height - top - margin - headerHeight - footerHeight
        let rowsPerPage = max(1, Int(usableHeight / rowHeight))
        let totalPages = max(1, Int(ceil(Double(max(1, tasks.count)) / Double(rowsPerPage))))

        let minStart = tasks.map(\.startDate).min() ?? project.startDate
        let maxEnd = max(minStart + 86_400, tasks.map(\.endDate).max() ?? (minStart + 7 * 86_400))
        let totalSpan = Double(maxEnd - minStart)

        for page in 0..<totalPages {
            ctx.beginPDFPage(nil)
            // Flip coordinate system to top-left origin
            ctx.saveGState()
            ctx.translateBy(x: 0, y: pageSize.height)
            ctx.scaleBy(x: 1, y: -1)

            drawLetterhead(letterhead, logos: logos, in: ctx, margin: margin, width: pageSize.width - margin * 2)
            drawPage(
                in: ctx,
                pageSize: pageSize,
                margin: margin,
                top: top,
                headerHeight: headerHeight,
                rowHeight: rowHeight,
                project: project,
                tasks: tasks,
                pageIndex: page,
                totalPages: totalPages,
                rowsPerPage: rowsPerPage,
                minStart: minStart,
                totalSpan: totalSpan,
                highlightCritical: options.highlightCritical,
                formats: formats
            )

            ctx.restoreGState()
            ctx.endPDFPage()
        }

        ctx.closePDF()
        return pdfData as Data
    }

    /// Renders a single-image (2x Retina unless very long) PNG of the Gantt chart.
    public static func exportPNG(
        project: Project,
        tasks: [TaskItem],
        highlightCritical: Bool = true,
        letterhead: Letterhead = Letterhead(),
        formats: RegionalFormat = RegionalFormat()
    ) throws -> Data {
        let rowHeight: CGFloat = 22
        let margin: CGFloat = 28
        let headerHeight: CGFloat = 46
        let width: CGFloat = 1280
        let top = margin + (letterhead.isEmpty ? 0 : letterheadHeight)
        let height: CGFloat = max(480, headerHeight + top + margin + CGFloat(max(1, tasks.count)) * rowHeight + 24)
        // Every task is drawn; very long images drop to 1x to keep the file and memory size reasonable.
        let scale: CGFloat = height > 8000 ? 1.0 : 2.0

        let pixelW = Int(width * scale)
        let pixelH = Int(height * scale)
        let colorSpace = CGColorSpaceCreateDeviceRGB()

        guard let ctx = CGContext(
            data: nil,
            width: pixelW,
            height: pixelH,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            throw imageFailure("PNG context")
        }

        ctx.scaleBy(x: scale, y: scale)
        ctx.translateBy(x: 0, y: height)
        ctx.scaleBy(x: 1, y: -1)

        // White background
        ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))

        let minStart = tasks.map(\.startDate).min() ?? project.startDate
        let maxEnd = max(minStart + 86_400, tasks.map(\.endDate).max() ?? (minStart + 7 * 86_400))

        drawLetterhead(
            letterhead, logos: (letterhead.logoImage, letterhead.customerLogoImage), in: ctx, margin: margin, width: width - margin * 2
        )
        drawPage(
            in: ctx,
            pageSize: CGSize(width: width, height: height),
            margin: margin,
            top: top,
            headerHeight: headerHeight,
            rowHeight: rowHeight,
            project: project,
            tasks: tasks,
            pageIndex: 0,
            totalPages: 1,
            rowsPerPage: max(1, tasks.count),
            minStart: minStart,
            totalSpan: Double(maxEnd - minStart),
            highlightCritical: highlightCritical,
            formats: formats
        )

        guard let image = ctx.makeImage() else {
            throw imageFailure("CGImage")
        }
        let outData = NSMutableData()
        guard let dest = CGImageDestinationCreateWithData(outData as CFMutableData, UTType.png.identifier as CFString, 1, nil) else {
            throw imageFailure("PNG destination")
        }
        CGImageDestinationAddImage(dest, image, nil)
        guard CGImageDestinationFinalize(dest) else {
            throw imageFailure("PNG finalize")
        }
        return outData as Data
    }

    private static func imageFailure(_ detail: String) -> UserError {
        UserError(L("Resim oluşturulamadı; proje tek bir resim için çok büyük olabilir. PDF olarak dışa aktarmayı deneyin."), detail: detail)
    }

    private static let letterheadHeight: CGFloat = 48

    /// The company on the left, the customer on the right, each with its logo at the outer edge.
    private static func drawLetterhead(
        _ letterhead: Letterhead, logos: (company: CGImage?, customer: CGImage?), in ctx: CGContext, margin: CGFloat, width: CGFloat
    ) {
        let height: CGFloat = 36
        let gap: CGFloat = 10
        let hasCustomer = !letterhead.customerName.isEmpty || logos.customer != nil
        let customerW = hasCustomer ? width * (logos.customer == nil ? 0.4 : 0.5) : 0
        let companyW = width - customerW - (hasCustomer ? gap : 0)

        /// Returns the width taken.
        func draw(_ logo: CGImage?, in side: CGFloat, hasName: Bool, x: (CGFloat) -> CGFloat) -> CGFloat {
            guard let logo else { return 0 }
            // Leaves room for the name on narrow pages
            let box = CGSize(width: min(170, hasName ? side * 0.6 : side), height: height)
            let size = Letterhead.fit(width: CGFloat(logo.width), height: CGFloat(logo.height), in: box)
            ctx.saveGState()
            // The page is flipped to a top-left origin; flip back so the logo stays upright
            ctx.translateBy(x: x(size.width), y: margin + (height + size.height) / 2)
            ctx.scaleBy(x: 1, y: -1)
            ctx.interpolationQuality = .high
            ctx.draw(logo, in: CGRect(origin: .zero, size: size))
            ctx.restoreGState()
            return size.width + gap
        }

        let left = draw(logos.company, in: companyW, hasName: !letterhead.companyName.isEmpty) { _ in margin }
        drawText(
            letterhead.companyName, in: ctx, x: margin + left, baseline: margin + height / 2 + 5,
            maxWidth: companyW - left, size: 14, bold: true
        )
        guard hasCustomer else { return }
        let right = draw(logos.customer, in: customerW, hasName: !letterhead.customerName.isEmpty) { margin + width - $0 }
        guard !letterhead.customerName.isEmpty else { return }
        let customerX = margin + width - customerW
        drawText(L("Müşteri"), in: ctx, x: customerX, baseline: margin + 12, maxWidth: customerW - right, size: 8, alignRight: true)
        drawText(letterhead.customerName, in: ctx, x: customerX, baseline: margin + 27, maxWidth: customerW - right, size: 12, bold: true, alignRight: true)
    }

    private static func drawPage(
        in ctx: CGContext,
        pageSize: CGSize,
        margin: CGFloat,
        top: CGFloat,
        headerHeight: CGFloat,
        rowHeight: CGFloat,
        project: Project,
        tasks: [TaskItem],
        pageIndex: Int,
        totalPages: Int,
        rowsPerPage: Int,
        minStart: Int64,
        totalSpan: Double,
        highlightCritical: Bool,
        formats: RegionalFormat
    ) {
        let contentW = pageSize.width - margin * 2
        let tableW = contentW * 0.36
        let ganttX = margin + tableW + 8
        // Room for the half of a milestone that lies after the last day
        let ganttW = contentW - tableW - 8 - 6

        // Header bar
        ctx.setFillColor(CGColor(red: 0.94, green: 0.95, blue: 0.97, alpha: 1))
        ctx.fill(CGRect(x: margin, y: top, width: contentW, height: headerHeight - 8))
        ctx.setStrokeColor(CGColor(red: 0.78, green: 0.80, blue: 0.84, alpha: 1))
        ctx.setLineWidth(0.75)
        ctx.stroke(CGRect(x: margin, y: top, width: contentW, height: headerHeight - 8))

        // Header: project name and date range, then column titles and timeline dates
        let titleBaseline = top + 14
        let columnBaseline = top + 31
        let columns = TableColumns(x: margin, width: tableW)
        let rangeText = "\(formats.shortDate(minStart)) – \(formats.shortDate(minStart + Int64(totalSpan)))"
        drawText(project.name, in: ctx, x: margin + 6, baseline: titleBaseline, maxWidth: contentW - 130, size: 11, bold: true)
        drawText(rangeText, in: ctx, x: margin + contentW - 126, baseline: titleBaseline, maxWidth: 120, size: 8, alignRight: true)
        for (title, column, alignRight) in [
            (L("WBS"), columns.wbs, false), (L("Görev Adı"), columns.name, false), (L("Süre"), columns.duration, true),
            (L("Başlangıç"), columns.start, true), (L("Bitiş"), columns.end, true)
        ] {
            drawText(title, in: ctx, x: column.x, baseline: columnBaseline, maxWidth: column.width, size: 7, bold: true, alignRight: alignRight)
        }
        drawText(
            L("Sayfa \(pageIndex + 1) / \(totalPages)"), in: ctx, x: margin + contentW - 100,
            baseline: pageSize.height - margin - 4, maxWidth: 100, size: 8, alignRight: true
        )

        let startIdx = pageIndex * rowsPerPage
        let endIdx = min(tasks.count, startIdx + rowsPerPage)
        let tableTop = top + headerHeight

        // Timeline: the smallest step whose labels do not overlap
        let daySeconds: Int64 = 86_400
        let pointsPerDay = Double(ganttW) * Double(daySeconds) / totalSpan
        let stepDays = [1, 2, 7, 14, 28, 91, 182, 364].first { Double($0) * pointsPerDay >= 40 } ?? 728
        let gridBottom = tableTop + CGFloat(max(0, endIdx - startIdx)) * rowHeight
        var tick = minStart - minStart % daySeconds
        var labelsEnd = ganttX
        while tick <= minStart + Int64(totalSpan) {
            let x = ganttX + CGFloat(max(0, Double(tick - minStart) / totalSpan)) * ganttW
            // The first day is usually cut off by the project start, so its label can reach the next one.
            if x >= labelsEnd, x + 36 <= ganttX + ganttW {
                labelsEnd = x + 36
                drawText(formats.shortDate(tick), in: ctx, x: x + 2, baseline: columnBaseline, maxWidth: 40, size: 7)
            }
            ctx.setStrokeColor(CGColor(red: 0.90, green: 0.91, blue: 0.93, alpha: 1))
            ctx.setLineWidth(0.5)
            ctx.move(to: CGPoint(x: x, y: tableTop))
            ctx.addLine(to: CGPoint(x: x, y: gridBottom))
            ctx.strokePath()
            tick += Int64(stepDays) * daySeconds
        }

        // Draw rows
        if startIdx < endIdx {
            for row in startIdx..<endIdx {
                let localRow = row - startIdx
                let y = tableTop + CGFloat(localRow) * rowHeight
                let task = tasks[row]

                if localRow % 2 == 1 {
                    ctx.setFillColor(CGColor(red: 0.97, green: 0.98, blue: 0.99, alpha: 1))
                    ctx.fill(CGRect(x: margin, y: y, width: contentW, height: rowHeight))
                }

                // Grid line
                ctx.setStrokeColor(CGColor(red: 0.88, green: 0.89, blue: 0.91, alpha: 1))
                ctx.setLineWidth(0.5)
                ctx.move(to: CGPoint(x: margin, y: y + rowHeight))
                ctx.addLine(to: CGPoint(x: margin + contentW, y: y + rowHeight))
                ctx.strokePath()

                // Table text
                let isSummary = task.taskType == .summary
                let baseline = y + rowHeight * 0.5 + 3
                let indent = min(CGFloat(task.outlineLevel) * 8, columns.name.width * 0.4)
                drawText(task.wbsCode, in: ctx, x: columns.wbs.x, baseline: baseline, maxWidth: columns.wbs.width, size: 7.5)
                drawText(
                    task.name, in: ctx, x: columns.name.x + indent, baseline: baseline,
                    maxWidth: columns.name.width - indent, size: 8, bold: isSummary
                )
                drawText(
                    DurationAndPredecessorParser.formatDuration(task.durationMinutes, hoursPerDay: project.hoursPerDay),
                    in: ctx, x: columns.duration.x, baseline: baseline, maxWidth: columns.duration.width, size: 7.5, alignRight: true
                )
                drawText(formats.shortDate(task.startDate), in: ctx, x: columns.start.x, baseline: baseline, maxWidth: columns.start.width, size: 7.5, alignRight: true)
                drawText(formats.shortDate(task.endDate), in: ctx, x: columns.end.x, baseline: baseline, maxWidth: columns.end.width, size: 7.5, alignRight: true)

                // Gantt bar
                let startFrac = max(0, min(1, Double(task.startDate - minStart) / totalSpan))
                let endFrac = max(startFrac, min(1, Double(task.endDate - minStart) / totalSpan))
                let bx = ganttX + CGFloat(startFrac) * ganttW
                let bw = max(4, CGFloat(endFrac - startFrac) * ganttW)

                switch task.taskType {
                case .summary:
                    ctx.setFillColor(CGColor(red: 0.18, green: 0.20, blue: 0.24, alpha: 1))
                    ctx.fill(CGRect(x: bx, y: y + 6, width: bw, height: 6))
                case .milestone:
                    let cy = y + rowHeight * 0.5
                    ctx.setFillColor(CGColor(red: 0.85, green: 0.22, blue: 0.20, alpha: 1))
                    ctx.move(to: CGPoint(x: bx, y: cy - 5))
                    ctx.addLine(to: CGPoint(x: bx + 5, y: cy))
                    ctx.addLine(to: CGPoint(x: bx, y: cy + 5))
                    ctx.addLine(to: CGPoint(x: bx - 5, y: cy))
                    ctx.closePath()
                    ctx.fillPath()
                case .task:
                    if task.isCritical && highlightCritical {
                        ctx.setFillColor(CGColor(red: 0.86, green: 0.22, blue: 0.20, alpha: 0.9))
                    } else {
                        ctx.setFillColor(CGColor(red: 0.15, green: 0.48, blue: 0.86, alpha: 0.9))
                    }
                    ctx.fill(CGRect(x: bx, y: y + 4, width: bw, height: rowHeight - 8))
                }
            }
        }

        // Divider between WBS table and Gantt chart
        ctx.setStrokeColor(CGColor(red: 0.72, green: 0.74, blue: 0.78, alpha: 1))
        ctx.setLineWidth(0.75)
        ctx.move(to: CGPoint(x: margin + tableW, y: tableTop))
        ctx.addLine(to: CGPoint(x: margin + tableW, y: pageSize.height - margin - 18))
        ctx.strokePath()
    }

    private struct TableColumns {
        typealias Column = (x: CGFloat, width: CGFloat)
        let wbs: Column
        let name: Column
        let duration: Column
        let start: Column
        let end: Column

        init(x: CGFloat, width: CGFloat) {
            let dateW: CGFloat = 40
            let durationW: CGFloat = 34
            let wbsW: CGFloat = 30
            let gap: CGFloat = 4
            end = (x + width - gap - dateW, dateW)
            start = (end.x - gap - dateW, dateW)
            duration = (start.x - gap - durationW, durationW)
            wbs = (x + gap, wbsW)
            name = (wbs.x + wbsW + gap, duration.x - gap - (wbs.x + wbsW + gap))
        }
    }

    /// Draws one line of text in the top-left based page coordinates, truncated with "…" to `maxWidth`.
    private static func drawText(
        _ text: String,
        in ctx: CGContext,
        x: CGFloat,
        baseline: CGFloat,
        maxWidth: CGFloat,
        size: CGFloat,
        bold: Bool = false,
        alignRight: Bool = false
    ) {
        guard !text.isEmpty, maxWidth > 0,
              let font = CTFontCreateUIFontForLanguage(bold ? .emphasizedSystem : .system, size, nil) else { return }
        let attributes: [NSAttributedString.Key: Any] = [
            NSAttributedString.Key(kCTFontAttributeName as String): font,
            NSAttributedString.Key(kCTForegroundColorAttributeName as String): CGColor(red: 0.13, green: 0.15, blue: 0.19, alpha: 1)
        ]
        let singleLine = text.replacingOccurrences(of: "\n", with: " ")
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: singleLine, attributes: attributes))
        let ellipsis = CTLineCreateWithAttributedString(NSAttributedString(string: "…", attributes: attributes))
        guard let fitted = CTLineCreateTruncatedLine(line, Double(maxWidth), .end, ellipsis) else { return }
        let width = CGFloat(CTLineGetTypographicBounds(fitted, nil, nil, nil))

        ctx.saveGState()
        // The page is flipped to a top-left origin; flip back locally so glyphs stay upright.
        ctx.translateBy(x: alignRight ? x + maxWidth - width : x, y: baseline)
        ctx.scaleBy(x: 1, y: -1)
        ctx.textMatrix = .identity
        ctx.textPosition = .zero
        CTLineDraw(fitted, ctx)
        ctx.restoreGState()
    }
}
