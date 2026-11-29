import http.server
import socketserver
import os
import sys

PORT = 8080
DIRECTORY = os.path.join(os.path.dirname(os.path.abspath(__file__)), "build", "web")

class ClinicHTTPRequestHandler(http.server.SimpleHTTPRequestHandler):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=DIRECTORY, **kwargs)

    def end_headers(self):
        # Security headers for Flutter Web (WASM & CanvasKit multi-threading & isolation)
        self.send_header("Cross-Origin-Opener-Policy", "same-origin")
        self.send_header("Cross-Origin-Embedder-Policy", "credentialless")
        self.send_header("Access-Control-Allow-Origin", "*")
        # Prevent stale browser caching during local development
        self.send_header("Cache-Control", "no-cache, no-store, must-revalidate")
        self.send_header("Pragma", "no-cache")
        self.send_header("Expires", "0")
        super().end_headers()

    def guess_type(self, path):
        # Ensure correct MIME types for modern web engines
        if path.endswith(".wasm"):
            return "application/wasm"
        elif path.endswith(".js"):
            return "application/javascript"
        elif path.endswith(".json"):
            return "application/json"
        elif path.endswith(".png"):
            return "image/png"
        elif path.endswith(".svg"):
            return "image/svg+xml"
        elif path.endswith(".otf"):
            return "font/otf"
        elif path.endswith(".ttf"):
            return "font/ttf"
        return super().guess_type(path)

    def do_GET(self):
        # Route root or non-file paths to index.html for Single Page Application support
        path = self.translate_path(self.path)
        if not os.path.exists(path) or os.path.isdir(path):
            index_path = os.path.join(DIRECTORY, "index.html")
            if os.path.exists(index_path):
                self.path = "/index.html"
        return super().do_GET()

def run():
    socketserver.TCPServer.allow_reuse_address = True
    with socketserver.TCPServer(("0.0.0.0", PORT), ClinicHTTPRequestHandler) as httpd:
        print(f"Dr. Arun Clinic Server listening on port {PORT} (http://localhost:{PORT} and http://127.0.0.1:{PORT})")
        sys.stdout.flush()
        try:
            httpd.serve_forever()
        except KeyboardInterrupt:
            pass

if __name__ == "__main__":
    run()
