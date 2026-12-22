#!/usr/bin/env python3
"""Forward localhost ports to cloud hosts for Android emulator via adb reverse.

Emulator QEMU NAT (10.0.2.2) is often broken when a host VPN/TUN (e.g. v2rayN)
is active. adb reverse still works, so the guest talks to 127.0.0.1:<port>.

Supports plain HTTP(S) reverse-proxy and WebSocket Upgrade tunneling.
"""

from __future__ import annotations

import argparse
import http.client
import http.server
import select
import socket
import ssl
import sys
import threading
import traceback
from typing import Tuple
from urllib.parse import urlparse

DROP_REQ = {
    "host",
    "content-length",
    "transfer-encoding",
    "connection",
    "accept-encoding",
    "proxy-connection",
}
DROP_RESP = {
    "transfer-encoding",
    "connection",
    "content-encoding",
    "content-length",
    "keep-alive",
}


def _pipe(a: socket.socket, b: socket.socket) -> None:
    try:
        while True:
            r, _, _ = select.select([a, b], [], [], 60)
            if not r:
                break
            for src in r:
                dst = b if src is a else a
                data = src.recv(65536)
                if not data:
                    return
                dst.sendall(data)
    except OSError:
        pass
    finally:
        for s in (a, b):
            try:
                s.shutdown(socket.SHUT_RDWR)
            except OSError:
                pass
            try:
                s.close()
            except OSError:
                pass


