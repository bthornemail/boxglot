import socket, threading, sys

s = socket.create_connection(("127.0.0.1", 6667))
s.recv(12)  # Skip Telnet header

def rx_loop():
    last_prefix = b""
    buf = b""
    while True:
        data = s.recv(1024)
        if not data: break
        buf += data
        while b"\r\n" in buf:
            line, buf = buf.split(b"\r\n", 1)
            prefix = line[:15]
            if prefix != last_prefix:
                print(f"\n[STATE CHANGE] {line.decode(errors='replace')}")
                last_prefix = prefix
            else:
                sys.stdout.write(f"\r[TICK] {line.decode(errors='replace')}")
                sys.stdout.flush()

threading.Thread(target=rx_loop, daemon=True).start()

print("Connected. Type 'vtt' to send a multi-line VTT block, or type a single line:")
while True:
    line = sys.stdin.readline()
    if not line: break
    if line.strip().lower() == "vtt":
        print("Paste/type VTT lines (press Enter on an empty line to send):")
        block = []
        while True:
            sub = sys.stdin.readline()
            if not sub or sub.strip() == "":
                break
            block.append(sub.rstrip("\r\n"))
        payload = "\r\n".join(block) + "\r\n\r\n"
        s.sendall(payload.encode())
    else:
        s.sendall((line.strip() + "\r\n").encode())
