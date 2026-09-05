import AppKit
import CoreImage
import Foundation

public enum AppIconPlatform: String, CaseIterable, Identifiable, Sendable {
    case macOS
    case iOS
    case both

    public var id: Self { self }

    public var displayName: String {
        switch self {
        case .macOS: return "macOS"
        case .iOS: return "iOS"
        case .both: return "macOS + iOS"
        }
    }

    public var generateButtonTitle: String {
        switch self {
        case .macOS:
            return "Generate macOS AppIcon.appiconset"
        case .iOS:
            return "Generate iOS AppIcon.appiconset"
        case .both:
            return "Generate macOS + iOS AppIcon Sets"
        }
    }
}

public final class IconGenerator {
    private struct IconEntry {
        let filename: String
        let pixel: Int
        let idiom: String
        let size: String
        let scale: String
    }

    public enum IconGenError: LocalizedError {
        case couldNotLoadImage(URL)
        case couldNotMakeCIImage
        case couldNotRenderImage

        public var errorDescription: String? {
            switch self {
            case .couldNotLoadImage(let url):
                return "Could not load image at: \(url.path)"
            case .couldNotMakeCIImage:
                return "Could not convert image to CIImage."
            case .couldNotRenderImage:
                return "Could not render resized CIImage."
            }
        }
    }

    private let sourceCIImage: CIImage
    private let ciContext: CIContext

    private let macEntries: [IconEntry] = [
        IconEntry(filename: "icon_16x16.png", pixel: 16, idiom: "mac", size: "16x16", scale: "1x"),
        IconEntry(filename: "icon_16x16@2x.png", pixel: 32, idiom: "mac", size: "16x16", scale: "2x"),
        IconEntry(filename: "icon_32x32.png", pixel: 32, idiom: "mac", size: "32x32", scale: "1x"),
        IconEntry(filename: "icon_32x32@2x.png", pixel: 64, idiom: "mac", size: "32x32", scale: "2x"),
        IconEntry(filename: "icon_128x128.png", pixel: 128, idiom: "mac", size: "128x128", scale: "1x"),
        IconEntry(filename: "icon_128x128@2x.png", pixel: 256, idiom: "mac", size: "128x128", scale: "2x"),
        IconEntry(filename: "icon_256x256.png", pixel: 256, idiom: "mac", size: "256x256", scale: "1x"),
        IconEntry(filename: "icon_256x256@2x.png", pixel: 512, idiom: "mac", size: "256x256", scale: "2x"),
        IconEntry(filename: "icon_512x512.png", pixel: 512, idiom: "mac", size: "512x512", scale: "1x"),
        IconEntry(filename: "icon_512x512@2x.png", pixel: 1024, idiom: "mac", size: "512x512", scale: "2x")
    ]

    private let iosEntries: [IconEntry] = [
        IconEntry(filename: "icon_iphone_20@2x.png", pixel: 40, idiom: "iphone", size: "20x20", scale: "2x"),
        IconEntry(filename: "icon_iphone_20@3x.png", pixel: 60, idiom: "iphone", size: "20x20", scale: "3x"),
        IconEntry(filename: "icon_iphone_29@2x.png", pixel: 58, idiom: "iphone", size: "29x29", scale: "2x"),
        IconEntry(filename: "icon_iphone_29@3x.png", pixel: 87, idiom: "iphone", size: "29x29", scale: "3x"),
        IconEntry(filename: "icon_iphone_40@2x.png", pixel: 80, idiom: "iphone", size: "40x40", scale: "2x"),
        IconEntry(filename: "icon_iphone_40@3x.png", pixel: 120, idiom: "iphone", size: "40x40", scale: "3x"),
        IconEntry(filename: "icon_iphone_60@2x.png", pixel: 120, idiom: "iphone", size: "60x60", scale: "2x"),
        IconEntry(filename: "icon_iphone_60@3x.png", pixel: 180, idiom: "iphone", size: "60x60", scale: "3x"),
        IconEntry(filename: "icon_ipad_20@1x.png", pixel: 20, idiom: "ipad", size: "20x20", scale: "1x"),
        IconEntry(filename: "icon_ipad_20@2x.png", pixel: 40, idiom: "ipad", size: "20x20", scale: "2x"),
        IconEntry(filename: "icon_ipad_29@1x.png", pixel: 29, idiom: "ipad", size: "29x29", scale: "1x"),
        IconEntry(filename: "icon_ipad_29@2x.png", pixel: 58, idiom: "ipad", size: "29x29", scale: "2x"),
        IconEntry(filename: "icon_ipad_40@1x.png", pixel: 40, idiom: "ipad", size: "40x40", scale: "1x"),
        IconEntry(filename: "icon_ipad_40@2x.png", pixel: 80, idiom: "ipad", size: "40x40", scale: "2x"),
        IconEntry(filename: "icon_ipad_76@1x.png", pixel: 76, idiom: "ipad", size: "76x76", scale: "1x"),
        IconEntry(filename: "icon_ipad_76@2x.png", pixel: 152, idiom: "ipad", size: "76x76", scale: "2x"),
        IconEntry(filename: "icon_ipad_83.5@2x.png", pixel: 167, idiom: "ipad", size: "83.5x83.5", scale: "2x"),
        IconEntry(filename: "icon_ios_marketing_1024.png", pixel: 1024, idiom: "ios-marketing", size: "1024x1024", scale: "1x")
    ]