class ForwardHandler(http.server.BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"
    upstream_host: str = ""
    upstream_port: int = 443
    use_tls: bool = True

    def log_message(self, fmt: str, *args) -> None:  # noqa: A003
        sys.stderr.write("[proxy %s] %s\n" % (self.upstream_host, fmt % args))
        sys.stderr.flush()

    def _is_websocket(self) -> bool:
        upgrade = (self.headers.get("Upgrade") or "").lower()
        connection = (self.headers.get("Connection") or "").lower()
        return upgrade == "websocket" or "upgrade" in connection and "websocket" in upgrade

    def _tunnel_websocket(self) -> None:
        """Bidirectional raw tunnel after HTTP Upgrade."""
        req_lines = [f"{self.command} {self.path} HTTP/1.1"]
        for key, value in self.headers.items():
            lk = key.lower()
            if lk in {"host", "proxy-connection"}:
                continue
            req_lines.append(f"{key}: {value}")
        req_lines.append(f"Host: {self.upstream_host}")
        req_lines.append("")
        req_lines.append("")
        req_bytes = "\r\n".join(req_lines).encode("latin-1")

        raw = socket.create_connection((self.upstream_host, self.upstream_port), timeout=30)
        if self.use_tls:
            ctx = ssl.create_default_context()
            upstream = ctx.wrap_socket(raw, server_hostname=self.upstream_host)
        else:
            upstream = raw

        upstream.sendall(req_bytes)

        # Read upstream response headers
        buf = b""
        while b"\r\n\r\n" not in buf:
            chunk = upstream.recv(4096)
            if not chunk:
                raise RuntimeError("upstream closed during WS handshake")
            buf += chunk
        header_blob, rest = buf.split(b"\r\n\r\n", 1)
        # Relay status + headers to client as-is (already includes Connection/Upgrade).
        self.connection.sendall(header_blob + b"\r\n\r\n")
        if rest:
            self.connection.sendall(rest)

        status_line = header_blob.split(b"\r\n", 1)[0].decode("latin-1", "replace")
        self.log_message('"%s" WS %s', self.requestline, status_line)

        # From here, BaseHTTPRequestHandler must not touch the socket.
        self.close_connection = True
        client = self.connection
        # Prevent handler finally-block from closing early: tunnel owns sockets.
        t = threading.Thread(target=_pipe, args=(client, upstream), daemon=True)
        t.start()
        t.join()

    def _forward(self) -> None:
        if self._is_websocket():
            try:
                self._tunnel_websocket()
            except Exception as exc:  # noqa: BLE001
                sys.stderr.write(
                    "[proxy %s] WS ERROR %s\n%s\n"
                    % (self.upstream_host, exc, traceback.format_exc())
                )
                sys.stderr.flush()
            return

        try:
            length = int(self.headers.get("Content-Length", "0") or 0)
            body = self.rfile.read(length) if length > 0 else None
            headers = {
                k: v
                for k, v in self.headers.items()
                if k.lower() not in DROP_REQ
            }
            headers["Host"] = self.upstream_host
            headers["Connection"] = "close"
            headers["Accept-Encoding"] = "identity"

            if self.use_tls:
                conn: http.client.HTTPConnection = http.client.HTTPSConnection(
                    self.upstream_host,
                    self.upstream_port,
                    context=ssl.create_default_context(),
                    timeout=30,
                )
            else:
                conn = http.client.HTTPConnection(
                    self.upstream_host, self.upstream_port, timeout=30
                )
            try:
                conn.request(self.command, self.path, body=body, headers=headers)
                resp = conn.getresponse()
                payload = resp.read()
            finally:
                conn.close()

            self.send_response(resp.status, resp.reason)
            for key, value in resp.getheaders():
                if key.lower() in DROP_RESP:
                    continue
                self.send_header(key, value)
            self.send_header("Content-Length", str(len(payload)))
            self.send_header("Connection", "close")
            self.end_headers()
            if self.command != "HEAD" and payload:
                self.wfile.write(payload)
            self.wfile.flush()
        except Exception as exc:  # noqa: BLE001
            sys.stderr.write(
                "[proxy %s] ERROR %s\n%s\n" % (self.upstream_host, exc, traceback.format_exc())
            )
            sys.stderr.flush()
            try:
                msg = ("proxy error: %s" % exc).encode()
                self.send_response(502)
                self.send_header("Content-Type", "text/plain; charset=utf-8")
                self.send_header("Content-Length", str(len(msg)))
                self.send_header("Connection", "close")
                self.end_headers()
                self.wfile.write(msg)
                self.wfile.flush()
            except Exception:  # noqa: BLE001
                pass

    def do_GET(self) -> None:  # noqa: N802
        self._forward()

    def do_POST(self) -> None:  # noqa: N802
        self._forward()

    def do_PUT(self) -> None:  # noqa: N802
        self._forward()

    def do_PATCH(self) -> None:  # noqa: N802
        self._forward()

    def do_DELETE(self) -> None:  # noqa: N802
        self._forward()

    def do_OPTIONS(self) -> None:  # noqa: N802
        self._forward()

    def do_HEAD(self) -> None:  # noqa: N802
        self._forward()


def make_handler(upstream: str):
    parsed = urlparse(upstream)
    host = parsed.hostname or upstream
    port = parsed.port or (443 if parsed.scheme != "http" else 80)
    tls = parsed.scheme != "http"

    class Handler(ForwardHandler):
        upstream_host = host
        upstream_port = port
        use_tls = tls

    return Handler


def serve(bind: Tuple[str, int], upstream: str) -> http.server.ThreadingHTTPServer:
    handler = make_handler(upstream)
    server = http.server.ThreadingHTTPServer(bind, handler)
    server.daemon_threads = True
    thread = threading.Thread(target=server.serve_forever, name=f"proxy-{bind[1]}", daemon=False)
    thread.start()
    print(f"listening http://{bind[0]}:{bind[1]} -> {upstream}", flush=True)
    return server


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--auth-port", type=int, default=18767)
    parser.add_argument("--gateway-port", type=int, default=18768)
    parser.add_argument("--auth-upstream", default="https://auth.liuyidi.me")
    parser.add_argument("--gateway-upstream", default="https://bot.liuyidi.me")
    args = parser.parse_args()

    servers = [
        serve(("127.0.0.1", args.auth_port), args.auth_upstream),
        serve(("127.0.0.1", args.gateway_port), args.gateway_upstream),
    ]
    print("ready", flush=True)
    try:
        threading.Event().wait()
    except KeyboardInterrupt:
        pass
    for s in servers:
        s.shutdown()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
