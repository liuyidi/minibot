import Foundation

public struct CreateClientOptions: Sendable {
    public var baseUrl: String
    public var getSecret: (@Sendable () async -> String?)?
    public var getAccessToken: (@Sendable () async -> String?)?
    public var session: URLSession
    public var debug: Bool
    public var reconnect: Bool

    public init(
        baseUrl: String,
        getSecret: (@Sendable () async -> String?)? = nil,
        getAccessToken: (@Sendable () async -> String?)? = nil,
        session: URLSession = .shared,
        debug: Bool = false,
        reconnect: Bool = true
    ) {
        self.baseUrl = baseUrl
        self.getSecret = getSecret
        self.getAccessToken = getAccessToken
        self.session = session
        self.debug = debug
        self.reconnect = reconnect
    }
}

public final class MinibotClient: @unchecked Sendable {
    public let baseUrl: String
    public private(set) var bootstrapInfo: BootstrapResponse?
    public let sessions: SessionsAPI

    public var token: String? {
        let t = tokenBox.token
        return t.isEmpty ? nil : t
    }

    private let options: CreateClientOptions
    private let tokenBox = TokenBox()
    private let stateQueue = DispatchQueue(label: "me.liuyidi.minibot.client")
    private var wsClient: MinibotWsClient?

    public var ws: MinibotWsClient {
        ensureWs()
    }

    public init(options: CreateClientOptions) {
        let trimmed = URLHelpers.trimTrailingSlash(options.baseUrl)
        precondition(!trimmed.isEmpty, "createClient: baseUrl is required")
        self.options = options
        self.baseUrl = trimmed
        let box = tokenBox
        self.sessions = SessionsAPI(
            getBaseUrl: { trimmed },
            getToken: { box.token },
            session: options.session
        )
    }

    @discardableResult
    public func bootstrap() async throws -> BootstrapResponse {
        let secret = await options.getSecret?() ?? ""
        let accessToken = secret.isEmpty ? (await options.getAccessToken?() ?? "") : ""
        let info = try await Bootstrap.fetch(
            baseUrl: baseUrl,
            secret: secret.isEmpty ? nil : secret,
            accessToken: accessToken.isEmpty ? nil : accessToken,
            session: options.session
        )
        let wsUrl = Bootstrap.resolveWsUrl(
            baseUrl: baseUrl,
            token: info.token,
            wsPath: info.wsPath,
            wsUrl: info.wsUrl
        )
        tokenBox.token = info.token
        let existing: MinibotWsClient? = stateQueue.sync {
            bootstrapInfo = info
            if let wsClient {
                return wsClient
            }
            let client = MinibotWsClient(
                url: wsUrl,
                reconnect: options.reconnect,
                debug: options.debug
            )
            wsClient = client
            return nil
        }
        if let existing {
            existing.updateUrl(wsUrl)
        } else {
            ws.setOnReauth { [weak self] in
                guard let self else { return nil }
                do {
                    let again = try await self.bootstrap()
                    return Bootstrap.resolveWsUrl(
                        baseUrl: self.baseUrl,
                        token: again.token,
                        wsPath: again.wsPath,
                        wsUrl: again.wsUrl
                    )
                } catch {
                    return nil
                }
            }
        }
        return info
    }

    @discardableResult
    public func ensureWs() -> MinibotWsClient {
        stateQueue.sync {
            if let wsClient { return wsClient }
            guard let token = token, let bootstrapInfo else {
                preconditionFailure("Call bootstrap() before using client.ws")
            }
            let wsUrl = Bootstrap.resolveWsUrl(
                baseUrl: baseUrl,
                token: token,
                wsPath: bootstrapInfo.wsPath,
                wsUrl: bootstrapInfo.wsUrl
            )
            let client = MinibotWsClient(
                url: wsUrl,
                reconnect: options.reconnect,
                debug: options.debug
            )
            wsClient = client
            return client
        }
    }

    public func health() async throws -> HealthResponse {
        try await Bootstrap.health(baseUrl: baseUrl, session: options.session)
    }
}

public func createClient(_ options: CreateClientOptions) -> MinibotClient {
    MinibotClient(options: options)
}
