import Foundation

/// Shared protocol types aligned with `packages/minibot-client` / `docs/client-api.md`.

public struct BootstrapResponse: Codable, Sendable, Equatable {
    public var token: String
    public var wsPath: String
    public var expiresIn: Int
    public var modelName: String?
    public var runtimeSurface: String?
    public var wsUrl: String?

    enum CodingKeys: String, CodingKey {
        case token
        case wsPath = "ws_path"
        case expiresIn = "expires_in"
        case modelName = "model_name"
        case runtimeSurface = "runtime_surface"
        case wsUrl = "ws_url"
    }

    public init(
        token: String,
        wsPath: String,
        expiresIn: Int,
        modelName: String? = nil,
        runtimeSurface: String? = nil,
        wsUrl: String? = nil
    ) {
        self.token = token
        self.wsPath = wsPath
        self.expiresIn = expiresIn
        self.modelName = modelName
        self.runtimeSurface = runtimeSurface
        self.wsUrl = wsUrl
    }
}

public struct HealthResponse: Codable, Sendable, Equatable {
    public var status: String
    public var runtime: String?
}

public struct SessionSummary: Codable, Sendable, Identifiable, Equatable, Hashable {
    public var id: String
    public var key: String
    public var title: String
    public var preview: String
    public var workspacePath: String?
    public var createdAt: String?
    public var updatedAt: String?

    enum CodingKeys: String, CodingKey {
        case id, key, title, preview
        case workspacePath = "workspace_path"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }

    public init(
        id: String,
        key: String,
        title: String = "",
        preview: String = "",
        workspacePath: String? = nil,
        createdAt: String? = nil,
        updatedAt: String? = nil
    ) {
        self.id = id
        self.key = key
        self.title = title
        self.preview = preview
        self.workspacePath = workspacePath
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

/// Historical attachment from ``/api/sessions/.../webui-thread`` (`media[]`).
public struct ThreadMediaAttachment: Codable, Sendable, Equatable {
    public var kind: String?
    public var url: String?
    public var name: String?

    public init(kind: String? = nil, url: String? = nil, name: String? = nil) {
        self.kind = kind
        self.url = url
        self.name = name
    }
}

public struct ThreadMessage: Codable, Sendable, Identifiable, Equatable {
    public var id: String
    public var role: String
    public var content: String
    public var kind: String?
    public var reasoning: String?
    public var createdAt: Double?
    public var media: [ThreadMediaAttachment]?

    enum CodingKeys: String, CodingKey {
        case id, role, content, kind, reasoning
        case createdAt
        case media
    }

    public init(
        id: String,
        role: String,
        content: String,
        kind: String? = nil,
        reasoning: String? = nil,
        createdAt: Double? = nil,
        media: [ThreadMediaAttachment]? = nil
    ) {
        self.id = id
        self.role = role
        self.content = content
        self.kind = kind
        self.reasoning = reasoning
        self.createdAt = createdAt
        self.media = media
    }
}

public struct WebuiThreadPayload: Codable, Sendable, Equatable {
    public var schemaVersion: Int?
    public var sessionKey: String?
    public var messages: [ThreadMessage]

    public init(schemaVersion: Int? = nil, sessionKey: String? = nil, messages: [ThreadMessage] = []) {
        self.schemaVersion = schemaVersion
        self.sessionKey = sessionKey
        self.messages = messages
    }
}

public enum ConnectionStatus: String, Sendable, Equatable {
    case idle
    case connecting
    case open
    case reconnecting
    case closed
    case error
}

public struct WorkspaceScope: Codable, Sendable, Equatable {
    public var path: String?

    public init(path: String? = nil) {
        self.path = path
    }
}

public enum StreamError: Error, Sendable, Equatable {
    case messageTooBig
    case workspaceScopeRejected(reason: String?, chatId: String?)
}

/// Inbound multiplex frames. Unknown events decode as `.unknown`.
public enum InboundEvent: Sendable, Equatable {
    case ready(chatId: String, clientId: String?)
    case attached(chatId: String)
    case message(chatId: String, text: String, kind: String?)
    case delta(chatId: String, text: String, streamId: String?)
    case streamEnd(chatId: String, streamId: String?, text: String?)
    case reasoningDelta(chatId: String, text: String, streamId: String?)
    case reasoningEnd(chatId: String, streamId: String?)
    case turnEnd(chatId: String, latencyMs: Double?)
    case error(chatId: String?, detail: String?, reason: String?)
    case unknown(event: String, chatId: String?, raw: [String: AnyCodable])

    public var chatId: String? {
        switch self {
        case let .ready(chatId, _): return chatId
        case let .attached(chatId): return chatId
        case let .message(chatId, _, _): return chatId
        case let .delta(chatId, _, _): return chatId
        case let .streamEnd(chatId, _, _): return chatId
        case let .reasoningDelta(chatId, _, _): return chatId
        case let .reasoningEnd(chatId, _): return chatId
        case let .turnEnd(chatId, _): return chatId
        case let .error(chatId, _, _): return chatId
        case let .unknown(_, chatId, _): return chatId
        }
    }
}

/// Type-erased JSON value for forward-compat unknown WS fields.
public struct AnyCodable: Codable, @unchecked Sendable, Equatable {
    public let value: Any

    public init(_ value: Any) {
        self.value = value
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() {
            value = NSNull()
        } else if let bool = try? container.decode(Bool.self) {
            value = bool
        } else if let int = try? container.decode(Int.self) {
            value = int
        } else if let double = try? container.decode(Double.self) {
            value = double
        } else if let string = try? container.decode(String.self) {
            value = string
        } else if let array = try? container.decode([AnyCodable].self) {
            value = array.map(\.value)
        } else if let dict = try? container.decode([String: AnyCodable].self) {
            value = dict.mapValues(\.value)
        } else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Unsupported JSON")
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch value {
        case is NSNull:
            try container.encodeNil()
        case let bool as Bool:
            try container.encode(bool)
        case let int as Int:
            try container.encode(int)
        case let double as Double:
            try container.encode(double)
        case let string as String:
            try container.encode(string)
        case let array as [Any]:
            try container.encode(array.map(AnyCodable.init))
        case let dict as [String: Any]:
            try container.encode(dict.mapValues(AnyCodable.init))
        default:
            let context = EncodingError.Context(codingPath: container.codingPath, debugDescription: "Unsupported JSON")
            throw EncodingError.invalidValue(value, context)
        }
    }

    public static func == (lhs: AnyCodable, rhs: AnyCodable) -> Bool {
        String(describing: lhs.value) == String(describing: rhs.value)
    }
}
