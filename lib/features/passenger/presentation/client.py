import socket

client = socket.socket()

try:
    client.settimeout(5)
    print("Connecting to server...")
    client.connect(("127.0.0.1", 5000))
    print("Connected successfully!")

    client.sendall(b"Hello Server!")
    response = client.recv(1024)
    print("Server response:", response.decode())

except ConnectionRefusedError:
    print("ERROR: Connection refused!")
    print("The server may not be running.")

except socket.timeout:
    print("ERROR: Connection timed out!")

except OSError as error:
    print("Network error:", error)

finally:
    client.close()