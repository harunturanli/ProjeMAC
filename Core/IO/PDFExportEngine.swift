import CoreGraphics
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
        options: PDFExportOptions = PDFExportOptions()
    ) throws -> Data {
        let pageSize = options.pageSize
        var mediaBox = CGRect(origin: .zero, size: pageSize)
        let pdfData = NSMutableData()

        guard let consumer = CGDataConsumer(data: pdfData as CFMutableData),
              let ctx = CGContext(consumer: consumer, mediaBox: &mediaBox, nil) else {
            throw NSError(domain: "PDFExportEngine", code: 1, userInfo: [NSLocalizedDescriptionKey: "PDF bağlamı oluşturulamadı."])
        }

        let margin: CGFloat = 32
        let headerHeight: CGFloat = 46
        let footerHeight: CGFloat = 22
        let rowHeight: CGFloat = 20
        let usableHeight = pageSize.height - (margin * 2) - headerHeight - footerHeight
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

            drawPage(
                in: ctx,
                pageSize: pageSize,
                margin: margin,
                headerHeight: headerHeight,
                rowHeight: rowHeight,
                project: project,
                tasks: tasks,
                pageIndex: page,
                totalPages: totalPages,
                rowsPerPage: rowsPerPage,
                minStart: minStart,
                totalSpan: totalSpan,
                highlightCritical: options.highlightCritical
            )

            ctx.restoreGState()
            ctx.endPDFPage()
        }

        ctx.closePDF()
        return pdfData as Data
    }

    /// Renders a high-resolution (2x Retina) single-image PNG of the Gantt chart.
    public static func exportPNG(
        project: Project,
        tasks: [TaskItem],
        highlightCritical: Bool = true
    ) throws -> Data {
        let rowHeight: CGFloat = 22
        let margin: CGFloat = 28
        let headerHeight: CGFloat = 46
        let width: CGFloat = 1280
        let height: CGFloat = max(480, min(6000, headerHeight + margin * 2 + CGFloat(max(1, tasks.count)) * rowHeight + 24))
        let scale: CGFloat = 2.0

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
            throw NSError(domain: "PDFExportEngine", code: 2, userInfo: [NSLocalizedDescriptionKey: "PNG bağlamı oluşturulamadı."])
        }

        ctx.scaleBy(x: scale, y: scale)
        ctx.translateBy(x: 0, y: height)
        ctx.scaleBy(x: 1, y: -1)

        // White background
        ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))

        let minStart = tasks.map(\.startDate).min() ?? project.startDate
        let maxEnd = max(minStart + 86_400, tasks.map(\.endDate).max() ?? (minStart + 7 * 86_400))

        drawPage(
            in: ctx,
            pageSize: CGSize(width: width, height: height),
            margin: margin,
            headerHeight: headerHeight,
            rowHeight: rowHeight,
            project: project,
            tasks: tasks,
            pageIndex: 0,
            totalPages: 1,
            rowsPerPage: max(1, tasks.count),
            minStart: minStart,
            totalSpan: Double(maxEnd - minStart),
            highlightCritical: highlightCritical
        )

        guard let image = ctx.makeImage() else {
            throw NSError(domain: "PDFExportEngine", code: 3, userInfo: [NSLocalizedDescriptionKey: "CGImage üretilemedi."])
        }
        let outData = NSMutableData()
        guard let dest = CGImageDestinationCreateWithData(outData as CFMutableData, UTType.png.identifier as CFString, 1, nil) else {
            throw NSError(domain: "PDFExportEngine", code: 4, userInfo: [NSLocalizedDescriptionKey: "PNG hedefi oluşturulamadı."])
        }
        CGImageDestinationAddImage(dest, image, nil)
        guard CGImageDestinationFinalize(dest) else {
            throw NSError(domain: "PDFExportEngine", code: 5, userInfo: [NSLocalizedDescriptionKey: "PNG sonlandırılamadı."])
        }
        return outData as Data
    }

    private static func drawPage(
        in ctx: CGContext,
        pageSize: CGSize,
        margin: CGFloat,
        headerHeight: CGFloat,
        rowHeight: CGFloat,
        project: Project,
        tasks: [TaskItem],
        pageIndex: Int,
        totalPages: Int,
        rowsPerPage: Int,
        minStart: Int64,
        totalSpan: Double,
        highlightCritical: Bool
    ) {
        let contentW = pageSize.width - margin * 2
        let tableW = contentW * 0.36
        let ganttX = margin + tableW + 8
        let ganttW = contentW - tableW - 8

        // Header bar
        ctx.setFillColor(CGColor(red: 0.94, green: 0.95, blue: 0.97, alpha: 1))
        ctx.fill(CGRect(x: margin, y: margin, width: contentW, height: headerHeight - 8))
        ctx.setStrokeColor(CGColor(red: 0.78, green: 0.80, blue: 0.84, alpha: 1))
        ctx.setLineWidth(0.75)
        ctx.stroke(CGRect(x: margin, y: margin, width: contentW, height: headerHeight - 8))

        let startIdx = pageIndex * rowsPerPage
        let endIdx = min(tasks.count, startIdx + rowsPerPage)
        let tableTop = margin + headerHeight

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
}
