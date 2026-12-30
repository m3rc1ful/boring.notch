//
//  SoftwareUpdater.swift
//  boringNotch
//
//  Created by Richard Kunkli on 09/08/2024.
//

import Defaults
import SwiftUI

/// Updates the app from this fork's GitHub releases, never from the original Boring Notch.
@MainActor
final class SoftwareUpdater: ObservableObject {
    static let shared = SoftwareUpdater()

    @Published private(set) var isBusy = false
    private var schedule: Task<Void, Never>?

    private var installedVersion: String { Bundle.main.releaseVersionNumber ?? "" }

    /// Checks once a day while the app is running.
    func startAutomaticChecks() {
        guard schedule == nil else { return }
        schedule = Task {
            while !Task.isCancelled {
                if Defaults[.automaticallyChecksForUpdates],
                   abs(Defaults[.lastUpdateCheck].timeIntervalSinceNow) > 24 * 60 * 60 {
                    await checkInBackground()
                }
                try? await Task.sleep(for: .seconds(60 * 60))
            }
        }
    }

    func checkNow() async {
        guard !isBusy else { return }
        isBusy = true
        defer { isBusy = false }
        do {
            let release = try await latestRelease()
            if release.isNewer(than: installedVersion) {
                await offer(release)
            } else {
                showAlert("You’re up to date", "m3rc1ful notch \(installedVersion) is the latest version.")
            }
        } catch {
            showAlert("Couldn’t check for updates", error.localizedDescription)
        }
    }

    /// Installs the latest release without asking. The build uses it to test updating.
    func installLatestRelease() async {
        do {
            let release = try await latestRelease()
            guard release.isNewer(than: installedVersion) else {
                NSLog("Update: %@ is not newer than %@", release.version, installedVersion)
                return
            }
            try await install(release)
        } catch {
            NSLog("Update failed: %@", error.localizedDescription)
        }
    }

    private func checkInBackground() async {
        guard !isBusy else { return }
        isBusy = true
        defer { isBusy = false }
        guard let release = try? await latestRelease(), release.isNewer(than: installedVersion) else { return }
        if Defaults[.automaticallyInstallsUpdates] {
            do {
                try await install(release)
                return
            } catch {
                NSLog("Update failed: %@", error.localizedDescription)
            }
        }
        await offer(release)
    }

    private func latestRelease() async throws -> AppRelease {
        var request = URLRequest(url: AppRelease.latestURL, cachePolicy: .reloadIgnoringLocalCacheData)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        let (data, response) = try await URLSession.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        let release = try JSONDecoder().decode(AppRelease.self, from: data)
        Defaults[.lastUpdateCheck] = Date()
        return release
    }

    private func offer(_ release: AppRelease) async {
        let install = showAlert(
            "m3rc1ful notch \(release.version) is available",
            "You have version \(installedVersion). The app restarts after updating.",
            buttons: ["Install and Restart", "Later"]
        )
        guard install else { return }
        do {
            try await self.install(release)
        } catch {
            let openPage = showAlert(
                "Couldn’t install the update",
                "\(error.localizedDescription)\n\nYou can download it from GitHub instead.",
                buttons: ["Open GitHub", "Cancel"]
            )
            if openPage { NSWorkspace.shared.open(AppRelease.pageURL) }
        }
    }

    private func install(_ release: AppRelease) async throws {
        guard let sha256 = release.diskImageSHA256 else { throw UpdateError(message: "The release has no download the app can install.") }
        if let message = await XPCHelperClient.shared.installUpdate(version: release.version, sha256: sha256) {
            throw UpdateError(message: message)
        }
        ApplicationRelauncher.restart()
    }

    /// Returns whether the first button was clicked.
    @discardableResult
    private func showAlert(_ title: String, _ text: String, buttons: [String] = ["OK"]) -> Bool {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = text
        buttons.forEach { alert.addButton(withTitle: $0) }
        NSApp.activate(ignoringOtherApps: true)
        return alert.runModal() == .alertFirstButtonReturn
    }
}

private struct UpdateError: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}

struct CheckForUpdatesView: View {
    @ObservedObject private var updater = SoftwareUpdater.shared

    var body: some View {
        Button("Check for Updates…") {
            Task { await updater.checkNow() }
        }
        .disabled(updater.isBusy)
    }
}

struct UpdaterSettingsView: View {
    @Default(.automaticallyChecksForUpdates) private var checksAutomatically

    var body: some View {
        Section {
            Defaults.Toggle(key: .automaticallyChecksForUpdates) {
                Text("Automatically check for updates")
            }
            Defaults.Toggle(key: .automaticallyInstallsUpdates) {
                Text("Automatically install updates")
            }
                .disabled(!checksAutomatically)
        } header: {
            Text("Software updates")
        }
    }
}
