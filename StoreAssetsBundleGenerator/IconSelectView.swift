//
//  IconSelectView.swift
//  StoreAssetsBundleGenerator
//
//  Created by jason van cleave on 2/20/26.
//


//
//  IconSelectView.swift
//  JVCDataMosh
//
//  Created by jason van cleave on 2/20/26.
//


//
//  IconSelectView.swift
//  Drop into a macOS SwiftUI app target.
//
//  What it does:
//  - Lets you pick an input image (png/jpg/tiff/etc) and an output folder
//  - Generates a macOS AppIcon-style folder: MyAppIcon.appiconset
//    containing all PNGs + Contents.json (with filenames)
//  - Uses Core Image to aspect-fill + center-crop so each output is EXACTLY NxN pixels
//
//  Notes for “Dock icon didn’t change”:
//  - Make sure Target -> App Icons and Launch Screen -> App Icon Source points to your AppIcon set
//  - Clean build folder (Shift+Cmd+K), delete DerivedData if needed
//  - If testing an already-installed app, you may need: `killall Dock`
//

import SwiftUI
import AppKit
import CoreImage
import UniformTypeIdentifiers

enum AppIconPlatform: String, CaseIterable, Identifiable {
    case macOS
    case iOS
    case both

    var id: Self { self }

    var displayName: String {
        switch self {
        case .macOS: return "macOS"
        case .iOS: return "iOS"
        case .both: return "macOS + iOS"
        }
    }

    var generateButtonTitle: String {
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

// MARK: - SwiftUI View

struct IconSelectView: View {
    let platform: AppIconPlatform

    @State private var inputImageURL: URL?
    @State private var outputFolderURL: URL?
    @State private var status: String = "Select an image and an output folder."
    @State private var isBusy = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("\(platform.displayName) Icon Generator")
                .font(.system(size: 22, weight: .semibold))

            // Input image
            HStack(spacing: 10) {
                Text("Input Image:")
                    .frame(width: 110, alignment: .leading)

                Text(inputImageURL?.path ?? "No image selected")
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .frame(maxWidth: .infinity, alignment: .leading)

                Button("Browse…") { pickInputImage() }
            }

            // Output folder
            HStack(spacing: 10) {
                Text("Output Folder:")
                    .frame(width: 110, alignment: .leading)

                Text(outputFolderURL?.path ?? "No folder selected")
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .frame(maxWidth: .infinity, alignment: .leading)

                Button("Browse…") { pickOutputFolder() }
            }

            Divider()

            HStack(spacing: 10) {
                Button(isBusy ? "Generating…" : platform.generateButtonTitle) {
                    generate()
                }
                .disabled(isBusy || inputImageURL == nil || outputFolderURL == nil)

                Spacer()

                Button("Reveal Output in Finder") {
                    revealOutput()
                }
                .disabled(outputFolderURL == nil)
            }

            Text(status)
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(16)
        .frame(width: 680)
    }

    // MARK: - Actions

    private func pickInputImage() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.allowedContentTypes = [
            .png, .jpeg, .tiff, .heic, .gif, .bmp, .pdf, .image
        ]
        panel.title = "Choose an image"

        if panel.runModal() == .OK {
            inputImageURL = panel.url
            status = "Selected input image."
        }
    }

    private func pickOutputFolder() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.title = "Choose an output folder"

        if panel.runModal() == .OK {
            outputFolderURL = panel.url
            status = "Selected output folder."
        }
    }

    private func generate() {
        guard let inputImageURL, let outputFolderURL else {
            status = "Please select an input image and an output folder."
            return
        }

        isBusy = true
        defer { isBusy = false }

        do {
            let generator = try IconGenerator(inputImageURL: inputImageURL)
            switch platform {
            case .macOS, .iOS:
                let appiconsetURL = outputFolderURL.appendingPathComponent("AppIcon.appiconset", isDirectory: true)
                try generator.generateAppIconSet(at: appiconsetURL, platform: platform)
                status = "✅ Generated \(platform.displayName) icon set: \(appiconsetURL.path)"
            case .both:
                let macURL = outputFolderURL
                    .appendingPathComponent("macOS", isDirectory: true)
                    .appendingPathComponent("AppIcon.appiconset", isDirectory: true)
                let iosURL = outputFolderURL
                    .appendingPathComponent("iOS", isDirectory: true)
                    .appendingPathComponent("AppIcon.appiconset", isDirectory: true)
                try generator.generateAppIconSet(at: macURL, platform: .macOS)
                try generator.generateAppIconSet(at: iosURL, platform: .iOS)
                status = "✅ Generated both icon sets: macOS/AppIcon.appiconset, iOS/AppIcon.appiconset"
            }
        } catch {
            status = "❌ \(error.localizedDescription)"
        }
    }

    private func revealOutput() {
        guard let outputFolderURL else { return }
        NSWorkspace.shared.activateFileViewerSelecting([outputFolderURL])
    }
}

