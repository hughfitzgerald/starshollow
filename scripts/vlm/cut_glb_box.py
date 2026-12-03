# /// script
# dependencies = ["numpy"]
# ///
"""One-off source-art edit: cut a box out of a VPX pack .glb mesh (e.g. a storefront out of a toy).

Triangles wholly inside the box are dropped; triangles crossing its faces are clipped, keeping the
part outside (new vertices interpolate position, normal and UV). Existing vertices keep their exact
bytes and order; new ones are appended (unreferenced old ones stay: harmless, and keeps the diff small).

The box is given in table space, Blender-style millimetres (x right, y up-table, z up), where the glb's
(x, y, z) metres map to (x, -z, y) - true for a pack primitive at the origin with size 1 and no rotation,
as VPX writes them (check the part's JSON). Box sides: u along --tangent, d along --normal (both in the
x/y plane), z up:
    uv run scripts/vlm/cut_glb_box.py starshollow/meshes/LukesDiner.glb \\
        --normal 0.69 -0.73 --u -50.6 -2.3 --d 243 256 --z -1e9 26.2 [--write]
Without --write it only reports.
"""
import argparse, json, struct, sys
import numpy as np


def read_glb(path):
    f = open(path, "rb").read()
    magic, ver, length = struct.unpack("<4sII", f[:12])
    assert magic == b"glTF" and ver == 2
    cl, ct = struct.unpack("<II", f[12:20])
    assert ct == 0x4E4F534A
    j = json.loads(f[20:20 + cl])
    off = 20 + cl
    bl, bt = struct.unpack("<II", f[off:off + 8])
    assert bt == 0x004E4942
    return j, f[off + 8:off + 8 + bl]


