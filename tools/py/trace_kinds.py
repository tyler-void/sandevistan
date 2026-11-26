# /// script
# requires-python = ">=3.12"
# dependencies = []
# ///
"""GPU work per frame by queue and action kind, for several Nsight GPU Traces side by side, through Nsight's MCP server
(ngfx-mcp.exe --profile workflow --transport http on 127.0.0.1:7661; start it first).

    uv run tools/py/trace_kinds.py <label>=<trace.ngfx-gputrace> [<label>=<trace> ...]

Per trace: ms/frame and count/frame for each (queue, kind), plus the total. The first trace is the reference; the other
columns show the difference to it. Durations are the actions' own GPU durations (not sample shares).
"""
from __future__ import annotations

import json
import sys
import urllib.request
from collections import defaultdict

URL = "http://127.0.0.1:7661/mcp"


class Mcp:
    def __init__(self) -> None:
        self.sid = None
        self.proto = "2025-06-18"
        self.n = 0
        init = self.rpc("initialize", {"protocolVersion": self.proto, "capabilities": {}, "clientInfo": {"name": "sandevistan", "version": "1"}})
        self.proto = init.get("protocolVersion", self.proto)
        self.rpc("notifications/initialized", None, notify=True)

    def rpc(self, method: str, params, notify: bool = False):
        body = {"jsonrpc": "2.0", "method": method}
        if params is not None:
            body["params"] = params
        if not notify:
            self.n += 1
            body["id"] = self.n
        h = {"Content-Type": "application/json", "Accept": "application/json, text/event-stream", "MCP-Protocol-Version": self.proto}
        if self.sid:
            h["Mcp-Session-Id"] = self.sid
        req = urllib.request.Request(URL, data=json.dumps(body).encode(), headers=h, method="POST")
        with urllib.request.urlopen(req, timeout=600) as r:
            self.sid = r.headers.get("Mcp-Session-Id") or self.sid
            text = r.read().decode("utf-8", "replace")
        if notify:
            return None
        if text.lstrip().startswith(("event:", "data:")):
            text = "".join(line[5:] for line in text.splitlines() if line.startswith("data:"))
        msg = json.loads(text)
        if "error" in msg:
            raise RuntimeError(f"{method}: {msg['error']}")
        return msg["result"]

    def tool(self, name: str, args: dict):
        res = self.rpc("tools/call", {"name": name, "arguments": args})
        parts = [c.get("text", "") for c in res.get("content", []) if c.get("type") == "text"]
        return json.loads("".join(parts))


def kinds(m: Mcp, path: str) -> tuple[int, dict]:
    art = m.tool("ngfx_open_artifact", {"path": path})["artifact"]["artifactId"]
    frames = m.tool("ngfx_describe_artifact", {"artifactId": art})["entityCounts"]["frames"]
    rows = m.tool("ngfx_query", {"artifactId": art, "from": "actions", "select": ["queue", "action.kind", "duration_us"], "limit": 20000})["rows"]
    acc = defaultdict(lambda: [0.0, 0])
    for q, k, d in rows:
        acc[(q.replace("ID3D12Device ", ""), k)][0] += float(d) / 1000 / frames
        acc[(q.replace("ID3D12Device ", ""), k)][1] += 1 / frames
    return frames, acc


def main() -> None:
    pairs = [a.split("=", 1) for a in sys.argv[1:] if "=" in a]
    if not pairs:
        sys.exit(__doc__)
    m = Mcp()
    data = [(label, *kinds(m, path)) for label, path in pairs]
    keys = sorted({k for _, _, acc in data for k in acc})
    ref = data[0][2]
    head = f"{'queue / kind':<28}" + "".join(f"{label:>22}" for label, _, _ in data)
    print(head)
    for k in keys:
        cells = []
        for i, (_, _, acc) in enumerate(data):
            ms, n = acc.get(k, [0.0, 0])
            if i == 0:
                cells.append(f"{ms:8.2f} ms {n:6.0f}x  ")
            else:
                d = ms - ref.get(k, [0.0, 0])[0]
                cells.append(f"{ms:7.2f} ({d:+6.2f}) {n:5.0f}x")
        print(f"{k[0] + ' ' + k[1]:<28}" + "".join(f"{c:>22}" for c in cells))
    tot = [sum(v[0] for v in acc.values()) for _, _, acc in data]
    print(f"{'TOTAL':<28}" + "".join(f"{t:>14.2f} ms     " if i == 0 else f"{t:>11.2f} ({t - tot[0]:+6.2f})    " for i, t in enumerate(tot)))


if __name__ == "__main__":
    main()
