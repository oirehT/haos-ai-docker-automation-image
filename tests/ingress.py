"""Verify that the Ingress client can reach noVNC and the VNC server."""

import base64
import http.client
import secrets
import socket
import sys

host = sys.argv[1]
connection = http.client.HTTPConnection(host, 8099, timeout=10)
for path, expected in (
    ("/", b"desktop.js"),
    ("/desktop.js", b"websocket.pathname"),
    ("/vnc.html", b"noVNC"),
):
    connection.request("GET", path)
    response = connection.getresponse()
    body = response.read()
    assert response.status == 200 and expected in body, (path, response.status)
connection.close()

key = base64.b64encode(secrets.token_bytes(16)).decode("ascii")
request = (
    "GET /websockify HTTP/1.1\r\n"
    f"Host: {host}:8099\r\n"
    "Connection: Upgrade\r\n"
    "Upgrade: websocket\r\n"
    f"Sec-WebSocket-Key: {key}\r\n"
    "Sec-WebSocket-Version: 13\r\n"
    "Sec-WebSocket-Protocol: binary\r\n"
    "\r\n"
)
with socket.create_connection((host, 8099), timeout=10) as client:
    client.sendall(request.encode("ascii"))
    with client.makefile("rb") as stream:
        status = stream.readline()
        assert status.startswith(b"HTTP/1.1 101 "), status
        for header in stream:
            if header == b"\r\n":
                break
        opcode, size = stream.read(2)
        assert opcode == 0x82 and size == 12, (opcode, size)
        assert stream.read(size).startswith(b"RFB "), "VNC greeting missing"

print("Ingress static assets and WebSocket-to-VNC connection passed.")
