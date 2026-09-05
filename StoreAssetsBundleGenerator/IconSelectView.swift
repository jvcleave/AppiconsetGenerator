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
import UniformTypeIdentifiers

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

            Text("Use a square image, 1024×1024 px or larger. PNG or JPEG recommended.")
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
                .padding(.leading, 120)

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

// MARK: - Preview

#Preview {
    IconSelectView(platform: .macOS)
}
