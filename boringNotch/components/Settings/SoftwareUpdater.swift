//
//  SoftwareUpdater.swift
//  boringNotch
//
//  Created by Richard Kunkli on 09/08/2024.
//

import SwiftUI

/// Opens the releases page. Boring Notch's own update feed would replace this app with the original.
struct CheckForUpdatesView: View {
    @Environment(\.openURL) private var openURL

    var body: some View {
        Button("Check for Updates…") {
            if let url = URL(string: "https://github.com/m3rc1ful/m3rc1ful.notch/releases/latest") {
                openURL(url)
            }
        }
    }
}
