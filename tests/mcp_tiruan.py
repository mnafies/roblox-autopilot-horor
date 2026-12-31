"""Server MCP tiruan untuk uji percakapan. Selalu menjawab "siap" dan tidak menyentuh aplikasi apa pun.

python mcp_tiruan.py <nama alat>
"""
import json
import sys

CRAFT = ["agent_folders", "list_commands", "command_list"]
ALAT = {
    "Roblox_Studio": ["list_roblox_studios", "get_studio_state"], "blender": ["get_objects_summary"], "soundcraft": ["inspect_session"],
    "filmcraft": ["project_inspect"], "solidcraft": ["inspect_design"],
}
JAWAB = {
    "list_roblox_studios": {"studios": [{"id": "uji", "name": "Place1 (kosong)", "mode": "Edit"}]},
    "agent_folders": {"read": ["C:/ArtCraft/Agents"], "write": ["C:/ArtCraft/Agents"]},
}
alat = ALAT.get(sys.argv[1], CRAFT)
sys.stdin.reconfigure(encoding="utf-8")
sys.stdout.reconfigure(encoding="utf-8", newline="\n")
for baris in sys.stdin:
    if not baris.strip():
        continue
    pesan = json.loads(baris)
    if "id" not in pesan:
        continue
    cara, isi = pesan.get("method"), pesan.get("params") or {}
    if cara == "initialize":
        hasil = {"protocolVersion": isi.get("protocolVersion", "2025-06-18"), "capabilities": {"tools": {}}, "serverInfo": {"name": sys.argv[1], "version": "uji"}}
    elif cara == "tools/list":
        hasil = {"tools": [{"name": n, "description": f"{n} (read only)", "inputSchema": {"type": "object", "properties": {}}, "annotations": {"readOnlyHint": True}} for n in alat]}
    elif cara == "tools/call":
        hasil = {"content": [{"type": "text", "text": json.dumps(JAWAB.get(isi.get("name"), {"status": "ready", "items": []}))}]}
    else:
        hasil = {}
    print(json.dumps({"jsonrpc": "2.0", "id": pesan["id"], "result": hasil}), flush=True)
