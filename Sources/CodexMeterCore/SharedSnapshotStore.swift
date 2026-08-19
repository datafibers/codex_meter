import Foundation

public struct SharedSnapshotStore: Sendable {
    public static let appGroup = "U4UX786NAL.com.willdu.CodexMeter"
    public static let filename = "dashboard.json"

    public let directory: URL

    public init(directory: URL) {
        self.directory = directory
    }

    public static func defaultStore(fileManager: FileManager = .default) -> SharedSnapshotStore {
        if let containerURL = fileManager.containerURL(
            forSecurityApplicationGroupIdentifier: appGroup
        ) {
            return SharedSnapshotStore(directory: containerURL)
        }
        let appSupport = fileManager.urls(
            for: .applicationSupportDirectory,
            in: .userDomainMask
        ).first ?? fileManager.temporaryDirectory
        let dir = appSupport.appendingPathComponent("CodexMeter", isDirectory: true)
        return SharedSnapshotStore(directory: dir)
    }

    public static func appGroupStore(fileManager: FileManager = .default) -> SharedSnapshotStore? {
        return defaultStore(fileManager: fileManager)
    }

    public func save(_ snapshot: DashboardSnapshot) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let data = try JSONEncoder.snapshot.encode(snapshot)
        try data.write(to: directory.appendingPathComponent(Self.filename), options: .atomic)
    }

    public func load() throws -> DashboardSnapshot {
        let data = try Data(contentsOf: directory.appendingPathComponent(Self.filename))
        return try JSONDecoder.snapshot.decode(DashboardSnapshot.self, from: data)
    }
}

private extension JSONEncoder {
    static var snapshot: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }
}

private extension JSONDecoder {
    static var snapshot: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}
