"""Expose only the living room media operations to their WireGuard clients."""

import json
import sys
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from threading import Lock

from kodi import play, rpc
from power import KodiPower, MediaError, Television, wait_for


def playback_request(body):
    try:
        request = json.loads(body)
    except (ValueError, UnicodeError) as error:
        raise ValueError("Expected a JSON argument list") from error
    if not isinstance(request, list) or not all(isinstance(arg, str) and arg.strip() for arg in request):
        raise ValueError("Expected a JSON argument list")
    match request:
        case ["movie", title]:
            return "movie", (title.strip(),)
        case ["movie", title, year] if year.isascii() and year.isdecimal() and len(year) == 4:
            return "movie", (title.strip(), int(year))
        case ["episode", show, season, episode] if all(
            value.isascii() and value.isdecimal() and len(value) <= 4 for value in (season, episode)
        ):
            return "episode", (show.strip(), int(season), int(episode))
        case ["youtube", query]:
            return "youtube", (query.strip(),)
        case _:
            raise ValueError("Use movie TITLE [YEAR], episode SHOW SEASON EPISODE, or youtube TITLE_OR_URL")


def serve(address, port, home_assistant, openclaw, invidious, cec_client, adapter, pgrep, systemctl):
    tv = Television(cec_client, adapter)
    kodi = KodiPower(pgrep, systemctl, rpc)
    devices = {"/tv": tv, "/kodi": kodi}
    playback_lock = Lock()

    class Handler(BaseHTTPRequestHandler):
        timeout = 10

        def respond(self, status, payload):
            body = json.dumps(payload).encode()
            self.send_response(status)
            self.send_header("Content-Type", "application/json")
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            try:
                self.wfile.write(body)
            except (BrokenPipeError, ConnectionResetError):
                pass

        def do_GET(self):
            if self.path not in devices:
                self.respond(404, {"error": "Unknown resource"})
            elif self.client_address[0] != home_assistant:
                self.respond(403, {"error": "This resource is for Home Assistant"})
            else:
                try:
                    self.respond(200, {"on": devices[self.path].status()})
                except MediaError as error:
                    self.respond(503, {"error": str(error)})

        def do_POST(self):
            if self.path in devices:
                peer = home_assistant
            elif self.path == "/play":
                peer = openclaw
            else:
                self.respond(404, {"error": "Unknown resource"})
                return
            if self.client_address[0] != peer:
                self.respond(403, {"error": "This WireGuard peer cannot use this resource"})
                return
            try:
                size = int(self.headers.get("Content-Length", "0"))
                if not 0 < size <= 4096:
                    raise ValueError("Expected a body between 1 and 4096 bytes")
                body = self.rfile.read(size)
                if self.path in devices:
                    if body not in {b"ON", b"OFF"}:
                        raise ValueError("Expected ON or OFF")
                    on = body == b"ON"
                    devices[self.path].set(on)
                    self.respond(200, {"on": on})
                else:
                    kind, arguments = playback_request(body)
                    if not playback_lock.acquire(blocking=False):
                        self.respond(409, {"error": "Another playback request is in progress"})
                        return
                    try:
                        tv.set(True)
                        kodi.set(True)
                        wait_for(lambda: rpc("JSONRPC.Ping") == "pong", 12, "Kodi did not make its local API available")
                        self.respond(200, {"playing": play(kind, arguments, invidious)})
                    finally:
                        playback_lock.release()
            except ValueError as error:
                self.respond(400, {"error": str(error)})
            except MediaError as error:
                self.respond(503, {"error": str(error)})
            except TimeoutError:
                self.respond(408, {"error": "Request timed out"})

        def log_request(self, code="-", size="-"):
            # Normal Home Assistant polling does not need an access log.
            if isinstance(code, int) and code >= 400 and self.command != "GET":
                super().log_request(code, size)

    with ThreadingHTTPServer((address, int(port)), Handler) as server:
        server.serve_forever()


if __name__ == "__main__":
    serve(*sys.argv[1:])
