import Foundation

public enum MPXJBridgeError: LocalizedError, Sendable {
    case sidecarNotInstalled(expectedPath: String)
    case processFailed(exitCode: Int32, stderr: String)
    case invalidJSONOutput

    public var errorDescription: String? {
        switch self {
        case .sidecarNotInstalled(let path):
            return L("Gömülü mpxj-bridge aracı bulunamadı (\(path)). .mpp içe aktarmak için Tools/mpxj-bridge ile derleyip .app/Contents/Helpers/mpxj-bridge yoluna yerleştirin veya MS Project dosyanızı .xml (MSPDI) olarak kaydedip doğrudan içe aktarın.")
        case .processFailed(let code, let stderr):
            return L("mpxj-bridge hatası (kod \(code)): \(stderr)")
        case .invalidJSONOutput:
            return L("mpxj-bridge geçersiz JSON çıktısı üretti.")
        }
    }
}

/// Written once by the reader queue, read only after its DispatchGroup has finished.
private final class PipeBuffer: @unchecked Sendable {
    var data = Data()
}

public struct MPXJSidecarBridge: Sendable {
    public let helperURL: URL

    public init(helperURL: URL? = nil) {
        if let helperURL {
            self.helperURL = helperURL
        } else {
            let bundleHelpers = Bundle.main.bundleURL
                .appendingPathComponent("Contents/Helpers/mpxj-bridge")
            self.helperURL = bundleHelpers
        }
    }

    public func isAvailable() -> Bool {
        FileManager.default.isExecutableFile(atPath: helperURL.path)
    }

    public func importMPP(fileURL: URL) throws -> ImportedProjectBundle {
        guard isAvailable() else {
            throw MPXJBridgeError.sidecarNotInstalled(expectedPath: helperURL.path)
        }

        let process = Process()
        process.executableURL = helperURL
        process.arguments = ["--input", fileURL.path, "--format", "mspdi-xml"]

        let stdoutPipe = Pipe()
        let stderrPipe = Pipe()
        process.standardOutput = stdoutPipe
        process.standardError = stderrPipe

        try process.run()
        // Drain both pipes before waiting: a full pipe would block the helper and this call forever.
        let errBuffer = PipeBuffer()
        let errDone = DispatchGroup()
        errDone.enter()
        DispatchQueue.global().async {
            errBuffer.data = stderrPipe.fileHandleForReading.readDataToEndOfFile()
            errDone.leave()
        }
        let outData = stdoutPipe.fileHandleForReading.readDataToEndOfFile()
        errDone.wait()
        process.waitUntilExit()
        let errData = errBuffer.data

        guard process.terminationStatus == 0 else {
            let errText = String(data: errData, encoding: .utf8) ?? L("Bilinmeyen hata")
            throw MPXJBridgeError.processFailed(exitCode: process.terminationStatus, stderr: errText)
        }

        guard !outData.isEmpty else {
            throw MPXJBridgeError.invalidJSONOutput
        }

        // mpxj-bridge outputs standard MSPDI XML to stdout for lossless reuse of our native Swift importer
        return try MSPDIXMLImporter.importXML(data: outData)
    }
}
