#!/usr/bin/env python3
"""Retouches des modèles 3D (.glb) générés par Meshy pour les skins de la boutique.

    python3 tools/glb_tool.py info  modele.glb
    python3 tools/glb_tool.py fix   entree.glb sortie.glb [--turn] [--drop-small 0.2] [--max-texture 1024]

  --turn          tourne le modèle d'un demi-tour (axe vertical) : Meshy oriente l'avant
                  vers +Z (convention glTF), Roblox regarde vers -Z ;
  --drop-small F  retire les morceaux séparés qui font moins de F × le nombre de triangles
                  (ex. les « yeux » collés dans les trous du loup) ;
  --max-texture N réduit les textures à N pixels de côté au plus (Roblox ne dépasse pas 1024),
                  en JPEG qualité 88.
Nécessite numpy et Pillow.
"""
import io
import json
import struct
import sys

import numpy as np
from PIL import Image

JSON_CHUNK, BIN_CHUNK = 0x4E4F534A, 0x004E4942
COMPONENTS = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}
DTYPES = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}


def read_glb(path):
    data = open(path, "rb").read()
    magic, _version, _length = struct.unpack_from("<III", data, 0)
    assert magic == 0x46546C67, "pas un fichier .glb"
    off, js, bin_ = 12, None, b""
    while off < len(data):
        clen, ctype = struct.unpack_from("<II", data, off)
        chunk = data[off + 8: off + 8 + clen]
        if ctype == JSON_CHUNK:
            js = json.loads(chunk)
        elif ctype == BIN_CHUNK:
            bin_ = chunk
        off += 8 + clen
    views = []
    for bv in js["bufferViews"]:
        start = bv.get("byteOffset", 0)
        views.append(bytearray(bin_[start: start + bv["byteLength"]]))
    return js, views


def write_glb(path, js, views):
    blob = bytearray()
    for bv, raw in zip(js["bufferViews"], views):
        while len(blob) % 4:
            blob.append(0)
        bv["byteOffset"] = len(blob)
        bv["byteLength"] = len(raw)
        blob += raw
    while len(blob) % 4:
        blob.append(0)
    js["buffers"] = [{"byteLength": len(blob)}]
    text = json.dumps(js, separators=(",", ":")).encode()
    while len(text) % 4:
        text += b" "
    total = 12 + 8 + len(text) + 8 + len(blob)
    out = struct.pack("<III", 0x46546C67, 2, total)
    out += struct.pack("<II", len(text), JSON_CHUNK) + text
    out += struct.pack("<II", len(blob), BIN_CHUNK) + bytes(blob)
    open(path, "wb").write(out)


def accessor(js, views, i):
    a = js["accessors"][i]
    assert "byteStride" not in js["bufferViews"][a["bufferView"]], "données entrelacées non gérées"
    comps = COMPONENTS[a["type"]]
    arr = np.frombuffer(bytes(views[a["bufferView"]]), dtype=DTYPES[a["componentType"]],
                        count=a["count"] * comps, offset=a.get("byteOffset", 0))
    return arr.reshape(-1, comps).copy() if comps > 1 else arr.copy()


def put_accessor(js, views, i, arr):
    """Réécrit les données d'un accesseur (même taille, ou plus petit s'il a sa vue à lui)."""
    a = js["accessors"][i]
    raw = np.ascontiguousarray(arr.astype(DTYPES[a["componentType"]])).tobytes()
    view = a["bufferView"]
    shared = [k for k, other in enumerate(js["accessors"]) if other.get("bufferView") == view and k != i]
    start = a.get("byteOffset", 0)
    if shared:
        assert len(raw) == a["count"] * np.dtype(DTYPES[a["componentType"]]).itemsize * COMPONENTS[a["type"]]
        views[view][start: start + len(raw)] = raw
    else:
        views[view] = bytearray(raw)
        a["byteOffset"] = 0
    a["count"] = len(arr)
    if arr.ndim == 2 and "min" in a:
        a["min"] = [float(v) for v in arr.min(0)]
        a["max"] = [float(v) for v in arr.max(0)]
    elif arr.ndim == 1 and "min" in a:
        a["min"], a["max"] = [int(arr.min())], [int(arr.max())]


