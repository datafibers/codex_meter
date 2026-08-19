import Foundation
import Testing
@testable import CodexMeterCore

@Test func parsesPrimaryAndSecondaryWindows() throws {
    let line = #"{"timestamp":"2026-08-18T22:49:54.185Z","type":"event_msg","payload":{"type":"token_count","info":{"total_token_usage":{"total_tokens":1000}},"rate_limits":{"limit_id":"codex","primary":{"used_percent":90.0,"window_minutes":10080,"resets_at":1787196867},"secondary":{"used_percent":25,"window_minutes":300,"resets_at":1787200000},"credits":{"has_credits":false,"balance":"0"},"plan_type":"prolite"}}}"#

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

@Test func ignoresExperimentalLimitBuckets() {
    let line = #"{"timestamp":"2026-08-18T22:49:54.185Z","payload":{"type":"token_count","rate_limits":{"limit_id":"codex_bengalfox","primary":{"used_percent":0,"window_minutes":10080,"resets_at":1787707195}}}}"#
    #expect(CodexUsageReader.parse(line: line) == nil)
}

@Test func readsLatestUsageLineFromFileTail() throws {
    let directory = FileManager.default.temporaryDirectory
        .appendingPathComponent(UUID().uuidString, isDirectory: true)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: directory) }
    let file = directory.appendingPathComponent("session.jsonl")
    let old = #"{"timestamp":"2026-08-18T20:00:00.000Z","payload":{"type":"token_count","rate_limits":{"limit_id":"codex","primary":{"used_percent":10,"window_minutes":10080,"resets_at":1787196867}}}}"#
    let newestSubscription = #"{"timestamp":"2026-08-18T22:00:00.000Z","payload":{"type":"token_count","rate_limits":{"limit_id":"codex","primary":{"used_percent":88,"window_minutes":10080,"resets_at":1787196867}}}}"#
    let newerExperiment = #"{"timestamp":"2026-08-18T22:01:00.000Z","payload":{"type":"token_count","rate_limits":{"limit_id":"codex_bengalfox","primary":{"used_percent":0,"window_minutes":10080,"resets_at":1787707195}}}}"#
    try Data("\(old)\n\(newestSubscription)\n\(newerExperiment)\n".utf8).write(to: file)

    let parsed = try CodexUsageReader().latest(inJSONLFile: file)
    let snapshot = try #require(parsed)
    #expect(snapshot.weekly?.usedPercent == 88)
}
