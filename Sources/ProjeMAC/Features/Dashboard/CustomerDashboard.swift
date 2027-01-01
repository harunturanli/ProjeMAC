import AppKit
import ProjeMACCore
import SwiftUI

/// The dashboard as a page for the customer: progress and dates only. Costs, resources, the critical path
/// and the list of problems stay out.
struct CustomerDashboardPage: View {
    static let width: CGFloat = 800
    static let formats: [CustomerExport.Format] = [.pdf, .png]
    private static let margin: CGFloat = 40

    let vm: ProjectViewModel
    let summary: DashboardSummary
    let letterhead: Letterhead

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            if !letterhead.isEmpty { header }
            VStack(alignment: .leading, spacing: 3) {
                Text(vm.project.name).font(.system(size: 26, weight: .bold)).lineLimit(2)
                Text(L("Proje Durum Özeti · \(vm.formats.date(summary.now))")).font(.system(size: 13)).foregroundStyle(.secondary)
            }
            DashboardView(vm: vm, now: summary.now, isForCustomer: true).customerPage(summary, width: Self.width - Self.margin * 2)
        }
        .padding(Self.margin)
        .frame(width: Self.width, alignment: .topLeading)
        .background(Color.white)
        .environment(\.colorScheme, .light)
        // The Turkish form of "i" has no character code in a PDF, which breaks searching and copying
        .environment(\.locale, Locale(identifier: "en_US"))
        .typesettingLanguage(.init(languageCode: .english))
    }

    private var header: some View {
        VStack(spacing: 14) {
            HStack(spacing: 14) {
                logo(letterhead.logo)
                Text(letterhead.companyName).font(.system(size: 17, weight: .semibold)).lineLimit(2)
                Spacer(minLength: 20)
                if !letterhead.customerName.isEmpty {
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(L("Müşteri")).font(.system(size: 11)).foregroundStyle(.secondary)
                        Text(letterhead.customerName).font(.system(size: 15, weight: .semibold)).lineLimit(2).multilineTextAlignment(.trailing)
                    }
                    .frame(maxWidth: 260, alignment: .trailing)
                }
                logo(letterhead.customerLogo)
            }
            Rectangle().fill(DashboardColor.grid).frame(height: 1)
        }
    }

    @ViewBuilder
    private func logo(_ data: Data?) -> some View {
        if let image = data.flatMap(NSImage.init(data:)), image.size.width > 0, image.size.height > 0 {
            let size = Letterhead.fit(width: image.size.width, height: image.size.height, in: CGSize(width: 170, height: 44))
            Image(nsImage: image).resizable().interpolation(.high).frame(width: size.width, height: size.height)
        }
    }

    enum ExportError: UserFacingError {
        case failed
        var errorDescription: String? { L("Sayfa çizilemedi.") }
    }

    /// A4 upright for PDF; a longer page is made smaller to fit. PNG has twice the resolution and the height it needs.
    @MainActor
    func data(_ format: CustomerExport.Format) throws -> Data {
        let renderer = ImageRenderer(content: self)
        if format == .png {
            renderer.scale = 2
            // The image comes in the colors of the screen; sRGB looks the same everywhere
            guard let image = renderer.cgImage, let sRGB = CGColorSpace(name: CGColorSpace.sRGB),
                  let context = CGContext(
                      data: nil, width: image.width, height: image.height, bitsPerComponent: 8, bytesPerRow: 0, space: sRGB,
                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
                  ) else { throw ExportError.failed }
            context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
            guard let png = context.makeImage().flatMap(LogoImage.png) else { throw ExportError.failed }
            return png
        }
        let result = NSMutableData()
        var failed = true
        renderer.render { size, draw in
            var box = CGRect(x: 0, y: 0, width: 595, height: 842)
            let info = [kCGPDFContextTitle: vm.project.name] as CFDictionary
            guard size.width > 0, size.height > 0, let consumer = CGDataConsumer(data: result as CFMutableData),
                  let context = CGContext(consumer: consumer, mediaBox: &box, info) else { return }
            let scale = min(box.width / size.width, box.height / size.height)
            context.beginPDFPage(nil)
            context.translateBy(x: (box.width - size.width * scale) / 2, y: box.height - size.height * scale)
            context.scaleBy(x: scale, y: scale)
            draw(context)
            context.endPDFPage()
            context.closePDF()
            failed = false
        }
        if failed { throw ExportError.failed }
        return result as Data
    }
}
