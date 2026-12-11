import Foundation

public enum LoadOutcome: Sendable, Equatable {
    /// No data file yet.
    case fresh
    case loaded
    /// The data file could not be decoded; it was moved to `corruptFile` and the backup was loaded instead.
    case restoredFromBackup(corruptFile: URL?)
    /// The data file could not be decoded and there was no usable backup; started empty.
    case resetAfterCorruption(corruptFile: URL?)
}

/// JSON persistence in ~/Library/Application Support/CouponBook.
public struct DataStore: Sendable {
    public var directory: URL

    public init(directory: URL = DataStore.defaultDirectory) {
        self.directory = directory
    }

    public static var defaultDirectory: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/Application Support")
        return base.appendingPathComponent("CouponBook", isDirectory: true)
    }

    public var dataURL: URL { directory.appendingPathComponent("data.json") }
    public var backupURL: URL { directory.appendingPathComponent("data.json.bak") }
    /// A catalog placed here replaces the bundled one.
    public var catalogOverrideURL: URL { directory.appendingPathComponent("catalog.json") }

    public static func makeEncoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        return encoder
    }

    /// Accepts ISO 8601 with or without fractional seconds, "yyyy-MM-dd", and seconds since 1970.
    public static func makeDecoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            if let seconds = try? container.decode(Double.self) {
                return Date(timeIntervalSince1970: seconds)
            }
            let string = try container.decode(String.self)
            if let date = try? Date.ISO8601FormatStyle().parse(string) { return date }
            if let date = try? Date.ISO8601FormatStyle(includingFractionalSeconds: true).parse(string) { return date }
            if let date = DayString.date(from: string, calendar: .couponBook) { return date }
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "无法识别的日期：\(string)")
        }
        return decoder
    }

    public func encode(_ appData: AppData) throws -> Data {
        try Self.makeEncoder().encode(appData)
    }

    public func decode(_ data: Data) throws -> AppData {
        try Self.makeDecoder().decode(AppData.self, from: data)
    }

    /// Writes atomically; the previous file is kept as `data.json.bak`.
    public func save(_ appData: AppData) throws {
        let fileManager = FileManager.default
        try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        let bytes = try encode(appData)
        if let existing = try? Data(contentsOf: dataURL), existing != bytes {
            try? existing.write(to: backupURL, options: .atomic)
        }
        try bytes.write(to: dataURL, options: .atomic)
    }

    /// Throws only when the data file exists but cannot be read, so callers can avoid overwriting it.
    public func load() throws -> (data: AppData, outcome: LoadOutcome) {
        guard FileManager.default.fileExists(atPath: dataURL.path) else { return (.empty, .fresh) }
        let bytes = try Data(contentsOf: dataURL)
        if let appData = try? decode(bytes) { return (appData, .loaded) }

        let moved = quarantineDataFile()
        if let backup = try? Data(contentsOf: backupURL), let appData = try? decode(backup) {
            return (appData, .restoredFromBackup(corruptFile: moved))
        }
        return (.empty, .resetAfterCorruption(corruptFile: moved))
    }

    /// Moves an undecodable data file aside as `data.corrupt-<unix time>.json`.
    private func quarantineDataFile() -> URL? {
        let fileManager = FileManager.default
        let target = directory.appendingPathComponent("data.corrupt-\(Int(Date().timeIntervalSince1970)).json")
        do {
            try fileManager.moveItem(at: dataURL, to: target)
            return target
        } catch {
            return (try? fileManager.copyItem(at: dataURL, to: target)) != nil ? target : nil
        }
    }

    public func export(_ appData: AppData, to url: URL) throws {
        try encode(appData).write(to: url, options: .atomic)
    }

    public func importData(from url: URL) throws -> AppData {
        try decode(Data(contentsOf: url))
    }
}

public enum ErrorText {
    /// Readable description, including the JSON path for decoding errors, e.g. "缺少字段 name（cards[0]）".
    public static func describe(_ error: any Error) -> String {
        guard let decodingError = error as? DecodingError else { return error.localizedDescription }
        func location(_ codingPath: [any CodingKey]) -> String {
            var path = ""
            for key in codingPath {
                if let index = key.intValue, key.stringValue == String(index) || key.stringValue.hasPrefix("Index ") {
                    path += "[\(index)]"
                } else {
                    path += path.isEmpty ? key.stringValue : ".\(key.stringValue)"
                }
            }
            return path.isEmpty ? "" : "（\(path)）"
        }
        switch decodingError {
        case let .dataCorrupted(context):
            return "数据格式错误\(location(context.codingPath))：\(context.debugDescription)"
        case let .keyNotFound(key, context):
            return "缺少字段 \(key.stringValue)\(location(context.codingPath))"
        case let .typeMismatch(_, context), let .valueNotFound(_, context):
            return "字段类型不符\(location(context.codingPath))：\(context.debugDescription)"
        @unknown default:
            return error.localizedDescription
        }
    }
}
