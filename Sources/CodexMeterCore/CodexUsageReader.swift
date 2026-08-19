import Foundation

public enum CodexUsageReaderError: LocalizedError, Equatable {
    case sessionsDirectoryMissing
    case noUsageData

    public var errorDescription: String? {
        switch self {
        case .sessionsDirectoryMissing:
            "找不到 Codex sessions 文件夹"
        case .noUsageData:
            "尚未在 Codex session 中找到用量数据"
        }
    }
}

public struct CodexUsageReader {
    private let fileManager: FileManager
    private let maxFilesToInspect: Int

    public init(fileManager: FileManager = .default, maxFilesToInspect: Int = 24) {
        self.fileManager = fileManager
        self.maxFilesToInspect = maxFilesToInspect
    }

    public func latest(in sessionsDirectory: URL) throws -> UsageSnapshot {
        guard fileManager.fileExists(atPath: sessionsDirectory.path) else {
            throw CodexUsageReaderError.sessionsDirectoryMissing
        }

        let keys: [URLResourceKey] = [.isRegularFileKey, .contentModificationDateKey]
        guard let enumerator = fileManager.enumerator(
            at: sessionsDirectory,
            includingPropertiesForKeys: keys,
            options: [.skipsHiddenFiles, .skipsPackageDescendants]
        ) else {
            throw CodexUsageReaderError.noUsageData
        }

        let files = enumerator.compactMap { $0 as? URL }
            .filter { $0.pathExtension == "jsonl" }
            .compactMap { url -> (URL, Date)? in
                guard let values = try? url.resourceValues(forKeys: Set(keys)),
                      values.isRegularFile == true else { return nil }
                return (url, values.contentModificationDate ?? .distantPast)
            }
            .sorted { $0.1 > $1.1 }
            .prefix(maxFilesToInspect)

        var newest: UsageSnapshot?
        for (url, _) in files {
            guard let candidate = try latest(inJSONLFile: url) else { continue }
            if newest == nil || candidate.capturedAt > newest!.capturedAt {
                newest = candidate
            }
        }

        guard let newest else { throw CodexUsageReaderError.noUsageData }
        return newest
    }

    public func latest(inJSONLFile url: URL) throws -> UsageSnapshot? {
        for line in try TailReader.lines(from: url, maximumBytes: 4 * 1_024 * 1_024) {
            if let snapshot = Self.parse(line: line) {
                return snapshot
            }
        }
        return nil
    }

    public static func parse(line: String) -> UsageSnapshot? {
        guard let data = line.data(using: .utf8),
              let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let payload = root["payload"] as? [String: Any],
              payload["type"] as? String == "token_count" else {
            return nil
        }

        // Current Codex writes rate_limits beside info. Keep the nested fallback
        // for older/alternate clients that wrapped it inside info.
        let info = payload["info"] as? [String: Any]
        guard let limits = (payload["rate_limits"] as? [String: Any])
            ?? (info?["rate_limits"] as? [String: Any]) else { return nil }
        guard (limits["limit_id"] as? String) == "codex" else {
            return nil
        }

        var windows: [UsageWindow] = []
        for key in ["primary", "secondary"] {
            guard let value = limits[key] as? [String: Any],
                  let usedPercent = number(value["used_percent"]),
                  let windowMinutes = integer(value["window_minutes"]),
                  let resetSeconds = number(value["resets_at"]) else { continue }
            windows.append(UsageWindow(
                usedPercent: usedPercent,
                windowMinutes: windowMinutes,
                resetsAt: Date(timeIntervalSince1970: resetSeconds)
            ))
        }

        guard !windows.isEmpty else { return nil }
        let credits = limits["credits"] as? [String: Any]
        let timestampFormatter = ISO8601DateFormatter()
        timestampFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return UsageSnapshot(
            capturedAt: timestampFormatter.date(from: root["timestamp"] as? String ?? "") ?? .distantPast,
            planType: limits["plan_type"] as? String,
            windows: windows,
            hasCredits: credits?["has_credits"] as? Bool,
            creditBalance: credits?["balance"] as? String
        )
    }

    private static func number(_ value: Any?) -> Double? {
        if let value = value as? NSNumber { return value.doubleValue }
        if let value = value as? String { return Double(value) }
        return nil
    }

    private static func integer(_ value: Any?) -> Int? {
        guard let number = number(value) else { return nil }
        return Int(number)
    }
}

private enum TailReader {
    static func lines(from url: URL, maximumBytes: Int) throws -> [String] {
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }

        let end = try handle.seekToEnd()
        let byteCount = min(UInt64(maximumBytes), end)
        try handle.seek(toOffset: end - byteCount)
        let data = try handle.readToEnd() ?? Data()
        var text = String(decoding: data, as: UTF8.self)
        if byteCount < end, let firstNewline = text.firstIndex(of: "\n") {
            text.removeSubrange(text.startIndex...firstNewline)
        }
        return text.split(separator: "\n", omittingEmptySubsequences: true)
            .reversed()
            .map(String.init)
    }
}
