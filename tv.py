import base64, json, os, ssl, sys, time
import websocket

TV_IP = "192.168.1.6"  # TV: Configurações → Geral → Rede → Status da rede
NAME = base64.b64encode(b"CarlosRemote").decode()
TOKEN_FILE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "token.txt")

token = open(TOKEN_FILE).read().strip() if os.path.exists(TOKEN_FILE) else None
url = f"wss://{TV_IP}:8002/api/v2/channels/samsung.remote.control?name={NAME}"
if token:
    url += f"&token={token}"

ws = websocket.create_connection(url, sslopt={"cert_reqs": ssl.CERT_NONE}, timeout=60)
resp = json.loads(ws.recv())  # the first time, accept the prompt on the TV
print(resp.get("event"))

if resp.get("event") != "ms.channel.connect":
    sys.exit("Pairing refused or timed out")

if new := resp["data"].get("token"):
    open(TOKEN_FILE, "w").write(new)
    print("token saved")

key = sys.argv[1] if len(sys.argv) > 1 else "KEY_VOLUP"
ws.send(json.dumps({
    "method": "ms.remote.control",
    "params": {"Cmd": "Click", "DataOfCmd": key,
               "Option": "false", "TypeOfRemote": "SendRemoteKey"},
}))
print("sent", key)
time.sleep(0.5)  # give the TV time to handle the key before closing
ws.close()
