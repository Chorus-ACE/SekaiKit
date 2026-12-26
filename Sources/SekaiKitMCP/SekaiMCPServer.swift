import Foundation
import MCP
import SekaiKit

/// A read-only MCP adapter. Each query requires an explicit game region.
public actor SekaiMCPServer {
    public typealias Loader = @Sendable (SekaiMCPCollection, SekaiLocale) async throws -> [SekaiMCPRecord]
    private let loader: Loader

    public init(loader: @escaping Loader = SekaiMCPDataSource.load) {
        self.loader = loader
    }

    /// Registers handlers before the transport starts. The caller owns the server lifecycle.
    public func makeServer() async -> Server {
        let server = Server(name: "SekaiKit", version: "1.0.0")
        await server.addTool(Self.regions, arguments: [String: Value].self, output: Value.self) { args, _ in
            guard args.isEmpty else { throw MCPError.invalidParams("Unexpected argument") }
            return .object(["regions": .array(SekaiLocale.allCases.map { .string($0.rawValue) })])
        }
        await server.addTool(Self.search, arguments: Search.self, output: Value.self) { [loader] request, _ in
            let records = try await request.source.load(using: loader)
            let query = request.query
            let matches = records.filter {
                query.isEmpty || String($0.id) == query || ($0.name?.range(of: query, options: [.caseInsensitive, .diacriticInsensitive]) != nil)
            }.sorted { $0.id < $1.id }
            let page = matches.dropFirst(request.offset).prefix(request.limit)
            let offset = request.offset
            let next = offset < matches.count && page.count < matches.count - offset ? offset + page.count : nil
            return .object([
                "collection": .string(request.source.collection.rawValue), "locale": .string(request.source.locale.rawValue), "total": .int(matches.count),
                "nextOffset": next.map(Value.int) ?? .null,
                "records": .array(page.map { .object(["id": .int($0.id), "name": $0.name.map(Value.string) ?? .null]) })
            ])
        }
        await server.addTool(Self.get, arguments: Detail.self, output: Value.self) { [loader] request, _ in
            let source = request.source
            let records = try await source.load(using: loader)
            guard let record = records.first(where: { $0.id == request.id }) else {
                throw QueryError(message: "Record \(request.id) is not available in \(source.collection.rawValue) for \(source.locale.rawValue).")
            }
            return .object(["collection": .string(source.collection.rawValue), "locale": .string(source.locale.rawValue), "record": record.data])
        }
        return server
    }

    // Direct callers use the same SDK registry and validation as transport clients.
    private var localServer: Server?

    public func callTool(name: String, arguments: [String: Value]) async throws -> CallTool.Result {
        if localServer == nil { localServer = await makeServer() }
        guard let localServer else { throw MCPError.internalError("Missing tool registry") }
        return try await localServer.callRegisteredTool(
            .init(name: name, arguments: arguments),
            context: .init(requestID: .string(UUID().uuidString), method: CallTool.name)
        )
    }

    public static let tools = [regions, search, get]

    private static let collection: Value = .object(["type": "string", "enum": .array(SekaiMCPCollection.allCases.map { .string($0.rawValue) })])
    private static let locale: Value = .object(["type": "string", "enum": .array(SekaiLocale.allCases.map { .string($0.rawValue) })])
    private static func schema(_ properties: [String: Value], required: [String]) -> Value {
        .object(["type": "object", "properties": .object(properties), "required": .array(required.map { .string($0) }), "additionalProperties": false])
    }
    private static let regions = Tool(name: "sekai_list_regions", description: "List supported Project SEKAI game regions. Regions have independent availability, dates and translations.", inputSchema: schema([:], required: []), annotations: [.readOnly, .nonDestructive, .idempotent, .openWorld])
    private static let search = Tool(name: "sekai_search", description: "Search a regional collection by name or exact ID. Empty query lists records. Results are ID-ordered summaries; use sekai_get for details. No cross-region fallback.", inputSchema: schema([
        "collection": collection, "locale": locale,
        "query": .object(["type": "string", "maxLength": 256]),
        "offset": .object(["type": "integer", "minimum": 0]),
        "limit": .object(["type": "integer", "minimum": 1, "maximum": 100])
    ], required: ["collection", "locale"]), annotations: [.readOnly, .nonDestructive, .idempotent, .openWorld])
    private static let get = Tool(name: "sekai_get", description: "Get the complete SekaiKit Codable record by ID in a specific region. Dates are ISO 8601; localized fields retain SekaiKit's Codable structure. No cross-region fallback.", inputSchema: schema([
        "collection": collection, "locale": locale,
        "id": .object(["type": "integer", "minimum": 1])
    ], required: ["collection", "locale", "id"]), annotations: [.readOnly, .nonDestructive, .idempotent, .openWorld])

    private struct QueryError: LocalizedError {
        let message: String
        var errorDescription: String? { message }
    }

    private struct Source: Sendable {
        let collection: SekaiMCPCollection
        let locale: SekaiLocale

        init(_ args: [String: Value], allowing keys: Set<String>) throws {
            guard Set(args.keys).isSubset(of: keys.union(["collection", "locale"])) else {
                throw MCPError.invalidParams("Unexpected argument")
            }
            guard let collection = args["collection"]?.stringValue.flatMap(SekaiMCPCollection.init(rawValue:)),
                  let locale = args["locale"]?.stringValue.flatMap(SekaiLocale.init(rawValue:)) else {
                throw MCPError.invalidParams("A supported collection and locale (jp, en, tw, cn, kr) are required")
            }
            self.collection = collection
            self.locale = locale
        }

        func load(using loader: Loader) async throws -> [SekaiMCPRecord] {
            try Task.checkCancellation()
            do {
                let records = try await loader(collection, locale)
                try Task.checkCancellation()
                return records
            } catch is CancellationError {
                throw CancellationError()
            } catch {
                throw QueryError(message: "Data query failed: \(error.localizedDescription)")
            }
        }
    }

    private struct Detail: Decodable, Sendable {
        let source: Source
        let id: Int

        init(from decoder: Decoder) throws {
            let args = try [String: Value](from: decoder)
            source = try Source(args, allowing: ["id"])
            id = try integer(args, "id", default: nil, range: 1...Int.max)
        }
    }

    private struct Search: Decodable, Sendable {
        let source: Source
        let query: String
        let offset: Int
        let limit: Int

        init(from decoder: Decoder) throws {
            let args = try [String: Value](from: decoder)
            source = try Source(args, allowing: ["query", "offset", "limit"])
            offset = try integer(args, "offset", default: 0, range: 0...Int.max)
            limit = try integer(args, "limit", default: 20, range: 1...100)
            guard case .string(let text) = args["query"] ?? .string(""), text.count <= 256 else {
                throw MCPError.invalidParams("query must be a string of at most 256 characters")
            }
            query = text.trimmingCharacters(in: .whitespacesAndNewlines)
        }
    }

    private static func integer(_ arguments: [String: Value], _ key: String, default fallback: Int?, range: ClosedRange<Int>) throws -> Int {
        guard let value = arguments[key] else {
            if let fallback { return fallback }
            throw MCPError.invalidParams("\(key) is required")
        }
        guard case .int(let number) = value, range.contains(number) else {
            throw MCPError.invalidParams("\(key) must be an integer in \(range)")
        }
        return number
    }
}
