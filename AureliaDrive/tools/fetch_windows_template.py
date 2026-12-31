"""Extract only the Windows x64 release template from Godot's official TPZ."""
import io
import os
import sys
import urllib.request
import zipfile
from pathlib import Path

URL = ("https://github.com/godotengine/godot-builds/releases/download/"
       "4.8-stable/Godot_v4.8-stable_export_templates.tpz")

def request(headers=None, method="GET"):
    return urllib.request.urlopen(urllib.request.Request(
        URL, method=method, headers={"User-Agent": "Aurelia-build/1.0",
                                     "Accept-Encoding": "identity", **(headers or {})}), timeout=90)

class RemoteFile(io.RawIOBase):
    def __init__(self):
        with request(method="HEAD") as response:
            self.size = int(response.headers["Content-Length"])
        self.pos = 0
    def readable(self): return True
    def seekable(self): return True
    def tell(self): return self.pos
    def seek(self, offset, whence=os.SEEK_SET):
        self.pos = offset if whence == os.SEEK_SET else (
            self.pos + offset if whence == os.SEEK_CUR else self.size + offset)
        if self.pos < 0: raise ValueError("negative position")
        return self.pos
    def read(self, size=-1):
        if size < 0: size = self.size - self.pos
        size = min(size, self.size - self.pos)
        if size <= 0: return b""
        start, end = self.pos, self.pos + size - 1
        with request({"Range": f"bytes={start}-{end}"}) as response:
            if response.status != 206:
                raise RuntimeError(f"Server does not support ranges ({response.status})")
            data = response.read(size + 1)
        if len(data) != size: raise RuntimeError("Unexpected range length")
        self.pos += size
        return data

with zipfile.ZipFile(RemoteFile()) as archive:
    candidates = [i for i in archive.infolist()
                  if i.filename.endswith("/windows_release_x86_64.exe")]
    if len(candidates) != 1:
        raise RuntimeError("Windows x64 template not found: " + str([i.filename for i in archive.infolist() if "windows" in i.filename][:25]))
    entry = candidates[0]
    print("Downloading", entry.filename, entry.compress_size, "compressed bytes", flush=True)
    dest = Path(sys.argv[1])
    dest.write_bytes(archive.read(entry))
    print("Extracted", dest, dest.stat().st_size, flush=True)
