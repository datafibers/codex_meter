import Foundation
import Testing
@testable import CodexMeterCore

@Test func parsesPrimaryAndSecondaryWindows() throws {
    let futureReset = Int(Date.now.addingTimeInterval(86400 * 5).timeIntervalSince1970)
    let line = #"{"timestamp":"2026-08-18T22:49:54.185Z","type":"event_msg","payload":{"type":"token_count","info":{"total_token_usage":{"total_tokens":1000}},"rate_limits":{"limit_id":"codex","primary":{"used_percent":90.0,"window_minutes":10080,"resets_at":\#(futureReset)},"secondary":{"used_percent":25,"window_minutes":300,"resets_at":\#(futureReset)},"credits":{"has_credits":false,"balance":"0"},"plan_type":"prolite"}}}"#

    let snapshot = try #require(CodexUsageReader.parse(line: line))
    #expect(snapshot.planType == "prolite")
    #expect(snapshot.weekly?.usedPercent == 90)
    #expect(snapshot.weekly?.remainingPercent == 10)
    #expect(snapshot.fiveHour?.usedPercent == 25)
    #expect(snapshot.fiveHour?.remainingPercent == 75)
}

@Test func ignoresUnrelatedEvents() {
    let line = #"{"timestamp":"2026-08-18T22:49:54.185Z","payload":{"type":"message","info":{}}}"#
    #expect(CodexUsageReader.parse(line: line) == nil)
}

@Test func ignoresNonCodexLimitBuckets() {
    let line = #"{"timestamp":"2026-08-18T22:49:54.185Z","payload":{"type":"token_count","rate_limits":{"limit_id":"premium"}}}"#
    #expect(CodexUsageReader.parse(line: line) == nil)
}

@Test func ignoresModelSpecificAndExperimentalLimitBuckets() {
    let line = #"{"timestamp":"2026-08-20T03:52:55.724Z","payload":{"type":"token_count","rate_limits":{"limit_id":"codex_bengalfox","limit_name":"GPT-5.3-Codex-Spark","primary":{"used_percent":0,"window_minutes":300,"resets_at":1787215906},"secondary":{"used_percent":0,"window_minutes":10080,"resets_at":1787802706}}}}"#
    #expect(CodexUsageReader.parse(line: line) == nil)
}

@Test func readsLatestUsageLineFromFileTail() throws {
    let directory = FileManager.default.temporaryDirectory
        .appendingPathComponent(UUID().uuidString, isDirectory: true)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: directory) }
    let file = directory.appendingPathComponent("session.jsonl")
    let futureReset = Int(Date.now.addingTimeInterval(86400 * 5).timeIntervalSince1970)
    let old = #"{"timestamp":"2026-08-18T20:00:00.000Z","payload":{"type":"token_count","rate_limits":{"limit_id":"codex","primary":{"used_percent":10,"window_minutes":10080,"resets_at":\#(futureReset)}}}}"#
    let newestSubscription = #"{"timestamp":"2026-08-18T22:00:00.000Z","payload":{"type":"token_count","rate_limits":{"limit_id":"codex","primary":{"used_percent":88,"window_minutes":10080,"resets_at":\#(futureReset)}}}}"#
    let newerModelUsage = #"{"timestamp":"2026-08-18T22:01:00.000Z","payload":{"type":"token_count","rate_limits":{"limit_id":"codex_bengalfox","primary":{"used_percent":0,"window_minutes":10080,"resets_at":\#(futureReset)}}}}"#
    try Data("\(old)\n\(newestSubscription)\n\(newerModelUsage)\n".utf8).write(to: file)

    let parsed = try CodexUsageReader().latest(inJSONLFile: file)
    let snapshot = try #require(parsed)
    #expect(snapshot.weekly?.usedPercent == 88)
    #expect(snapshot.weekly?.remainingPercent == 12)
}

@Test func autoExpiresUsageWhenResetTimePassed() {
    let pastReset = Date.now.addingTimeInterval(-600) // 10 mins ago
    let window = UsageWindow(usedPercent: 95, windowMinutes: 10080, resetsAt: pastReset)
    #expect(window.isExpired == true)
    #expect(window.effectiveUsedPercent == 0)
    #expect(window.remainingPercent == 100)
}
