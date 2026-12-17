import socket, threading
from http.server import BaseHTTPRequestHandler, HTTPServer

ser = socket.create_connection(("127.0.0.1", 6667))
ser.recv(12)  # Strip Telnet header
lock = threading.Lock()

class MirrorHandler(BaseHTTPRequestHandler):
    def do_GET(self):
        cmd = "GET " + self.path + "\n"
        with lock:
            ser.sendall(cmd.encode())
            buf = b""
            while b"218 This is fine\n" not in buf:
                chunk = ser.recv(1024)
                if not chunk: break
                buf += chunk
        # Filter out unprompted 'reflect' lines so only the prompted response + fold + 218 returns
        lines = [l for l in buf.decode(errors="replace").splitlines() if not l.startswith("reflect ")]
        body = "\n".join(lines).encode()
        self.send_response(200)
        self.send_header("Access-Control-Allow-Origin", "*")
        self.send_header("Content-Type", "text/plain")
        self.end_headers()
        self.wfile.write(body)

HTTPServer(("127.0.0.1", 8080), MirrorHandler).serve_forever()
