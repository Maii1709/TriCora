import socket

server = socket.socket()
server.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
server.bind(("127.0.0.1", 5000))
server.listen(5)

print("Server is running on 127.0.0.1:5000")
print("Waiting for a client...")

while True:
    client, address = server.accept()
    print("Client connected:", address)

    data = client.recv(1024)
    print("Received:", data.decode())

    client.sendall(b"Hello Client! Connection successful.")
    client.close()