"""Throwaway network test for Boss Missions: do SSE and websockets work on the school wifi?

    uv run uvicorn server:app --host 127.0.0.1 --port 3000

  /      Big Screen: polls /stats and shows every connected Controller
  /c     Controller: one big TAP button, sends each tap over SSE and websocket

Everything is kept in memory and forgotten when the server stops.
"""

import asyncio
import json
import os
import re
import time

from fastapi import FastAPI, Request, WebSocket, WebSocketDisconnect
from fastapi.responses import FileResponse, Response, StreamingResponse

HERE = os.path.dirname(os.path.abspath(__file__))
SSE_PING_SECONDS = 15  # keeps idle SSE streams alive through proxies and filters (uvicorn pings websockets itself)

# screen.html puts id and kind into the page, and anyone on the internet can connect, so only accept safe values
ID_PATTERN = re.compile(r"[a-z0-9]{1,8}")
KINDS = {"iPad", "Windows", "other"}

app = FastAPI()

# id -> {"kind", "sse", "ws", "sseTaps", "wsTaps", "sseRtt", "wsRtt"}; camelCase because screen.html reads it
devices = {}
sse_queues = {}  # id -> asyncio.Queue of echoes waiting to go down that Controller's SSE stream
ws_sockets = {}  # id -> WebSocket
last_tap = None


def device(id, kind):
    if not ID_PATTERN.fullmatch(id):
        raise ValueError("bad device id")
    if kind not in KINDS:
        kind = "other"
    if id not in devices:
        devices[id] = {"kind": kind, "sse": False, "ws": False, "sseTaps": 0, "wsTaps": 0, "sseRtt": None, "wsRtt": None}
    return devices[id]


def forget_if_gone(id):
    d = devices.get(id)
    if d and not d["sse"] and not d["ws"]:
        del devices[id]


def record_tap(id, via, rtt):
    global last_tap
    d = devices.get(id)
    if not d:
        return
    d[via + "Taps"] += 1
    if isinstance(rtt, int):  # anything else could carry script into screen.html
        d[via + "Rtt"] = rtt
    last_tap = {"id": id, "via": via, "at": int(time.time() * 1000)}


@app.get("/")
async def screen():
    return FileResponse(os.path.join(HERE, "screen.html"), headers={"Cache-Control": "no-store"})


@app.get("/c")
async def controller():
    return FileResponse(os.path.join(HERE, "controller.html"), headers={"Cache-Control": "no-store"})


@app.get("/stats")
async def stats():
    return {"devices": devices, "lastTap": last_tap}


# SSE: the Controller listens here for echoes of its own taps.
@app.get("/events")
async def events(id: str, kind: str = "other"):
    device(id, kind)["sse"] = True  # first, so a bad id is rejected before anything is stored
    queue = asyncio.Queue()
    sse_queues[id] = queue

    async def stream():
        try:
            yield ": connected\n\n"
            while True:
                try:
                    echo = await asyncio.wait_for(queue.get(), SSE_PING_SECONDS)
                    yield f"data: {echo}\n\n"
                except TimeoutError:
                    yield ": ping\n\n"
        finally:
            # Runs when the Controller goes away. Skip if a reconnect has already replaced this stream.
            if sse_queues.get(id) is queue:
                del sse_queues[id]
                if id in devices:
                    devices[id]["sse"] = False
                forget_if_gone(id)

    headers = {"Cache-Control": "no-cache", "X-Accel-Buffering": "no"}  # X-Accel-Buffering stops nginx buffering
    return StreamingResponse(stream(), media_type="text/event-stream", headers=headers)


# SSE taps arrive as plain POSTs; the echo goes back down the SSE stream.
@app.post("/tap")
async def tap(request: Request):
    msg = json.loads(await request.body())
    record_tap(msg["id"], "sse", msg.get("rtt"))
    if msg["id"] in sse_queues:
        sse_queues[msg["id"]].put_nowait(json.dumps({"sent": msg["sent"]}))
    return Response(status_code=204)


@app.websocket("/ws")
async def ws(websocket: WebSocket):
    await websocket.accept()
    id = None
    try:
        while True:
            msg = await websocket.receive_json()
            if msg["type"] == "hello":
                id = msg["id"]
                ws_sockets[id] = websocket
                device(id, msg.get("kind", "other"))["ws"] = True
            elif msg["type"] == "tap" and id:
                record_tap(id, "ws", msg.get("rtt"))
                await websocket.send_json({"sent": msg["sent"]})
    except WebSocketDisconnect:
        pass
    finally:
        if id and ws_sockets.get(id) is websocket:
            del ws_sockets[id]
            if id in devices:
                devices[id]["ws"] = False
            forget_if_gone(id)
