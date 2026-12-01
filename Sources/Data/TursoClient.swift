import Foundation

enum TursoValue {
    case null
    case integer(Int64)
    case float(Double)
    case text(String)
    case blob(Data)
}

typealias TursoRow = [TursoValue]

extension Array where Element == TursoValue {
    func longAt(_ index: Int) -> Int64? {
        guard index >= 0, index < count else { return nil }
        if case .integer(let v) = self[index] { return v }
        return nil
    }

    func stringAt(_ index: Int) -> String? {
        guard index >= 0, index < count else { return nil }
        if case .text(let v) = self[index] { return v }
        return nil
    }
}

enum TursoError: LocalizedError {
    case notConfigured(String)
    case http(Int, String)
    case query(String)
    case invalidResponse

    var errorDescription: String? {
        switch self {
        case .notConfigured(let message):
            return message
        case .http(let status, let body):
            return "Turso HTTP API error (\(status)): \(body)"
        case .query(let message):
            return "Turso query error: \(message)"
        case .invalidResponse:
            return "Turso response is invalid."
        }
    }
}

final class TursoClient {
    private let baseURL: String
    private let token: String
    private let session: URLSession

    init(rawURL: String, token: String) {
        let raw = rawURL.trimmingCharacters(in: .whitespacesAndNewlines)
        var withScheme = ""
        if !raw.isEmpty {
            if raw.hasPrefix("http://") || raw.hasPrefix("https://") {
                withScheme = raw
            } else if raw.hasPrefix("libsql://") {
                withScheme = "https://" + String(raw.dropFirst("libsql://".count))
            } else {
                withScheme = "https://" + raw
            }
        }
        while withScheme.hasSuffix("/") { withScheme.removeLast() }
        self.baseURL = withScheme
        self.token = token

        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 10
        config.timeoutIntervalForResource = 20
        self.session = URLSession(configuration: config)
    }

    func execute(_ sql: String, args: [Any?] = []) async throws -> [TursoRow] {
        guard !baseURL.isEmpty, let url = URL(string: baseURL + "/v2/pipeline") else {
            throw TursoError.notConfigured("TURSO_URL belum diatur (Info.plist).")
        }

        var stmt: [String: Any] = ["sql": sql]
        if !args.isEmpty {
            stmt["args"] = args.map { encodeArg($0) }
        }
        let requests: [[String: Any]] = [
            ["type": "execute", "stmt": stmt],
            ["type": "close"]
        ]
        let body: [String: Any] = ["requests": requests]

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 10
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw TursoError.invalidResponse }

        guard (200...299).contains(http.statusCode) else {
            let text = String(data: data, encoding: .utf8) ?? ""
            throw TursoError.http(http.statusCode, text)
        }
        return try parsePipelineResponse(data)
    }

    private func encodeArg(_ value: Any?) -> [String: Any] {
        guard let value = value else { return ["type": "null"] }
        switch value {
        case let v as Int64:
            return ["type": "integer", "value": String(v)]
        case let v as Int:
            return ["type": "integer", "value": String(v)]
        case let v as Double:
            return ["type": "float", "value": v]
        case let v as Float:
            return ["type": "float", "value": Double(v)]
        case let v as Data:
            return ["type": "blob", "value": v.base64EncodedString()]
        default:
            return ["type": "text", "value": String(describing: value)]
        }
    }

    private func parsePipelineResponse(_ data: Data) throws -> [TursoRow] {
        guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw TursoError.invalidResponse
        }
        guard let results = root["results"] as? [Any],
              let first = results.first as? [String: Any] else {
            return []
        }

        if (first["type"] as? String) == "error" {
            let errorObject = first["error"] as? [String: Any]
            let message = (errorObject?["message"] as? String) ?? "unknown error"
            throw TursoError.query(message)
        }

        guard let responseObject = first["response"] as? [String: Any],
              let result = responseObject["result"] as? [String: Any] else {
            return []
        }
        let rowsJson = (result["rows"] as? [Any]) ?? []

        var rows: [TursoRow] = []
        for rowAny in rowsJson {
            guard let cells = rowAny as? [Any] else { continue }
            var row: TursoRow = []
            for cellAny in cells {
                if let cell = cellAny as? [String: Any] {
                    row.append(decodeCell(cell))
                } else {
                    row.append(.null)
                }
            }
            rows.append(row)
        }
        return rows
    }

    private func decodeCell(_ cell: [String: Any]) -> TursoValue {
        let type = cell["type"] as? String
        let raw = cell["value"]
        switch type {
        case "null":
            return .null
        case "integer":
            if let s = raw as? String, let v = Int64(s) { return .integer(v) }
            if let n = raw as? NSNumber { return .integer(n.int64Value) }
            return .null
        case "float":
            if let s = raw as? String, let v = Double(s) { return .float(v) }
            if let n = raw as? NSNumber { return .float(n.doubleValue) }
            return .null
        case "text":
            return .text((raw as? String) ?? "")
        case "blob":
            let s = (raw as? String) ?? ""
            return .blob(Data(base64Encoded: s) ?? Data())
        default:
            return .null
        }
    }
}