def components(pos, tris):
    """Morceaux séparés (les sommets dédoublés aux coutures de texture sont soudés)."""
    q = np.round(pos / 1e-4).astype(np.int64)
    _, weld = np.unique(q, axis=0, return_inverse=True)
    weld = weld.reshape(-1)
    parent = np.arange(weld.max() + 1)

    def find(x):
        while parent[x] != x:
            parent[x] = parent[parent[x]]
            x = parent[x]
        return x

    for t in weld[tris]:
        a, b, c = find(t[0]), find(t[1]), find(t[2])
        parent[b] = a
        parent[c] = a
    return np.array([find(v) for v in weld[tris[:, 0]]])


def info(path):
    js, views = read_glb(path)
    for m in js["meshes"]:
        for p in m["primitives"]:
            pos = accessor(js, views, p["attributes"]["POSITION"])
            tris = accessor(js, views, p["indices"]).reshape(-1, 3)
            roots = components(pos, tris)
            sizes = sorted((int((roots == r).sum()) for r in np.unique(roots)), reverse=True)
            print(f"{len(tris)} triangles, {len(pos)} sommets, morceaux : {sizes}")
            print("  boîte :", pos.min(0).round(3), pos.max(0).round(3))
    for im in js.get("images", []):
        pil = Image.open(io.BytesIO(bytes(views[im["bufferView"]])))
        print("  texture :", im.get("mimeType"), pil.size, len(views[im["bufferView"]]) // 1024, "Ko")


def fix(src, dst, turn=False, drop_small=0.0, max_texture=0):
    js, views = read_glb(src)
    for m in js["meshes"]:
        for p in m["primitives"]:
            if drop_small > 0:
                pos = accessor(js, views, p["attributes"]["POSITION"])
                tris = accessor(js, views, p["indices"]).reshape(-1, 3)
                roots = components(pos, tris)
                keep = np.zeros(len(tris), dtype=bool)
                for r in np.unique(roots):
                    mask = roots == r
                    if mask.sum() >= drop_small * len(tris):
                        keep |= mask
                print(f"  {len(tris) - keep.sum()} triangles retirés sur {len(tris)}")
                put_accessor(js, views, p["indices"], tris[keep].reshape(-1))
            if turn:
                for attr in ("POSITION", "NORMAL"):
                    if attr in p["attributes"]:
                        arr = accessor(js, views, p["attributes"][attr])
                        arr[:, 0] *= -1
                        arr[:, 2] *= -1
                        put_accessor(js, views, p["attributes"][attr], arr)
    if max_texture > 0:
        for im in js.get("images", []):
            pil = Image.open(io.BytesIO(bytes(views[im["bufferView"]]))).convert("RGB")
            if max(pil.size) > max_texture:
                pil = pil.resize((max_texture, max_texture * pil.size[1] // pil.size[0]), Image.LANCZOS)
            buf = io.BytesIO()
            pil.save(buf, "JPEG", quality=88, optimize=True)
            views[im["bufferView"]] = bytearray(buf.getvalue())
            im["mimeType"] = "image/jpeg"
    write_glb(dst, js, views)


if __name__ == "__main__":
    args = sys.argv[1:]
    if len(args) >= 2 and args[0] == "info":
        for f in args[1:]:
            print(f)
            info(f)
    elif len(args) >= 3 and args[0] == "fix":
        opts = args[3:]
        fix(args[1], args[2],
            turn="--turn" in opts,
            drop_small=float(opts[opts.index("--drop-small") + 1]) if "--drop-small" in opts else 0.0,
            max_texture=int(opts[opts.index("--max-texture") + 1]) if "--max-texture" in opts else 0)
    else:
        print(__doc__)
