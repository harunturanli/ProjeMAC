import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

/// The provider and the customer named at the top of customer documents.
public struct Letterhead: Equatable, Sendable {
    public var companyName: String
    public var customerName: String
    /// The company's; like the customer's in any image format that ImageIO reads
    public var logo: Data?
    public var customerLogo: Data?

    public init(companyName: String = "", customerName: String = "", logo: Data? = nil, customerLogo: Data? = nil) {
        self.companyName = companyName
        self.customerName = customerName
        self.logo = logo
        self.customerLogo = customerLogo
    }

    public var isEmpty: Bool { companyName.isEmpty && customerName.isEmpty && logo == nil && customerLogo == nil }

    var logoImage: CGImage? { logo.flatMap(Self.image) }
    var customerLogoImage: CGImage? { customerLogo.flatMap(Self.image) }

    private static func image(_ data: Data) -> CGImage? {
        CGImageSourceCreateWithData(data as CFData, nil).flatMap { CGImageSourceCreateImageAtIndex($0, 0, nil) }
    }

    /// The size in which a logo fits into a box without being stretched. Both logos get the same box.
    public static func fit(width: CGFloat, height: CGFloat, in box: CGSize) -> CGSize {
        let scale = min(box.width / max(width, 1), box.height / max(height, 1))
        return CGSize(width: width * scale, height: height * scale)
    }
}

public enum LogoImage {
    public static let maxFileSize = 20 * 1024 * 1024
    private static let maxPixels = 100_000_000
    private static let minSide = 32
    private static let formats: [UTType] = [.png, .jpeg, .heic, .heif, .tiff, .gif, .bmp, .webP]

    public static var tooBig: UserError { UserError(L("Dosya çok büyük. En fazla 20 MB boyutunda bir görsel seçin.")) }

    /// Checks what the file really contains, whatever its name says. Nil when it is no pixel image, such as a PDF or SVG.
    public static func checked(_ data: Data) throws -> Data? {
        guard data.count <= maxFileSize else { throw tooBig }
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let type = (CGImageSourceGetType(source) as String?).flatMap({ UTType($0) }), formats.contains(type) else { return nil }
        guard let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let width = properties[kCGImagePropertyPixelWidth] as? Int, let height = properties[kCGImagePropertyPixelHeight] as? Int,
              width > 0, height > 0 else { return nil }
        // Before decoding: a small file can unpack to an enormous image
        guard width.multipliedReportingOverflow(by: height).overflow == false, width * height <= maxPixels else {
            throw UserError(L("Görselin çözünürlüğü çok yüksek. En fazla 100 megapiksel olabilir."))
        }
        guard max(width, height) >= minSide else {
            throw UserError(L("Görsel çok küçük. Uzun kenarı en az 32 piksel olmalı."))
        }
        // Only unpacking all of it shows that nothing is missing at the end
        guard let image = CGImageSourceCreateImageAtIndex(source, 0, [kCGImageSourceShouldCache: false] as CFDictionary),
              image.dataProvider?.data != nil, CGImageSourceGetStatusAtIndex(source, 0) == .statusComplete, let png = png(from: data) else {
            throw UserError(L("Görsel dosyası eksik ya da bozuk."))
        }
        return png
    }

    /// A PNG of at most 1000 pixels, upright and without the metadata of a photo, such as its place.
    public static func png(from data: Data) -> Data? {
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: 1000
        ]
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
        return png(from: image)
    }

    public static func png(from image: CGImage) -> Data? {
        let result = NSMutableData()
        guard let target = CGImageDestinationCreateWithData(result as CFMutableData, UTType.png.identifier as CFString, 1, nil) else { return nil }
        CGImageDestinationAddImage(target, image, nil)
        return CGImageDestinationFinalize(target) ? result as Data : nil
    }
}
