import Foundation

enum InboundDecoding {
    static func decode(_ data: Data) -> InboundEvent? {
        guard let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let event = obj["event"] as? String
        else { return nil }

        let chatId = obj["chat_id"] as? String
        switch event {
        case "ready":
            guard let chatId else { return nil }
            return .ready(chatId: chatId, clientId: obj["client_id"] as? String)
        case "attached":
            guard let chatId else { return nil }
            return .attached(chatId: chatId)
        case "message":
            guard let chatId else { return nil }
            return .message(
                chatId: chatId,
                text: obj["text"] as? String ?? "",
                kind: obj["kind"] as? String
            )
        case "delta":
            guard let chatId else { return nil }
            return .delta(
                chatId: chatId,
                text: obj["text"] as? String ?? "",
                streamId: obj["stream_id"] as? String
            )
        case "stream_end":
            guard let chatId else { return nil }
            return .streamEnd(
                chatId: chatId,
                streamId: obj["stream_id"] as? String,
                text: obj["text"] as? String
            )
        case "reasoning_delta":
            guard let chatId else { return nil }
            return .reasoningDelta(
                chatId: chatId,
                text: obj["text"] as? String ?? "",
                streamId: obj["stream_id"] as? String
            )
        case "reasoning_end":
            guard let chatId else { return nil }
            return .reasoningEnd(chatId: chatId, streamId: obj["stream_id"] as? String)
        case "turn_end":
            guard let chatId else { return nil }
            let latency: Double?
            if let n = obj["latency_ms"] as? Double {
                latency = n
            } else if let i = obj["latency_ms"] as? Int {
                latency = Double(i)
            } else {
                latency = nil
            }
            return .turnEnd(chatId: chatId, latencyMs: latency)
        case "error":
            return .error(
                chatId: chatId,
                detail: obj["detail"] as? String,
                reason: obj["reason"] as? String
            )
        default:
            let raw = obj.mapValues { AnyCodable($0) }
            return .unknown(event: event, chatId: chatId, raw: raw)
        }
    }
}
