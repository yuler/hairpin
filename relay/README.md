# Hairpin PK Relay

Stateless, zero-database 1v1 WebSocket binary relay for Hairpin PK matches (`wss://relay.hairpin.yuler.dev/ws`).

## Endpoints

| Path       | Description                                                                   |
| ---------- | ----------------------------------------------------------------------------- |
| `/ws`      | WebSocket endpoint (`?role=host&room=1234` or `?role=guest&room=1234`)        |
| `/healthz` | Returns `{"ok":true,"rooms":<int>}`                                           |

## Wire Rules

- **Text frames (server -> client)**: JSON control messages (`created`, `paired`, `peer_left`, `error`).
- **Binary frames (peer <-> peer)**: Validated against the Hairpin `0x504B` (`"PK"`) little-endian magic header and forwarded verbatim (max 2 KB, 120 msg/s per peer).
- **Lifecycle**: Max 2 peers per room, 5-minute idle TTL, 15-minute max room lifetime, 16 concurrent connections per IP.

## Run Locally

```bash
cd relay
go test -race ./...
go run .
```

## Deploy (Docker + Nginx / 1Panel WSS Reverse Proxy)

```bash
docker build -t hairpin-relay ./relay
docker run -d --name hairpin-relay --restart unless-stopped -p 127.0.0.1:8080:8080 hairpin-relay
```

Nginx / OpenResty reverse proxy snippet for `relay.hairpin.yuler.dev`:

```nginx
location /ws {
    proxy_pass http://127.0.0.1:8080/ws;
    proxy_http_version 1.1;
    proxy_set_header Upgrade $http_upgrade;
    proxy_set_header Connection "upgrade";
    proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
    proxy_read_timeout 90s;
    proxy_send_timeout 90s;
    tcp_nodelay on;
}

location /healthz {
    proxy_pass http://127.0.0.1:8080/healthz;
}
```
