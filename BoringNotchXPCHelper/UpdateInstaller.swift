//
//  UpdateInstaller.swift
//  BoringNotchXPCHelper
//

import CryptoKit
import Foundation

/// Replaces the app with a release of this fork. It runs in the helper because the app is sandboxed.
///
/// The download address is fixed here, so no other project's app can be installed through it.
enum UpdateInstaller {
    private static let downloads = "https://github.com/m3rc1ful/boring.notch/releases/download"
    private static let diskImageName = "m3rc1ful-notch.dmg"
    private static let appName = "m3rc1ful notch.app"

    struct Failure: LocalizedError {
        let errorDescription: String?
        init(_ description: String) { errorDescription = description }
    }

    static func install(version: String, sha256: String) async throws {
        guard version.range(of: #"^[0-9]+(\.[0-9]+)*$"#, options: .regularExpression) != nil,
              let url = URL(string: "\(downloads)/v\(version)/\(diskImageName)") else {
            throw Failure("The release has an unexpected version number.")
        }

        // The helper is at <app>/Contents/XPCServices/<helper>.xpc
        let appURL = Bundle.main.bundleURL
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        guard appURL.pathExtension == "app", let installed = Bundle(url: appURL)?.bundleIdentifier else {
            throw Failure("The installed app could not be found.")
        }

        let files = FileManager.default
        let work = files.temporaryDirectory.appendingPathComponent("update-\(UUID().uuidString)")
        try files.createDirectory(at: work, withIntermediateDirectories: true)
        defer { try? files.removeItem(at: work) }

        let (download, response) = try await URLSession.shared.download(from: url)
        let diskImage = work.appendingPathComponent(diskImageName)
        try files.moveItem(at: download, to: diskImage)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {
            throw Failure("The update could not be downloaded.")
        }
        let digest = SHA256.hash(data: try Data(contentsOf: diskImage))
            .map { String(format: "%02x", $0) }.joined()
        guard digest == sha256.lowercased() else {
            throw Failure("The download is damaged.")
        }

        let volume = work.appendingPathComponent("volume")
        try files.createDirectory(at: volume, withIntermediateDirectories: true)
        try run("/usr/bin/hdiutil", "attach", diskImage.path, "-nobrowse", "-readonly", "-noautoopen", "-mountpoint", volume.path)
        defer { try? run("/usr/bin/hdiutil", "detach", volume.path, "-force") }

        // Copied to the app's own disk first, so that the swap itself is a quick rename.
        let staging = try files.url(for: .itemReplacementDirectory, in: .userDomainMask, appropriateFor: appURL, create: true)
        defer { try? files.removeItem(at: staging) }
        let newApp = staging.appendingPathComponent(appName)
        try run("/usr/bin/ditto", volume.appendingPathComponent(appName).path, newApp.path)

        // Gatekeeper blocks quarantined apps without an Apple developer certificate. The checksum was checked above.
        try? run("/usr/bin/xattr", "-dr", "com.apple.quarantine", newApp.path)
        try run("/usr/bin/codesign", "--verify", "--deep", "--strict", newApp.path)
        let info = NSDictionary(contentsOf: newApp.appendingPathComponent("Contents/Info.plist"))
        guard info?["CFBundleIdentifier"] as? String == installed,
              info?["CFBundleShortVersionString"] as? String == version else {
            throw Failure("The download is not the expected app.")
        }

        do {
            _ = try files.replaceItemAt(appURL, withItemAt: newApp, options: .usingNewMetadataOnly)
        } catch {
            throw Failure("""
                macOS didn’t allow the app to be replaced. Check that m3rc1ful notch is allowed in \
                System Settings → Privacy & Security → App Management, then try again.

                \(error.localizedDescription)
                """)
        }
    }

    private static func run(_ tool: String, _ arguments: String...) throws {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: tool)
        process.arguments = arguments
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        try process.run()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else {
            throw Failure("The update could not be prepared (\(URL(fileURLWithPath: tool).lastPathComponent)).")
        }
    }
}
