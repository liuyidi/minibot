import Foundation

public final class MinibotWsClient: @unchecked Sendable {
    public typealias EventHandler = @Sendable (InboundEvent) -> Void
    public typealias StatusHandler = @Sendable (ConnectionStatus) -> Void
    public typealias ErrorHandler = @Sendable (StreamError) -> Void
    public typealias Unsubscribe = () -> Void

    private let lock = NSLock()
    private var task: URLSessionWebSocketTask?
    private var urlSession: URLSession?
    private var statusHandlers = [UUID: StatusHandler]()
    private var errorHandlers = [UUID: ErrorHandler]()
    private var chatHandlers = [String: [UUID: EventHandler]]()
    private var pendingInboundByChat = [String: [InboundEvent]]()
    private let pendingInboundMax = 2000
    private var knownChats = Set<String>()
    private var sendQueue: [[String: Any]] = []
    private var reconnectAttempts = 0
    private var reconnectWorkItem: DispatchWorkItem?
    private let shouldReconnect: Bool
    private let maxBackoffMs: Int
    private var currentUrl: String
    private var statusValue: ConnectionStatus = .idle
    private var readyChatIdValue: String?
    private var intentionallyClosed = false
    private let debug: Bool
    private var onReauth: (@Sendable () async -> String?)?
    private var pendingNewChat: PendingNewChat?
    private let queue = DispatchQueue(label: "me.liuyidi.minibot.ws")

    private struct PendingNewChat {
        let continuation: CheckedContinuation<String, Error>
        let timeoutWork: DispatchWorkItem
    }

    public var status: ConnectionStatus {
        lock.lock(); defer { lock.unlock() }
        return statusValue
    }

    public var defaultChatId: String? {
        lock.lock(); defer { lock.unlock() }
        return readyChatIdValue
    }

    public init(
        url: String,
        reconnect: Bool = true,
        maxBackoffMs: Int = 15_000,
        debug: Bool = false,
        onReauth: (@Sendable () async -> String?)? = nil
    ) {
        self.currentUrl = url
        self.shouldReconnect = reconnect
        self.maxBackoffMs = maxBackoffMs
        self.debug = debug
        self.onReauth = onReauth
    }

    public func updateUrl(_ url: String) {
        lock.lock()
        currentUrl = url
        lock.unlock()
    }

    public func setOnReauth(_ fn: (@Sendable () async -> String?)?) {
        lock.lock()
        onReauth = fn
        lock.unlock()
    }

    @discardableResult
    public func onStatus(_ handler: @escaping StatusHandler) -> Unsubscribe {
        let id = UUID()
        lock.lock()
        statusHandlers[id] = handler
        let current = statusValue
        lock.unlock()
        handler(current)
        return { [weak self] in
            self?.lock.lock()
            self?.statusHandlers.removeValue(forKey: id)
            self?.lock.unlock()
        }
    }

    @discardableResult
    public func onError(_ handler: @escaping ErrorHandler) -> Unsubscribe {
        let id = UUID()
        lock.lock()
        errorHandlers[id] = handler
        lock.unlock()
        return { [weak self] in
            self?.lock.lock()
            self?.errorHandlers.removeValue(forKey: id)
            self?.lock.unlock()
        }
    }

    @discardableResult
    public func onChat(_ chatId: String, _ handler: @escaping EventHandler) -> Unsubscribe {
        let id = UUID()
        lock.lock()
        var map = chatHandlers[chatId] ?? [:]
        map[id] = handler
        chatHandlers[chatId] = map
        let pending = pendingInboundByChat.removeValue(forKey: chatId) ?? []
        lock.unlock()
        for ev in pending { handler(ev) }
        attach(chatId)
        return { [weak self] in
            guard let self else { return }
            self.lock.lock()
            self.chatHandlers[chatId]?[id] = nil
            if self.chatHandlers[chatId]?.isEmpty == true {
                self.chatHandlers.removeValue(forKey: chatId)
            }
            self.lock.unlock()
        }
    }

    public func connect() {
        lock.lock()
        if task != nil {
            lock.unlock()
            return
        }
        intentionallyClosed = false
        let urlString = currentUrl
        lock.unlock()
        setStatus(.connecting)
        guard let url = URL(string: urlString) else {
            setStatus(.error)
            return
        }
        let session = URLSession(configuration: .default)
        let ws = session.webSocketTask(with: url)
        lock.lock()
        urlSession = session
        task = ws
        lock.unlock()
        ws.resume()
        handleOpen()
        receiveLoop()
    }

