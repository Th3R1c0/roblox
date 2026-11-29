"""Minimal client for Roblox Studio's built-in MCP server (macOS), for script loops such as the frame render.

    from studio import Studio
    s = Studio()                    # picks the Studio window whose place name contains STUDIO_PLACE (default "InThisTown")
    s.luau("return 1+1")            # -> "2"
    jpg_bytes = s.capture(cam=(x,y,z), look=(x,y,z))

CLI:  python studio.py list | python studio.py luau "return workspace.Name"
"""
import base64
import json
import os
import subprocess
import sys
import threading

MCP = os.environ.get("STUDIO_MCP", "/Applications/RobloxStudio.app/Contents/MacOS/StudioMCP")


class StudioError(RuntimeError):
    pass


class Studio:
    def __init__(self, place_hint=None, studio_id=None):
        self.p = subprocess.Popen([MCP], stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, bufsize=0)
        self._id = 0
        self._lock = threading.Lock()
        self.rpc("initialize", {"protocolVersion": "2025-03-26", "capabilities": {}, "clientInfo": {"name": "in-this-town", "version": "1"}})
        self._send({"jsonrpc": "2.0", "method": "notifications/initialized"})
        self.studio_id = studio_id or self._pick(place_hint or os.environ.get("STUDIO_PLACE", "InThisTown"))

    # --- JSON-RPC over stdio, one JSON object per line ---
    def _send(self, obj):
        self.p.stdin.write((json.dumps(obj) + "\n").encode())
        self.p.stdin.flush()

    def rpc(self, method, params):
        with self._lock:
            self._id += 1
            rid = self._id
            self._send({"jsonrpc": "2.0", "id": rid, "method": method, "params": params})
            while True:
                line = self.p.stdout.readline()
                if not line:
                    raise StudioError("StudioMCP closed the connection")
                msg = json.loads(line)
                if msg.get("id") == rid:
                    if "error" in msg:
                        raise StudioError(msg["error"])
                    return msg["result"]

    def call(self, tool, **args):
        res = self.rpc("tools/call", {"name": tool, "arguments": args})
        if res.get("isError"):
            raise StudioError(" ".join(c.get("text", "") for c in res.get("content", [])))
        return res.get("content", [])

    def _pick(self, hint):
        txt = "".join(c.get("text", "") for c in self.call("list_roblox_studios"))
        studios = json.loads(txt).get("studios", [])
        if not studios:
            raise StudioError("no Roblox Studio window is connected")
        named = [s for s in studios if s.get("name") and hint.lower() in s["name"].lower()]
        if named:
            return named[0]["id"]
        if len(studios) == 1:
            return studios[0]["id"]
        raise StudioError(f"several Studio windows and none named like {hint!r}: {studios}")

    # --- tools ---
    def luau(self, code, dm=None):
        dm = dm or os.environ.get("STUDIO_DM", "Edit")
        out = self.call("execute_luau", code=code, datamodel_type=dm, studio_id=self.studio_id)
        return "".join(c.get("text", "") for c in out if c.get("type") == "text")

    def capture(self, cam=None, look=None, cid="frame"):
        args = {"capture_id": cid, "studio_id": self.studio_id}
        if cam is not None:
            args["camera_position"] = list(cam)
            args["look_at_position"] = list(look)
        for c in self.call("screen_capture", **args):
            if c.get("type") == "image":
                return base64.b64decode(c["data"])
        raise StudioError("screen_capture returned no image")

    def close(self):
        try:
            self.p.stdin.close()
            self.p.terminate()
        except Exception:
            pass


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else "list"
    if cmd == "list":
        s = Studio.__new__(Studio)
        s.p = subprocess.Popen([MCP], stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, bufsize=0)
        s._id, s._lock = 0, threading.Lock()
        s.rpc("initialize", {"protocolVersion": "2025-03-26", "capabilities": {}, "clientInfo": {"name": "in-this-town", "version": "1"}})
        s._send({"jsonrpc": "2.0", "method": "notifications/initialized"})
        print("".join(c.get("text", "") for c in s.call("list_roblox_studios")))
        s.close()
    elif cmd == "luau":
        s = Studio()
        print(s.luau(sys.argv[2]))
        s.close()
