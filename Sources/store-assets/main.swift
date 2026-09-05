import Darwin
import Foundation
import IconGeneratorKit

private let executableName = URL(fileURLWithPath: CommandLine.arguments[0]).lastPathComponent
private let arguments = Array(CommandLine.arguments.dropFirst())

private func printUsage() {
    print("Usage: \(executableName) <image-path>")
    print("Generates macOS and iOS AppIcon.appiconset folders in ./OUTPUT.")
}

private func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data("Error: \(message)\n".utf8))
    FileHandle.standardError.write(Data("Run '\(executableName) --help' for usage.\n".utf8))
    exit(EXIT_FAILURE)
}

if arguments == ["--help"] || arguments == ["-h"] {
    printUsage()
    exit(EXIT_SUCCESS)
}

guard arguments.count == 1 else {
    fail("expected exactly one image path.")
}

let fileManager = FileManager.default
let inputURL = URL(
    fileURLWithPath: arguments[0],
    relativeTo: URL(fileURLWithPath: fileManager.currentDirectoryPath, isDirectory: true)
).standardizedFileURL

var isDirectory: ObjCBool = false
guard fileManager.fileExists(atPath: inputURL.path, isDirectory: &isDirectory), !isDirectory.boolValue else {
    fail("image does not exist: \(inputURL.path)")
}

let outputURL = URL(fileURLWithPath: fileManager.currentDirectoryPath, isDirectory: true)
    .appendingPathComponent("OUTPUT", isDirectory: true)
let macOSURL = outputURL
    .appendingPathComponent("macOS", isDirectory: true)
    .appendingPathComponent("AppIcon.appiconset", isDirectory: true)
let iOSURL = outputURL
    .appendingPathComponent("iOS", isDirectory: true)
    .appendingPathComponent("AppIcon.appiconset", isDirectory: true)

do {
    let generator = try IconGenerator(inputImageURL: inputURL)
    try generator.generateAppIconSet(at: macOSURL, platform: .macOS)
    try generator.generateAppIconSet(at: iOSURL, platform: .iOS)

    print("Generated both icon sets in \(outputURL.path)")
    print("  macOS/AppIcon.appiconset")
    print("  iOS/AppIcon.appiconset")
} catch {
    fail(error.localizedDescription)
}
