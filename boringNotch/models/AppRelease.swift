//
//  AppRelease.swift
//  boringNotch
//

import Foundation

/// A release of this fork, as GitHub describes it.
struct AppRelease: Decodable, Equatable {
    struct Asset: Decodable, Equatable {
        let name: String
        let digest: String?
    }

    static let latestURL = URL(string: "https://api.github.com/repos/m3rc1ful/boring.notch/releases/latest")!
    static let pageURL = URL(string: "https://github.com/m3rc1ful/boring.notch/releases/latest")!
    static let diskImageName = "m3rc1ful-notch.dmg"

    let tag: String
    let notes: String?
    let assets: [Asset]

    private enum CodingKeys: String, CodingKey {
        case tag = "tag_name"
        case notes = "body"
        case assets
    }

    var version: String {
        tag.hasPrefix("v") ? String(tag.dropFirst()) : tag
    }

    /// The SHA-256 of the disk image, or nil when the release can't be installed from the app.
    var diskImageSHA256: String? {
        let prefix = "sha256:"
        guard let digest = assets.first(where: { $0.name == Self.diskImageName })?.digest,
              digest.hasPrefix(prefix) else { return nil }
        return String(digest.dropFirst(prefix.count))
    }

    func isNewer(than installed: String) -> Bool {
        guard let new = Self.numbers(in: version), let old = Self.numbers(in: installed) else { return false }
        for index in 0..<max(new.count, old.count) {
            let newPart = index < new.count ? new[index] : 0
            let oldPart = index < old.count ? old[index] : 0
            if newPart != oldPart { return newPart > oldPart }
        }
        return false
    }

    private static func numbers(in version: String) -> [Int]? {
        let parts = version.split(separator: ".", omittingEmptySubsequences: false).map { Int($0) }
        return parts.contains(nil) ? nil : parts.compactMap { $0 }
    }
}
