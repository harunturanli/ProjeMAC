import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

/// The provider and the customer named at the top of customer documents.
public struct Letterhead: Equatable, Sendable {
    public var companyName: String
    public var customerName: String
    /// Any image format that ImageIO reads
    public var logo: Data?

    public init(companyName: String = "", customerName: String = "", logo: Data? = nil) {
        self.companyName = companyName
        self.customerName = customerName
        self.logo = logo
    }

    public var isEmpty: Bool { companyName.isEmpty && customerName.isEmpty && logo == nil }

    var logoImage: CGImage? {
        logo.flatMap { CGImageSourceCreateWithData($0 as CFData, nil) }.flatMap { CGImageSourceCreateImageAtIndex($0, 0, nil) }
    }
}

public enum LogoImage {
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