def accessor(j, buf, i):
    a = j["accessors"][i]; v = j["bufferViews"][a["bufferView"]]
    dt = {5126: np.float32, 5125: np.uint32, 5123: np.uint16}[a["componentType"]]
    n = {"VEC3": 3, "VEC2": 2, "SCALAR": 1}[a["type"]]
    o = v.get("byteOffset", 0) + a.get("byteOffset", 0)
    arr = np.frombuffer(buf, dt, a["count"] * n, o)
    return arr.reshape(-1, n) if n > 1 else arr


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("glb")
    ap.add_argument("--normal", nargs=2, type=float, required=True, help="x y of the box's d axis (table space)")
    ap.add_argument("--u", nargs=2, type=float, required=True)
    ap.add_argument("--d", nargs=2, type=float, required=True)
    ap.add_argument("--z", nargs=2, type=float, required=True)
    ap.add_argument("--write", action="store_true")
    a = ap.parse_args()

    j, buf = read_glb(a.glb)
    pr = j["meshes"][0]["primitives"]
    assert len(j["meshes"]) == 1 and len(pr) == 1 and pr[0].get("mode", 4) == 4
    pr = pr[0]
    P = accessor(j, buf, pr["attributes"]["POSITION"]).astype(np.float64)
    N = accessor(j, buf, pr["attributes"]["NORMAL"]).astype(np.float64)
    UV = accessor(j, buf, pr["attributes"]["TEXCOORD_0"]).astype(np.float64)
    I = accessor(j, buf, pr["indices"]).reshape(-1, 3)

    n = np.array(a.normal, float); n /= np.linalg.norm(n)
    t = np.array([-n[1], n[0]])                     # tangent: n turned +90 deg, (0.69,-0.73) -> (0.73,0.69)
    W = lambda p: np.stack([p[..., 0], -p[..., 2], p[..., 1]], -1) * 1000.0
    # half-spaces f(p) >= 0 that together are the box (p in table mm)
    planes = [
        lambda q: (q[..., :2] @ t) - a.u[0], lambda q: a.u[1] - (q[..., :2] @ t),
        lambda q: (q[..., :2] @ n) - a.d[0], lambda q: a.d[1] - (q[..., :2] @ n),
        lambda q: q[..., 2] - a.z[0],        lambda q: a.z[1] - q[..., 2],
    ]
    Wv = W(P)
    F = np.stack([pl(Wv) for pl in planes], -1)          # per vertex, per plane
    Ft = F[I]                                             # tri, vert, plane
    inside_all = (Ft >= 0).all(axis=(1, 2))               # wholly inside: drop
    # a triangle needs clipping if no single plane has it wholly outside, and it isn't wholly inside
    out_by_one = (Ft < 0).all(axis=1).any(axis=1)
    clip = ~inside_all & ~out_by_one
    keep = ~inside_all & out_by_one

    newP, newN, newUV, newTris = [], [], [], []
    base = len(P)

    def clip_poly(poly, k, keep_positive):
        # poly: list of (pos glb, nrm, uv); keep the side where plane k >= 0 (or < 0)
        res = []
        sgn = 1.0 if keep_positive else -1.0
        vals = [sgn * planes[k](W(np.array(v[0]))) for v in poly]
        for i in range(len(poly)):
            A, B = poly[i], poly[(i + 1) % len(poly)]
            fa, fb = vals[i], vals[(i + 1) % len(poly)]
            if fa >= 0:
                res.append(A)
            if (fa >= 0) != (fb >= 0):
                s = fa / (fa - fb)
                res.append(tuple(A[c] + (B[c] - A[c]) * s for c in range(3)))
        return res

    n_pieces = 0
    for ti in np.where(clip)[0]:
        rest = [(P[v], N[v], UV[v]) for v in I[ti]]
        for k in range(len(planes)):
            if len(rest) < 3:
                break
            outside = clip_poly(rest, k, keep_positive=False)
            if len(outside) >= 3:
                ids = []
                for p_, n_, uv_ in outside:
                    ids.append(base + len(newP))
                    newP.append(p_); newN.append(n_ / (np.linalg.norm(n_) or 1)); newUV.append(uv_)
                for q in range(1, len(ids) - 1):
                    newTris.append((ids[0], ids[q], ids[q + 1]))
                n_pieces += 1
            rest = clip_poly(rest, k, keep_positive=True)
        # what is left in 'rest' is inside the box: dropped

    print(f"{len(I)} triangles: {inside_all.sum()} dropped (inside), {clip.sum()} clipped -> {len(newTris)} triangles "
          f"({len(newP)} new vertices), {keep.sum()} untouched")
    if not a.write:
        return

    P2 = np.concatenate([accessor(j, buf, pr["attributes"]["POSITION"]), np.array(newP, np.float32).reshape(-1, 3)])
    N2 = np.concatenate([accessor(j, buf, pr["attributes"]["NORMAL"]), np.array(newN, np.float32).reshape(-1, 3)])
    U2 = np.concatenate([accessor(j, buf, pr["attributes"]["TEXCOORD_0"]), np.array(newUV, np.float32).reshape(-1, 2)])
    I2 = np.concatenate([I[keep], np.array(newTris, np.uint32).reshape(-1, 3)]).astype(np.uint32).ravel()
    blobs = [P2.astype(np.float32).tobytes(), N2.astype(np.float32).tobytes(), U2.astype(np.float32).tobytes(), I2.tobytes()]
    acc = {pr["attributes"]["POSITION"]: (P2, blobs[0]), pr["attributes"]["NORMAL"]: (N2, blobs[1]),
           pr["attributes"]["TEXCOORD_0"]: (U2, blobs[2]), pr["indices"]: (I2, blobs[3])}
    assert sorted(acc) == list(range(len(j["accessors"]))) and len(j["bufferViews"]) == 4
    out = b""
    for i in range(len(j["accessors"])):
        arr, blob = acc[i]
        av = j["accessors"][i]; bv = j["bufferViews"][av["bufferView"]]
        bv["byteOffset"] = len(out); bv["byteLength"] = len(blob)
        if bv["byteOffset"] == 0:
            bv.pop("byteOffset")
        av["count"] = int(arr.shape[0]) if arr.ndim > 1 else int(arr.size)
        if "min" in av:
            av["min"] = [float(x) for x in arr.min(0)]; av["max"] = [float(x) for x in arr.max(0)]
        out += blob
        out += b"\0" * (-len(out) % 4)
    j["buffers"][0]["byteLength"] = len(out)
    js = json.dumps(j, separators=(",", ":")).encode()
    js += b" " * (-len(js) % 4)
    glb = struct.pack("<4sII", b"glTF", 2, 12 + 8 + len(js) + 8 + len(out))
    glb += struct.pack("<II", len(js), 0x4E4F534A) + js + struct.pack("<II", len(out), 0x004E4942) + out
    open(a.glb, "wb").write(glb)
    print(f"wrote {a.glb}: {len(I2) // 3} triangles, {len(P2)} vertices")


if __name__ == "__main__":
    main()
