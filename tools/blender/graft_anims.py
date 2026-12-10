"""Copy animations from a freshly built .glb into an existing one, leaving the
existing model's meshes, materials and skeleton byte-for-byte untouched.

    python3 graft_anims.py models/player.glb /tmp/player.glb models/player.glb walk,run,...

The build scripts have moved on since some models were exported, so
rebuilding a whole model can change how it looks. Grafting only the clips
avoids that. Both files must share the same skeleton (same joint names, rest
pose and bind matrices); the script refuses otherwise. A clip with the same
name is replaced, a new one is added, every other clip is kept. Unused binary
data is dropped, so grafting again doesn't grow the file.

No Blender needed: plain Python.
"""
import json
import struct
import sys


def read_glb(path):
    b = open(path, "rb").read()
    magic, _ver, _total = struct.unpack_from("<III", b, 0)
    assert magic == 0x46546C67, "not a glb: " + path
    jlen, jtype = struct.unpack_from("<II", b, 12)
    js = json.loads(b[20:20 + jlen])
    off = 20 + jlen
    blen, btype = struct.unpack_from("<II", b, off)
    return js, bytearray(b[off + 8:off + 8 + blen])


def write_glb(path, js, bin_):
    while len(bin_) % 4:
        bin_.append(0)
    js["buffers"] = [{"byteLength": len(bin_)}]
    j = json.dumps(js, separators=(",", ":")).encode()
    while len(j) % 4:
        j += b" "
    total = 12 + 8 + len(j) + 8 + len(bin_)
    with open(path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, total))
        f.write(struct.pack("<II", len(j), 0x4E4F534A))
        f.write(j)
        f.write(struct.pack("<II", len(bin_), 0x004E4942))
        f.write(bin_)


def view_bytes(js, bin_, vi):
    v = js["bufferViews"][vi]
    s = v.get("byteOffset", 0)
    return bytes(bin_[s:s + v["byteLength"]])


def accessor_bytes(js, bin_, ai):
    a = js["accessors"][ai]
    return view_bytes(js, bin_, a["bufferView"]) if "bufferView" in a else b""


def skeleton_sig(js, bin_):
    out = []
    for s in js.get("skins", []):
        names = [js["nodes"][j].get("name") for j in s["joints"]]
        rest = [(js["nodes"][j].get("translation"), js["nodes"][j].get("rotation"), js["nodes"][j].get("scale"))
                for j in s["joints"]]
        out.append((names, rest, accessor_bytes(js, bin_, s["inverseBindMatrices"])))
    return out


def add_accessor(dst_js, dst_bin, src_js, src_bin, ai):
    a = dict(src_js["accessors"][ai])
    data = view_bytes(src_js, src_bin, a["bufferView"])
    while len(dst_bin) % 4:
        dst_bin.append(0)
    view = {"buffer": 0, "byteOffset": len(dst_bin), "byteLength": len(data)}
    dst_bin.extend(data)
    dst_js["bufferViews"].append(view)
    a["bufferView"] = len(dst_js["bufferViews"]) - 1
    dst_js["accessors"].append(a)
    return len(dst_js["accessors"]) - 1


def compact(js, bin_):
    """Drop accessors and buffer views nothing refers to any more."""
    used_acc = set()
    for m in js.get("meshes", []):
        for p in m["primitives"]:
            used_acc.update(p["attributes"].values())
            if "indices" in p:
                used_acc.add(p["indices"])
            for t in p.get("targets", []):
                used_acc.update(t.values())
    for s in js.get("skins", []):
        if "inverseBindMatrices" in s:
            used_acc.add(s["inverseBindMatrices"])
    for an in js.get("animations", []):
        for sm in an["samplers"]:
            used_acc.add(sm["input"])
            used_acc.add(sm["output"])
    acc_map = {}
    new_acc = []
    for i, a in enumerate(js["accessors"]):
        if i in used_acc:
            acc_map[i] = len(new_acc)
            new_acc.append(a)
    used_views = {a["bufferView"] for a in new_acc if "bufferView" in a}
    used_views.update(img["bufferView"] for img in js.get("images", []) if "bufferView" in img)
    view_map = {}
    new_views = []
    new_bin = bytearray()
    for i, v in enumerate(js["bufferViews"]):
        if i not in used_views:
            continue
        data = view_bytes(js, bin_, i)
        while len(new_bin) % 4:
            new_bin.append(0)
        nv = dict(v)
        nv["byteOffset"] = len(new_bin)
        new_bin.extend(data)
        view_map[i] = len(new_views)
        new_views.append(nv)
    for a in new_acc:
        if "bufferView" in a:
            a["bufferView"] = view_map[a["bufferView"]]
    for img in js.get("images", []):
        if "bufferView" in img:
            img["bufferView"] = view_map[img["bufferView"]]
    for m in js.get("meshes", []):
        for p in m["primitives"]:
            p["attributes"] = {k: acc_map[v] for k, v in p["attributes"].items()}
            if "indices" in p:
                p["indices"] = acc_map[p["indices"]]
            if "targets" in p:
                p["targets"] = [{k: acc_map[v] for k, v in t.items()} for t in p["targets"]]
    for s in js.get("skins", []):
        if "inverseBindMatrices" in s:
            s["inverseBindMatrices"] = acc_map[s["inverseBindMatrices"]]
    for an in js.get("animations", []):
        for sm in an["samplers"]:
            sm["input"] = acc_map[sm["input"]]
            sm["output"] = acc_map[sm["output"]]
    js["accessors"] = new_acc
    js["bufferViews"] = new_views
    return new_bin


def graft(base_path, src_path, out_path, names):
    bjs, bbin = read_glb(base_path)
    sjs, sbin = read_glb(src_path)
    if skeleton_sig(bjs, bbin) != skeleton_sig(sjs, sbin):
        sys.exit("REFUSED: %s and %s don't share the same skeleton" % (base_path, src_path))
    node_by_name = {n.get("name"): i for i, n in enumerate(bjs["nodes"])}
    src_anims = {a["name"]: a for a in sjs.get("animations", [])}
    bjs.setdefault("animations", [])
    done = []
    for name in names:
        if name not in src_anims:
            sys.exit("REFUSED: %s has no clip named %s" % (src_path, name))
        sa = src_anims[name]
        na = {"name": name, "samplers": [], "channels": []}
        for sm in sa["samplers"]:
            na["samplers"].append({"input": add_accessor(bjs, bbin, sjs, sbin, sm["input"]),
                                   "output": add_accessor(bjs, bbin, sjs, sbin, sm["output"]),
                                   "interpolation": sm.get("interpolation", "LINEAR")})
        for ch in sa["channels"]:
            src_node = sjs["nodes"][ch["target"]["node"]].get("name")
            if src_node not in node_by_name:
                sys.exit("REFUSED: clip %s animates %s, which %s doesn't have" % (name, src_node, base_path))
            na["channels"].append({"sampler": ch["sampler"],
                                   "target": {"node": node_by_name[src_node], "path": ch["target"]["path"]}})
        old = [i for i, a in enumerate(bjs["animations"]) if a.get("name") == name]
        if old:
            bjs["animations"][old[0]] = na
            done.append(name + " (replaced)")
        else:
            bjs["animations"].append(na)
            done.append(name + " (new)")
    bbin = compact(bjs, bbin)
    write_glb(out_path, bjs, bbin)
    print("grafted into %s: %s" % (out_path, ", ".join(done)))


if __name__ == "__main__":
    if len(sys.argv) != 5:
        sys.exit(__doc__)
    graft(sys.argv[1], sys.argv[2], sys.argv[3], [n for n in sys.argv[4].split(",") if n])
