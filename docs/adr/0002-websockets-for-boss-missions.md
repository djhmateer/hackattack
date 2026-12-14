# Boss Missions use websockets between the Controllers and the Big Screen

On the school wifi test (`old/nettest/`), SSE and websockets both reached the server from the Controllers, with round trips under about 300 ms. We use websockets: FastAPI handles them directly, and they carry messages both ways, so one connection does for taps going in and Rex's moves coming out. If the Controllers can't connect on the day, the Boss Mission still runs on the Big Screen alone, with the children calling out answers (see `docs/session.md`).

## Considered Options

- **SSE plus ordinary requests for taps:** it also worked, but needs two channels where websockets need one.

## Consequences

- The idle check was not run: nobody has tested whether the school filter drops a connection left quiet for a couple of minutes. Controllers should reconnect by themselves if their connection drops, rather than relying on it staying open through a Boss Mission.
- The server's proxy must pass websocket upgrades (the nginx settings are in `old/nettest/README.md`).