    public init(inputImageURL: URL) throws {
        guard let nsImage = NSImage(contentsOf: inputImageURL) else {
            throw IconGenError.couldNotLoadImage(inputImageURL)
        }

        guard let tiff = nsImage.tiffRepresentation,
              let rep = NSBitmapImageRep(data: tiff),
              let ci = CIImage(bitmapImageRep: rep) else {
            throw IconGenError.couldNotMakeCIImage
        }

        self.sourceCIImage = ci
        self.ciContext = CIContext(options: [:])
    }

    public func generateAppIconSet(at appiconsetURL: URL, platform: AppIconPlatform) throws {
        let entries = entries(for: platform)

        if FileManager.default.fileExists(atPath: appiconsetURL.path) {
            try FileManager.default.removeItem(at: appiconsetURL)
        }
        try FileManager.default.createDirectory(at: appiconsetURL, withIntermediateDirectories: true)

        var imagesArray: [[String: String]] = []
        for entry in entries {
            let outputURL = appiconsetURL.appendingPathComponent(entry.filename)
            let image = try renderSquareIcon(pixelSize: entry.pixel)
            try writePNG(nsImage: image, to: outputURL)

            imagesArray.append([
                "idiom": entry.idiom,
                "size": entry.size,
                "scale": entry.scale,
                "filename": entry.filename
            ])
        }

        try writeContentsJSON(
            images: imagesArray,
            to: appiconsetURL.appendingPathComponent("Contents.json")
        )
    }

    private func entries(for platform: AppIconPlatform) -> [IconEntry] {
        switch platform {
        case .macOS:
            return macEntries
        case .iOS:
            return iosEntries
        case .both:
            return macEntries + iosEntries
        }
    }

    private func renderSquareIcon(pixelSize: Int) throws -> NSImage {
        let target = CGSize(width: pixelSize, height: pixelSize)
        var ciImage = sourceCIImage
        let sourceSize = ciImage.extent.integral.size
        let scale = max(target.width / sourceSize.width, target.height / sourceSize.height)
        ciImage = ciImage.transformed(by: CGAffineTransform(scaleX: scale, y: scale))

        let scaledExtent = ciImage.extent
        let cropRect = CGRect(
            x: floor((scaledExtent.width - target.width) / 2.0 + scaledExtent.origin.x),
            y: floor((scaledExtent.height - target.height) / 2.0 + scaledExtent.origin.y),
            width: CGFloat(pixelSize),
            height: CGFloat(pixelSize)
        )

        guard let cropFilter = CIFilter(name: "CICrop") else {
            throw IconGenError.couldNotRenderImage
        }
        cropFilter.setValue(ciImage, forKey: kCIInputImageKey)
        cropFilter.setValue(CIVector(cgRect: cropRect), forKey: "inputRectangle")

        guard let cropped = cropFilter.outputImage,
              let cgImage = ciContext.createCGImage(cropped, from: cropRect) else {
            throw IconGenError.couldNotRenderImage
        }

        return NSImage(
            cgImage: cgImage,
            size: NSSize(width: pixelSize, height: pixelSize)
        )
    }

    private func writePNG(nsImage: NSImage, to url: URL) throws {
        guard let tiff = nsImage.tiffRepresentation,
              let rep = NSBitmapImageRep(data: tiff),
              let png = rep.representation(using: .png, properties: [:]) else {
            throw IconGenError.couldNotRenderImage
        }
        try png.write(to: url, options: .atomic)
    }

    private func writeContentsJSON(images: [[String: String]], to url: URL) throws {
        let json: [String: Any] = [
            "images": images,
            "info": [
                "author": "xcode",
                "version": 1
            ]
        ]
        let data = try JSONSerialization.data(
            withJSONObject: json,
            options: [.prettyPrinted, .sortedKeys]
        )
        try data.write(to: url, options: .atomic)
    }
}
