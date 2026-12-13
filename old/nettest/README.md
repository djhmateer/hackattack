# Network test

Throwaway. It answers one question before any Boss Mission is built: on the school wifi, can the **Controllers** (Windows laptops and iPads) talk live to the server, and do they do it over SSE, websockets or both?

Python with uv. It depends on FastAPI and uvicorn (`uvicorn[standard]` brings in websocket support).

## Run it locally first

```bash
uv sync
uv run uvicorn server:app --host 0.0.0.0 --port 3000
```

- Big Screen: `http://localhost:3000/`
- Controller: `http://<your-pc-ip>:3000/c`, opened on a phone on the same wifi, and in a second browser tab.

Each tap on a Controller goes out over both SSE and websocket. The Big Screen flashes, and the table counts taps for each transport.

## Put it on the server

`infra/infra.sh` builds an Azure VM that does all of this (nginx, port 8000). By hand, on any Linux server:

Run `uv sync`, then `uv run uvicorn server:app --host 127.0.0.1 --port 3000`. Put it behind your existing HTTPS proxy on a subdomain, such as `game.example.com`.

Caddy needs no special setup for SSE or websockets:

```
game.example.com {
    reverse_proxy 127.0.0.1:3000
}
```

nginx needs the upgrade headers for websockets and buffering turned off for SSE:

```nginx
location / {
    proxy_pass http://127.0.0.1:3000;
    proxy_http_version 1.1;
    proxy_set_header Upgrade $http_upgrade;
    proxy_set_header Connection "upgrade";
    proxy_buffering off;
    proxy_read_timeout 1h;
}
```

## The test at school

1. Open `https://game.example.com/` on the Big Screen.
2. Open `https://game.example.com/c` on at least one Windows laptop and one iPad, all on the school wifi. More is better, since a whole room is the real load.
3. Tap on each Controller and read the results:

| What you see | Meaning |
|---|---|
| SSE ✔ and websocket ✔, round trips under about 300 ms | Both work. Use websockets: FastAPI handles them directly, and they talk both ways. |
| Only one of them ✔ | Use that one. |
| ✔ but round trips of seconds, or taps arrive in bursts | The school filter is buffering. Note which transport. |
| Both ✘ on a Controller | Blocked. Boss Missions fall back to the Big Screen alone. |
| Big Screen says "Cannot reach the server" | The subdomain itself is filtered. Ask school IT to allow it. |

4. Leave it connected for a couple of minutes without tapping, then tap again. That checks the filter doesn't silently drop idle connections.

The Big Screen checks for taps twice a second, so its flash can lag a tap by up to half a second. The round-trip figures on each Controller are the real measure.
