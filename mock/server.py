"""Synthetic development API. All values are fixtures."""
import argparse
import json
import ssl
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import parse_qs, urlsplit

TOKEN = "synthetic-fixture-only"
GROUPS = [{"id": 1, "name": "Personal"}, {"id": 2, "name": "Homelab"}]
ACCOUNTS = [
    dict(id=i, service=service, account=user, group_id=group,
         otp_type=kind, digits=digits, period=period, icon=None)
    for i, service, user, group, kind, digits, period in [
        (1, "GitHub", "Personal account", 1, "totp", 6, 30),
        (2, "Google", "Personal", 1, "totp", 6, 30),
        (3, "Microsoft", "Work", None, "totp", 6, 30),
        (4, "Cloudflare", "DNS administration", 2, "totp", 6, 30),
        (5, "Proxmox", "Homelab", 2, "totp", 6, 30),
        (6, "Example Bank", "Eight digits", 1, "totp", 8, 30),
        (7, "Example Vault", "45-second period", None, "totp", 6, 45),
        (8, "GitHub", "Work account", 1, "totp", 6, 30),
        (9, "Legacy HOTP", "Counter stays unchanged", None, "hotp", 6, None),
    ]
]


class Handler(BaseHTTPRequestHandler):
    def log_message(self, fmt, *args):
        pass

    def reply(self, status, payload, *, malformed=False):
        body = b"[not valid json" if malformed else json.dumps(payload).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Cache-Control", "no-store")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        try:
            self.wfile.write(body)
        except (BrokenPipeError, ConnectionResetError, ssl.SSLError):
            pass

    def do_GET(self):
        url = urlsplit(self.path)
        if url.path == "/redirect-sink":
            print("redirect destination received Authorization:", bool(self.headers.get("Authorization")), flush=True)
            return self.reply(200, {"authorization_received": bool(self.headers.get("Authorization"))})
        if url.path.startswith("/redirect/"):
            self.send_response(302)
            self.send_header("Location", f"https://localhost:{self.server.server_port}/redirect-sink")
            self.end_headers()
            return
        prefix, marker, route = url.path.partition("/api/v1/")
        scenario = prefix.strip("/")
        print("fixture:", scenario or "success", route, flush=True)
        if not marker:
            return self.reply(404, {})
        if self.headers.get("Authorization") != "Bearer " + TOKEN or scenario in {"invalid", "revoked"}:
            return self.reply(401, {})
        if scenario == "rate":
            return self.reply(429, {})
        if scenario == "error":
            return self.reply(503, {})
        if scenario == "disconnect":
            return self.connection.close()
        if scenario in {"slow", "switch"} and (scenario == "slow" or route.startswith("twofaccounts/1")):
            time.sleep(8)
        query = parse_qs(url.query)
        if query.get("withSecret", ["0"])[0] != "0":
            return self.reply(400, {})
        accounts = ACCOUNTS
        if scenario == "empty":
            accounts = []
        if scenario == "large":
            accounts = [dict(ACCOUNTS[0], id=i, account=f"Synthetic {i}") for i in range(1, 1001)]
        if scenario == "sensitive":
            accounts = [dict(item, secret="SYNTHETIC-FIELD", legacy_uri="synthetic") for item in accounts]
        if route == "groups":
            return self.reply(200, GROUPS)
        if route == "twofaccounts":
            if "withOtp" in query:
                return self.reply(400, {})
            return self.reply(200, accounts, malformed=scenario == "malformed")
        parts = route.split("/")
        if len(parts) == 3 and parts[0] == "groups" and parts[2] == "twofaccounts":
            return self.reply(200, [item for item in accounts if str(item["group_id"]) == parts[1]])
        if len(parts) == 2 and parts[0] == "twofaccounts":
            record = next((dict(item) for item in accounts if str(item["id"]) == parts[1]), None)
            if record is None:
                return self.reply(404, {})
            if query.get("withOtp") == ["1"] and record["otp_type"] == "totp":
                timestamp = int(time.time())
                timestamp += {"expired": -120, "skew": 90}.get(scenario, 0)
                fixture = "00421937" if record["digits"] == 8 else "482916"
                if scenario == "zeros" and record["digits"] == 6:
                    fixture = "004216"
                record["otp"] = {"password": fixture, "generated_at": timestamp, "next_password": "000000"}
            return self.reply(200, record)
        return self.reply(404, {})


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--host", default="127.0.0.1")
    parser.add_argument("--port", type=int, default=9443)
    parser.add_argument("--cert", default=".local/mock-cert.pem")
    parser.add_argument("--key", default=".local/mock-key.pem")
    args = parser.parse_args()
    context = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
    context.load_cert_chain(args.cert, args.key)
    with ThreadingHTTPServer((args.host, args.port), Handler) as server:
        server.socket = context.wrap_socket(server.socket, server_side=True)
        print("Synthetic HTTPS API ready", flush=True)
        server.serve_forever()


if __name__ == "__main__":
    main()