    public func close() {
        lock.lock()
        intentionallyClosed = true
        reconnectWorkItem?.cancel()
        reconnectWorkItem = nil
        let ws = task
        task = nil
        let session = urlSession
        urlSession = nil
        lock.unlock()
        ws?.cancel(with: .goingAway, reason: nil)
        session?.invalidateAndCancel()
        setStatus(.closed)
    }

    public func newChat(timeoutMs: Int = 5_000, workspaceScope: WorkspaceScope? = nil) async throws -> String {
        try await withCheckedThrowingContinuation { continuation in
            lock.lock()
            if pendingNewChat != nil {
                lock.unlock()
                continuation.resume(throwing: ApiError(status: 0, message: "newChat already in flight"))
                return
            }
            let timeoutWork = DispatchWorkItem { [weak self] in
                guard let self else { return }
                self.lock.lock()
                let pending = self.pendingNewChat
                self.pendingNewChat = nil
                self.lock.unlock()
                pending?.continuation.resume(throwing: ApiError(status: 0, message: "newChat timed out"))
            }
            pendingNewChat = PendingNewChat(continuation: continuation, timeoutWork: timeoutWork)
            lock.unlock()
            queue.asyncAfter(deadline: .now() + .milliseconds(timeoutMs), execute: timeoutWork)

            var frame: [String: Any] = ["type": "new_chat"]
            if let path = workspaceScope?.path {
                frame["workspace_scope"] = ["path": path]
            }
            queueSend(frame)
        }
    }

    public func attach(_ chatId: String) {
        lock.lock()
        knownChats.insert(chatId)
        let open = task != nil
        lock.unlock()
        if open {
            queueSend(["type": "attach", "chat_id": chatId])
        }
    }

    /// Outbound attachment for WS ``message.media`` (matches WebUI `OutboundMedia`).
    public struct OutboundMedia: Sendable, Equatable {
        public var dataURL: String
        public var name: String?

        public init(dataURL: String, name: String? = nil) {
            self.dataURL = dataURL
            self.name = name
        }
    }

    public func sendMessage(
        _ chatId: String,
        content: String,
        media: [OutboundMedia]? = nil,
        turnId: String? = nil
    ) {
        lock.lock()
        knownChats.insert(chatId)
        lock.unlock()
        var frame: [String: Any] = [
            "type": "message",
            "chat_id": chatId,
            "content": content,
            "webui": true,
        ]
        if let turnId { frame["turn_id"] = turnId }
        if let media, !media.isEmpty {
            frame["media"] = media.map { item -> [String: Any] in
                var dict: [String: Any] = ["data_url": item.dataURL]
                if let name = item.name { dict["name"] = name }
                return dict
            }
        }
        queueSend(frame)
    }

    public func abort(_ chatId: String) {
        queueSend(["type": "abort", "chat_id": chatId])
    }

    public func send(_ frame: [String: Any]) {
        queueSend(frame)
    }

    // MARK: - Internals

    private func setStatus(_ status: ConnectionStatus) {
        lock.lock()
        guard statusValue != status else {
            lock.unlock()
            return
        }
        statusValue = status
        let handlers = Array(statusHandlers.values)
        lock.unlock()
        for h in handlers { h(status) }
    }

    private func handleOpen() {
        setStatus(.open)
        lock.lock()
        reconnectAttempts = 0
        let chats = Array(knownChats)
        let queued = sendQueue
        sendQueue.removeAll()
        lock.unlock()
        for chatId in chats {
            rawSend(["type": "attach", "chat_id": chatId])
        }
        for frame in queued {
            rawSend(frame)
        }
    }

    private func receiveLoop() {
        lock.lock()
        let ws = task
        lock.unlock()
        guard let ws else { return }
        ws.receive { [weak self] result in
            guard let self else { return }
            switch result {
            case let .failure(error):
                if self.debug {
                    print("[minibot ws] receive error:", error.localizedDescription)
                }
                self.handleClose()
            case let .success(message):
                switch message {
                case let .string(text):
                    self.handleMessage(Data(text.utf8))
                case let .data(data):
                    self.handleMessage(data)
                @unknown default:
                    break
                }
                self.receiveLoop()
            }
        }
    }

