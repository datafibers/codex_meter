import Foundation

public struct UsageWindow: Codable, Equatable, Sendable, Identifiable {
    public var id: Int { windowMinutes }
    public let usedPercent: Double
    public let windowMinutes: Int
    public let resetsAt: Date

    public init(usedPercent: Double, windowMinutes: Int, resetsAt: Date) {
        self.usedPercent = usedPercent
        self.windowMinutes = windowMinutes
        self.resetsAt = resetsAt
    }

    public var isExpired: Bool {
        Date.now >= resetsAt
    }

    public var effectiveUsedPercent: Double {
        isExpired ? 0 : usedPercent
    }

    public var remainingPercent: Double {
        max(0, min(100, 100 - effectiveUsedPercent))
    }

    public var kind: Kind {
        switch windowMinutes {
        case ...360: .fiveHour
        case 9_000...11_000: .weekly
        default: .other
        }
    }

    public enum Kind: String, Codable, Sendable {
        case fiveHour
        case weekly
        case other
    }
}

public struct UsageSnapshot: Codable, Equatable, Sendable {
    public let capturedAt: Date
    public let planType: String?
    public let windows: [UsageWindow]
    public let hasCredits: Bool?
    public let creditBalance: String?

    public init(
        capturedAt: Date,
        planType: String?,
        windows: [UsageWindow],
        hasCredits: Bool?,
        creditBalance: String?
    ) {
        self.capturedAt = capturedAt
        self.planType = planType
        self.windows = windows
        self.hasCredits = hasCredits
        self.creditBalance = creditBalance
    }

    public var fiveHour: UsageWindow? { windows.first { $0.kind == .fiveHour } }
    public var weekly: UsageWindow? { windows.first { $0.kind == .weekly } }
}

public struct ForecastSnapshot: Codable, Equatable, Sendable {
    public let updatedAt: Date
    public let probability24h: Int
    public let probability48h: Int
    public let confidence: String
    public let confidenceNote: String?
    public let lastResetAt: Date?
    public let ageDays: Double?
    public let officialSignal: String?
    public let peakWindowLabel: String?
    public let peakWindowTimezone: String?
    public let modelVersion: String?
    public let baseDailyRate: Double?

    public init(
        updatedAt: Date,
        probability24h: Int,
        probability48h: Int,
        confidence: String,
        confidenceNote: String?,
        lastResetAt: Date?,
        ageDays: Double?,
        officialSignal: String?,
        peakWindowLabel: String?,
        peakWindowTimezone: String?,
        modelVersion: String?,
        baseDailyRate: Double? = nil
    ) {
        self.updatedAt = updatedAt
        self.probability24h = probability24h
        self.probability48h = probability48h
        self.confidence = confidence
        self.confidenceNote = confidenceNote
        self.lastResetAt = lastResetAt
        self.ageDays = ageDays
        self.officialSignal = officialSignal
        self.peakWindowLabel = peakWindowLabel
        self.peakWindowTimezone = peakWindowTimezone
        self.modelVersion = modelVersion
        self.baseDailyRate = baseDailyRate
    }

    /// A rough median wait based on the forecast model's daily event rate.
    /// This is deliberately presented as a guess, never an official time.
    public var estimatedNextResetAt: Date? {
        guard let baseDailyRate, baseDailyRate > 0 else { return nil }
        let medianWaitDays = log(2) / baseDailyRate
        return updatedAt.addingTimeInterval(medianWaitDays * 86_400)
    }
}

public struct DashboardSnapshot: Codable, Equatable, Sendable {
    public let usage: UsageSnapshot?
    public let forecast: ForecastSnapshot?
    public let refreshedAt: Date

    public init(usage: UsageSnapshot?, forecast: ForecastSnapshot?, refreshedAt: Date = .now) {
        self.usage = usage
        self.forecast = forecast
        self.refreshedAt = refreshedAt
    }
}
