import socket

mac = bytes.fromhex("020000aabbcc")  # your TV's MAC (Wi-Fi or wired, whichever it uses)
BROADCAST = "192.168.1.255"  # subnet broadcast; more reliable on macOS than 255.255.255.255

packet = b"\xff" * 6 + mac * 16
s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
s.setsockopt(socket.SOL_SOCKET, socket.SO_BROADCAST, 1)
for _ in range(3):
    s.sendto(packet, (BROADCAST, 9))
print("magic packet sent to", BROADCAST)
