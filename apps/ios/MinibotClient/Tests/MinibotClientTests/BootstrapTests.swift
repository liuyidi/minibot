import XCTest
@testable import MinibotClient

final class BootstrapTests: XCTestCase {
    func testResolveWsUrlFromHttpBase() {
        let url = Bootstrap.resolveWsUrl(
            baseUrl: "http://127.0.0.1:8766/",
            token: "abc",
            wsPath: "/ws"
        )
        XCTAssertEqual(url, "ws://127.0.0.1:8766/ws?token=abc")
    }

    func testResolveWsUrlFromHttpsBase() {
        let url = Bootstrap.resolveWsUrl(
            baseUrl: "https://bot.liuyidi.me",
            token: "tok",
            wsPath: "ws"
        )
        XCTAssertEqual(url, "wss://bot.liuyidi.me/ws?token=tok")
    }

    func testResolveWsUrlPrefersServerWsUrl() {
        let url = Bootstrap.resolveWsUrl(
            baseUrl: "https://bot.liuyidi.me",
            token: "t",
            wsPath: "/ws",
            wsUrl: "wss://edge.example/ws"
        )
        XCTAssertEqual(url, "wss://edge.example/ws?token=t")
    }

    func testTrimTrailingSlashPreservesScheme() {
        XCTAssertEqual(URLHelpers.trimTrailingSlash("https://bot.liuyidi.me/"), "https://bot.liuyidi.me")
    }

    func testSessionKeyNormalize() {
        XCTAssertEqual(SessionKey.normalize("abc"), "websocket:abc")
        XCTAssertEqual(SessionKey.normalize("websocket:abc"), "websocket:abc")
        XCTAssertEqual(SessionKey.bareId("websocket:abc"), "abc")
    }

    func testInboundDeltaDecode() throws {
        let json = #"{"event":"delta","chat_id":"c1","text":"hi","stream_id":"s1"}"#
        let ev = InboundDecoding.decode(Data(json.utf8))
        guard case let .delta(chatId, text, streamId) = ev else {
            return XCTFail("expected delta")
        }
        XCTAssertEqual(chatId, "c1")
        XCTAssertEqual(text, "hi")
        XCTAssertEqual(streamId, "s1")
    }

    func testBootstrapResponseCodable() throws {
        let json = """
        {"token":"t1","ws_path":"/ws","expires_in":3600,"model_name":"demo","runtime_surface":"minibot"}
        """
        let info = try JSONDecoder().decode(BootstrapResponse.self, from: Data(json.utf8))
        XCTAssertEqual(info.token, "t1")
        XCTAssertEqual(info.wsPath, "/ws")
        XCTAssertEqual(info.expiresIn, 3600)
        XCTAssertEqual(info.modelName, "demo")
    }
}
