"""Orient the Blender GLB and label wheel parts for the WPF importer."""
import json
import math
import struct
import sys
from pathlib import Path

source, destination = map(Path, sys.argv[1:3])
data = source.read_bytes()
magic, version, total = struct.unpack_from("<III", data)
assert magic == 0x46546C67 and version == 2 and total == len(data)
size, kind = struct.unpack_from("<II", data, 12)
assert kind == 0x4E4F534A
doc = json.loads(data[20:20 + size])
nodes = doc["nodes"]

def label_tree(index, prefix):
    node = nodes[index]
    original = node.get("name", "")
    suffix = "10_SPOKE_HUB" if original.startswith("Center hub") else original.upper().replace(" ", "_")
    node["name"] = prefix + "__" + suffix
    for child in node.get("children", []):
        label_tree(child, prefix)

for index, node in enumerate(list(nodes)):
    name = node.get("name", "")
    if name.endswith(" steering pivot"):
        prefix = name.removesuffix(" steering pivot").upper().replace(" ", "_")
        for child in node.get("children", []):
            label_tree(child, prefix)

for scene in doc["scenes"]:
    roots = scene.get("nodes", [])
    wrapper = len(nodes)
    nodes.append({"name": "Aurelia game orientation",
                  "rotation": [0, -math.sqrt(0.5), 0, math.sqrt(0.5)],
                  "children": roots})
    scene["nodes"] = [wrapper]

encoded = json.dumps(doc, separators=(",", ":"), ensure_ascii=False).encode("utf-8")
encoded += b" " * (-len(encoded) % 4)
tail = data[20 + size:]
result = struct.pack("<III", magic, version, 20 + len(encoded) + len(tail))
result += struct.pack("<II", len(encoded), kind) + encoded + tail
destination.write_bytes(result)
