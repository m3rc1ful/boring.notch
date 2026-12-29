//
//  JSONLineBuffer.swift
//  boringNotch
//

import Foundation

/// Splits a byte stream into lines.
///
/// Works on bytes rather than strings, because a read can end in the middle of a multi-byte character.
struct JSONLineBuffer {
    private var pending = Data()

    /// Adds a chunk and returns the lines it completes, without their line breaks.
    mutating func append(_ chunk: Data) -> [Data] {
        let newline = UInt8(ascii: "\n")
        var lines: [Data] = []
        var start = chunk.startIndex

        while let end = chunk[start...].firstIndex(of: newline) {
            pending.append(chunk[start..<end])
            if !pending.isEmpty { lines.append(pending) }
            pending = Data()
            start = chunk.index(after: end)
        }

        pending.append(chunk[start...])
        return lines
    }
}
