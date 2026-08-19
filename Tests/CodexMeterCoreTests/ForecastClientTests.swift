import Foundation
import Testing
@testable import CodexMeterCore

@Test func forecastSnapshotCarriesSeparateGlobalPrediction() {
    let forecast = ForecastSnapshot(
        updatedAt: .now,
        probability24h: 30,
        probability48h: 50,
        confidence: "medium",
        confidenceNote: "sample",
        lastResetAt: nil,
        ageDays: 5.9,
        officialSignal: nil,
        peakWindowLabel: "11 PM - 2 AM",
        peakWindowTimezone: "UTC",
        modelVersion: "rate-v3",
        baseDailyRate: 0.294
    )

    #expect(forecast.probability24h == 30)
    #expect(forecast.probability48h == 50)
    #expect(forecast.modelVersion == "rate-v3")
    #expect(forecast.estimatedNextResetAt != nil)
}