// MARK: - Icon Generator

final class IconGenerator {
    private struct IconEntry {
        let filename: String
        let pixel: Int
        let idiom: String
        let size: String
        let scale: String
    }

    enum IconGenError: LocalizedError {
        case couldNotLoadImage(URL)
        case couldNotMakeCIImage
        case couldNotRenderImage

        var errorDescription: String? {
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

    init(inputImageURL: URL) throws {
        // Use NSImage to load broadly, then convert to CIImage.
        guard let nsImage = NSImage(contentsOf: inputImageURL) else {
            throw IconGenError.couldNotLoadImage(inputImageURL)
        }

        // Convert NSImage -> CIImage via TIFF bitmap rep (reliable for most formats).
        guard let tiff = nsImage.tiffRepresentation,
              let rep = NSBitmapImageRep(data: tiff),
              let ci = CIImage(bitmapImageRep: rep) else {
            throw IconGenError.couldNotMakeCIImage
        }

        self.sourceCIImage = ci
        self.ciContext = CIContext(options: [:])
    }

    /// Generates AppIcon.appiconset folder containing PNGs + Contents.json
    func generateAppIconSet(at appiconsetURL: URL, platform: AppIconPlatform) throws {
        let entries = entries(for: platform)

        // Recreate folder
        if FileManager.default.fileExists(atPath: appiconsetURL.path) {
            try FileManager.default.removeItem(at: appiconsetURL)
        }
        try FileManager.default.createDirectory(at: appiconsetURL, withIntermediateDirectories: true)

        // Write images + build Contents.json entries
        var imagesArray: [[String: String]] = []
        for e in entries {
            let outURL = appiconsetURL.appendingPathComponent(e.filename)

            let nsImage = try renderSquareIcon(pixelSize: e.pixel)
            try writePNG(nsImage: nsImage, to: outURL)

            imagesArray.append([
                "idiom": e.idiom,
                "size": e.size,
                "scale": e.scale,
                "filename": e.filename
            ])
        }

        try writeContentsJSON(images: imagesArray, to: appiconsetURL.appendingPathComponent("Contents.json"))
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

    // MARK: - Rendering (Core Image): aspect-fill + center crop + exact pixels

    private func renderSquareIcon(pixelSize: Int) throws -> NSImage {
        let target = CGSize(width: pixelSize, height: pixelSize)

        // Start with source extent
        var ciImage = sourceCIImage
        let srcExtent = ciImage.extent.integral
        let srcSize = srcExtent.size

        // Aspect-fill scale factor (cover target)
        let scale = max(target.width / srcSize.width, target.height / srcSize.height)

        // Scale (can produce fractional extents)
        ciImage = ciImage.transformed(by: CGAffineTransform(scaleX: scale, y: scale))

        // After scaling, compute CENTER crop rect in the scaled image space
        let scaledExtent = ciImage.extent
        let originX = (scaledExtent.width - target.width) / 2.0 + scaledExtent.origin.x
        let originY = (scaledExtent.height - target.height) / 2.0 + scaledExtent.origin.y

        // Make the crop rect pixel-aligned and EXACT size to avoid 513x512 surprises.
        // We force integer origin and integer size.
        let cropRect = CGRect(
            x: floor(originX),
            y: floor(originY),
            width: CGFloat(pixelSize),
            height: CGFloat(pixelSize)
        )

        // Crop using CIFilter (as you asked) — then render ONLY cropRect.
        guard let cropFilter = CIFilter(name: "CICrop") else {
            throw IconGenError.couldNotRenderImage
        }
        cropFilter.setValue(ciImage, forKey: kCIInputImageKey)
        cropFilter.setValue(CIVector(cgRect: cropRect), forKey: "inputRectangle")

        guard let cropped = cropFilter.outputImage else {
            throw IconGenError.couldNotRenderImage
        }

        // Create CGImage from the exact cropRect (not cropped.extent, which can drift)
        guard let cg = ciContext.createCGImage(cropped, from: cropRect) else {
            throw IconGenError.couldNotRenderImage
        }

        // Return NSImage with point-size = pixel-size (fine; actual PNG pixel dims come from CGImage)
        return NSImage(cgImage: cg, size: NSSize(width: pixelSize, height: pixelSize))
    }

    // MARK: - IO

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
        let data = try JSONSerialization.data(withJSONObject: json, options: [.prettyPrinted, .sortedKeys])
        try data.write(to: url, options: .atomic)
    }
}

// MARK: - Preview

#Preview {
    IconSelectView(platform: .macOS)
}
