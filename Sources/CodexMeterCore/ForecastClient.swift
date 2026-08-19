import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

public struct ForecastClient: Sendable {
    public let endpoint: URL
    private let session: URLSession

    public init(
        endpoint: URL = URL(string: "https://codex-reset.com/api/forecast")!,
        session: URLSession = .shared
    ) {
        self.endpoint = endpoint
        self.session = session
    }

    public func fetch() async throws -> ForecastSnapshot {
        var request = URLRequest(url: endpoint)
        request.timeoutInterval = 15
        request.cachePolicy = .reloadRevalidatingCacheData
        request.setValue("CodexMeter/0.1", forHTTPHeaderField: "User-Agent")

        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse, 200..<300 ~= http.statusCode else {
            throw URLError(.badServerResponse)
        }
        return try JSONDecoder.codexReset.decode(APIResponse.self, from: data).snapshot
    }
}

private struct APIResponse: Decodable {
    struct Probabilities: Decodable {
        let rounded24h: Int
        let rounded48h: Int

        enum CodingKeys: String, CodingKey {
            case rounded24h = "rounded_24h"
            case rounded48h = "rounded_48h"
        }
    }

    struct TimeWindow: Decodable {
        let label: String
        let timezone: String
    }

    struct Model: Decodable {
        let version: String
        let baseDailyRate: Double?

        enum CodingKeys: String, CodingKey {
            case version
            case baseDailyRate = "base_daily_rate"
        }
    }

    let updatedAt: Date
    let probabilities: Probabilities
    let confidence: String
    let confidenceNote: String?
    let lastResetAt: Date?
    let ageDays: Double?
    let officialSignal: JSONValue?
    let timeWindow: TimeWindow?
    let model: Model?

    enum CodingKeys: String, CodingKey {
        case updatedAt = "updated_at"
        case probabilities, confidence
        case confidenceNote = "confidence_note"
        case lastResetAt = "last_reset_at"
        case ageDays = "age_days"
        case officialSignal = "official_signal"
        case timeWindow = "time_window"
        case model
    }

    var snapshot: ForecastSnapshot {
        ForecastSnapshot(
            updatedAt: updatedAt,
            probability24h: probabilities.rounded24h,
            probability48h: probabilities.rounded48h,
            confidence: confidence,
            confidenceNote: confidenceNote,
            lastResetAt: lastResetAt,
            ageDays: ageDays,
            officialSignal: officialSignal?.displayText,
            peakWindowLabel: timeWindow?.label,
            peakWindowTimezone: timeWindow?.timezone,
            modelVersion: model?.version,
            baseDailyRate: model?.baseDailyRate
        )
    }
}

private enum JSONValue: Decodable {
    case string(String)
    case object([String: JSONValue])
    case array([JSONValue])
    case number(Double)
    case bool(Bool)
    case null

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() { self = .null }
        else if let value = try? container.decode(String.self) { self = .string(value) }
        else if let value = try? container.decode([String: JSONValue].self) { self = .object(value) }
        else if let value = try? container.decode([JSONValue].self) { self = .array(value) }
        else if let value = try? container.decode(Double.self) { self = .number(value) }
        else if let value = try? container.decode(Bool.self) { self = .bool(value) }
        else { throw DecodingError.dataCorruptedError(in: container, debugDescription: "Unsupported JSON value") }
    }

    var displayText: String? {
        switch self {
        case .string(let value): value
        case .null: nil
        case .object(let value): value["label"]?.displayText ?? value["detail"]?.displayText
        default: nil
        }
    }
}

private extension JSONDecoder {
    static var codexReset: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { decoder in
            let value = try decoder.singleValueContainer().decode(String.self)
            let fractional = ISO8601DateFormatter()
            fractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            if let date = fractional.date(from: value) { return date }
            let standard = ISO8601DateFormatter()
            standard.formatOptions = [.withInternetDateTime]
            if let date = standard.date(from: value) { return date }
            throw DecodingError.dataCorruptedError(
                in: try decoder.singleValueContainer(),
                debugDescription: "Invalid ISO-8601 date: \(value)"
            )
        }
        return decoder
    }
}
