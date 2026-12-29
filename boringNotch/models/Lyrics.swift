//
//  Lyrics.swift
//  boringNotch
//

import Foundation

struct Lyrics: Equatable {
    struct Line: Equatable {
        var time: Double
        var text: String
    }

    var plain: String = ""
    var synced: [Line] = []
}

/// One search result from LRCLIB.
struct LRCLibResult: Decodable {
    var duration: Double?
    var plainLyrics: String?
    var syncedLyrics: String?

    /// How far apart two versions of the same song can be, in seconds.
    private static let durationTolerance: Double = 3

    /// Nil when there are no lyrics, which is the case for instrumentals.
    var lyrics: Lyrics? {
        let plain = plainLyrics?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let synced = syncedLyrics?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !plain.isEmpty || !synced.isEmpty else { return nil }
        return Lyrics(plain: plain.isEmpty ? synced : plain, synced: LRCParser.parse(synced))
    }

    static func searchURL(title: String, artist: String) -> URL? {
        var components = URLComponents(string: "https://lrclib.net/api/search")
        components?.queryItems = [
            URLQueryItem(name: "track_name", value: title),
            URLQueryItem(name: "artist_name", value: artist),
        ]
        // URLComponents leaves "+" alone, but servers read it as a space.
        let query = components?.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B")
        components?.percentEncodedQuery = query
        return components?.url
    }

    /// Prefers results of the right length, then synced lyrics, then the closest length.
    /// Ties keep the order of the search results. Pass 0 when the song's length is unknown.
    static func bestLyrics(in results: [LRCLibResult], songDuration: Double) -> Lyrics? {
        var best: (lyrics: Lyrics, rank: (Int, Int, Double))?

        for result in results {
            guard let lyrics = result.lyrics else { continue }
            var difference = 0.0
            if songDuration > 0 {
                difference = result.duration.map { abs($0 - songDuration) } ?? .infinity
            }
            let rank = (difference <= durationTolerance ? 0 : 1, lyrics.synced.isEmpty ? 1 : 0, difference)
            if let current = best, current.rank <= rank { continue }
            best = (lyrics, rank)
        }

        return best?.lyrics
    }
}

/// Reads the LRC format, where each line starts with one or more `[mm:ss.xx]` timestamps.
enum LRCParser {
    private static let timestamp = try? NSRegularExpression(
        pattern: #"\G\s*\[(\d{1,3}):(\d{2})(?:[.:](\d{1,3}))?\]"#)

    static func parse(_ lrc: String) -> [Lyrics.Line] {
        guard let timestamp else { return [] }
        var lines: [Lyrics.Line] = []

        for rawLine in lrc.split(whereSeparator: \.isNewline) {
            let line = String(rawLine)
            let text = line as NSString
            let matches = timestamp.matches(in: line, range: NSRange(location: 0, length: text.length))
            guard let last = matches.last else { continue }

            let lyric = text.substring(from: last.range.location + last.range.length)
                .trimmingCharacters(in: .whitespaces)
            guard !lyric.isEmpty else { continue }

            for match in matches {
                let minutes = Double(text.substring(with: match.range(at: 1))) ?? 0
                let seconds = Double(text.substring(with: match.range(at: 2))) ?? 0
                var fraction = 0.0
                if match.range(at: 3).location != NSNotFound {
                    fraction = Double("0." + text.substring(with: match.range(at: 3))) ?? 0
                }
                lines.append(Lyrics.Line(time: minutes * 60 + seconds + fraction, text: lyric))
            }
        }

        return lines.sorted { $0.time < $1.time }
    }
}