    private func handleMessage(_ data: Data) {
        guard let parsed = InboundDecoding.decode(data) else {
            if debug { print("[minibot ws] invalid JSON") }
            return
        }
        if debug {
            print("[minibot ws]", parsed)
        }

        switch parsed {
        case let .ready(chatId, _):
            lock.lock()
            readyChatIdValue = chatId
            knownChats.insert(chatId)
            lock.unlock()
            return
        case let .attached(chatId):
            lock.lock()
            knownChats.insert(chatId)
            if let pending = pendingNewChat {
                pending.timeoutWork.cancel()
                pendingNewChat = nil
                lock.unlock()
                pending.continuation.resume(returning: chatId)
            } else {
                lock.unlock()
            }
            dispatch(chatId, parsed)
            return
        case let .error(_, detail, reason):
            if detail == "workspace_scope_rejected" {
                emitError(.workspaceScopeRejected(reason: reason, chatId: parsed.chatId))
            }
            lock.lock()
            if let pending = pendingNewChat {
                pending.timeoutWork.cancel()
                pendingNewChat = nil
                lock.unlock()
                pending.continuation.resume(
                    throwing: ApiError(status: 0, message: detail ?? "server error")
                )
            } else {
                lock.unlock()
            }
        default:
            break
        }

        if let chatId = parsed.chatId {
            dispatch(chatId, parsed)
        }
    }

    private func dispatch(_ chatId: String, _ ev: InboundEvent) {
        lock.lock()
        let handlers = Array((chatHandlers[chatId] ?? [:]).values)
        if handlers.isEmpty {
            var q = pendingInboundByChat[chatId] ?? []
            q.append(ev)
            let over = q.count - pendingInboundMax
            if over > 0 {
                q.removeFirst(over)
            }
            pendingInboundByChat[chatId] = q
            lock.unlock()
            return
        }
        lock.unlock()
        for h in handlers { h(ev) }
    }

    private func handleClose() {
        lock.lock()
        task = nil
        urlSession?.invalidateAndCancel()
        urlSession = nil
        if let pending = pendingNewChat {
            pending.timeoutWork.cancel()
            pendingNewChat = nil
            lock.unlock()
            pending.continuation.resume(throwing: ApiError(status: 0, message: "socket closed"))
        } else {
            lock.unlock()
        }
        lock.lock()
        let closed = intentionallyClosed
        let reconnect = shouldReconnect
        lock.unlock()
        if closed || !reconnect {
            setStatus(.closed)
            return
        }
        scheduleReconnect()
    }

    private func emitError(_ error: StreamError) {
        lock.lock()
        let handlers = Array(errorHandlers.values)
        lock.unlock()
        for h in handlers { h(error) }
    }

    private func scheduleReconnect() {
        setStatus(.reconnecting)
        lock.lock()
        let attempt = reconnectAttempts
        reconnectAttempts += 1
        lock.unlock()
        let delayMs = min(500 * (1 << min(attempt, 5)), maxBackoffMs)
        let work = DispatchWorkItem { [weak self] in
            Task { await self?.reconnect() }
        }
        lock.lock()
        reconnectWorkItem = work
        lock.unlock()
        queue.asyncAfter(deadline: .now() + .milliseconds(delayMs), execute: work)
    }

    private func reconnect() async {
        let reauth: (@Sendable () async -> String?)? = queue.sync {
            lock.lock(); defer { lock.unlock() }
            return onReauth
        }
        if let reauth, let next = await reauth() {
            updateUrl(next)
        }
        connect()
    }

    private func queueSend(_ frame: [String: Any]) {
        lock.lock()
        let open = task != nil && statusValue == .open
        if open {
            lock.unlock()
            rawSend(frame)
            return
        }
        sendQueue.append(frame)
        let needConnect = task == nil
        lock.unlock()
        if needConnect { connect() }
    }

    private func rawSend(_ frame: [String: Any]) {
        lock.lock()
        let ws = task
        lock.unlock()
        guard let ws,
              let data = try? JSONSerialization.data(withJSONObject: frame),
              let text = String(data: data, encoding: .utf8)
        else { return }
        ws.send(.string(text)) { [weak self] error in
            if let error {
                self?.lock.lock()
                self?.sendQueue.append(frame)
                self?.lock.unlock()
                if self?.debug == true {
                    print("[minibot ws] send failed:", error.localizedDescription)
                }
            }
        }
    }
}
