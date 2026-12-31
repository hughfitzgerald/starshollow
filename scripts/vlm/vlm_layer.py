"""
The baked layer (table-vlm/): what the VLM bake adds to the table, kept next to table/ in git.

    table-vlm/
        parts/ meshes/ images/ materials/ renderprobes/    files the bake adds, as in a table pack
        overrides.json    fields the bake changes on the table's own parts (mostly visible: false),
                          table.json fields, and the order of the added parts
        vlm.vbs           script of the bake: VLM's arrays, light sync table, moving parts

vlm_finish.py writes it from VLM's export. vlm_assemble.py puts it on top of table/ to get the
playable VLM table: table/ stays the only copy of everything else (physics, script, sounds, art).
"""

import hashlib
import json
import shutil
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "scripts" / "psc" / "src"))
from psc.table import dump_json, parse_json  # noqa: E402

FOLDERS = ("parts", "collections", "materials", "renderprobes", "images", "sounds", "fonts", "meshes")
LISTS = ("parts", "materials", "renderprobes")      # table.json lists the layer can add to
GROUPS = ("VLM_Visuals", "VLM_Lightmaps")
LFS_POINTER = b"version https://git-lfs"

# Fields that don't change what is baked: a change to one needs no new bake. Anything else does.
# color, intensity: light colours come from the rules; the bake's energies are mostly in spec.yaml.
NOT_BAKED = {
    "collidable", "elasticity", "elasticity_falloff", "friction", "scatter", "threshold", "hitEvent", "hit_event",
    "overwrite_physics", "override_physics", "physics_material", "collision_reduction_factor", "toy", "force", "mass",
    "strength", "damping", "gravity_factor", "two_way", "enabled", "droppable", "is_dropped", "drop_speed",
    "raise_delay", "hit_height", "hit_accuracy", "fall_through", "legacy_mode", "return", "ramp_up",
    "torque_damping", "torque_damping_angle", "slingshot_animation", "slingshot_force", "slingshot_threshold",
    "left_wall_height", "right_wall_height", "is_bottom_solid", "timer_enabled", "timer_interval",
    "ui_locked", "ui_visible", "ui_show_texture", "ui_edge_factor", "show_in_editor", "legacy_layer", "named_layer",
    "part_group", "color", "color2", "intensity", "blink_interval", "blink_pattern", "fader", "fade_speed_up",
    "fade_speed_down", "state", "state_src_link", "reflection_enabled", "reflection_probe", "reflection_strength",
    "refraction_probe", "refraction_thickness", "static_rendering", "depth_bias", "lightmap", "mesh_file",
}


def die(msg):
    print(f"error: {msg}", file=sys.stderr)
    sys.exit(1)


def read_json(path):
    """A pack file. Numbers keep their text, so what isn't changed is written back as it was."""
    return parse_json(path.read_text(encoding="utf-8"))


def write_json(path, doc):
    """The text VPX itself would write (json.dump prints some numbers differently)."""
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(dump_json(doc), encoding="utf-8", newline="\n")


def read_docs(folder):
    """{name: doc} for a pack folder of JSON files. A doc holds its name only when its file can't."""
    out = {}
    for p in sorted(folder.glob("*.json")):
        d = read_json(p)
        out[d.get("name", p.stem)] = d
    return out


def fingerprint(pack, doc):
    """Hash of what the bake shows of a part: its fields except NOT_BAKED, and its mesh."""
    h = hashlib.sha1(json.dumps({k: v for k, v in doc.items() if k not in NOT_BAKED}, sort_keys=True).encode())
    if doc.get("mesh"):
        h.update((pack / doc["mesh"]).read_bytes())
    return h.hexdigest()[:12]


class Layer:
    """The layer being built: the bake's own parts, and overrides on the table's parts."""

    def __init__(self, table):
        self.table_dir = table
        self.base = read_docs(table / "parts")
        self.table = read_json(table / "table.json")
        self.parts = {}                 # added parts, in table.json order
        self.materials = {}
        self.renderprobes = {}
        self.files = {}                 # other added files: path in the pack -> source Path or doc
        self.overrides = {}             # name of a table part -> {field: value}
        self.table_fields = {}
        self.script = ""
        self.baked = {}                 # name of a baked table part -> fingerprint

    def names(self):
        return [*self.base, *self.parts]

    def part(self, name):
        """A part as it will be in the VLM table, or None."""
        if name in self.parts:
            return self.parts[name]
        if name in self.base:
            return {**self.base[name], **self.overrides.get(name, {})}
        return None

    def set(self, name, field, value):
        """Set a field of a part, which must have it (pack field names may change). True if it changed."""
        d = self.part(name)
        if d is None:
            die(f"{name}: no such part")
        if field not in d:
            die(f"{name}: field '{field}' not in the pack JSON")
        if d[field] == value:
            return False
        if name in self.parts:
            d[field] = value
        elif self.base[name][field] == value:
            self.overrides[name].pop(field)             # back to the table's own value
        else:
            self.overrides.setdefault(name, {})[field] = value
        return True

    def write(self, dest):
        """Write the layer, updating only what changed and removing what an earlier bake left."""
        new = {}
        for folder in ("parts", "materials", "renderprobes"):
            for name, d in getattr(self, folder).items():
                new[f"{folder}/{name}.json"] = d
        new.update(self.files)
        new["overrides.json"] = {
            "_comment": "Written by scripts/vlm/vlm_finish.py from the VLM bake. Don't edit: change scripts/vlm/spec.yaml or the table.",
            "table": self.table_fields,
            "parts": {n: self.overrides[n] for n in sorted(self.overrides) if self.overrides[n]},
            "added": {k: list(getattr(self, k)) for k in LISTS},
            "baked": dict(sorted(self.baked.items())),
        }
        new["vlm.vbs"] = self.script
        changed = 0
        for rel, src in new.items():
            data = (src.read_bytes() if isinstance(src, Path) else
                    (src if isinstance(src, str) else dump_json(src)).encode("utf-8"))
            p = dest / rel
            if not p.exists() or p.read_bytes() != data:
                p.parent.mkdir(parents=True, exist_ok=True)
                p.write_bytes(data)
                changed += 1
        removed = 0
        for folder in FOLDERS:
            for p in (dest / folder).glob("*"):
                if p.is_file() and p.name != ".DS_Store" and f"{folder}/{p.name}" not in new:
                    p.unlink()
                    removed += 1
        return len(new), changed, removed


def assemble(table, layer, out, script):
    """table/ + the layer -> out, a complete pack. Only touches the files that changed. Returns log lines."""
    log = []
    ov = json.loads((layer / "overrides.json").read_text(encoding="utf-8"))
    files = {}                          # path in the pack -> source Path or bytes
    for p in table.rglob("*"):
        rel = p.relative_to(table)
        if p.is_file() and rel.parts[0] != "cache" and not any(x.startswith(".") for x in rel.parts):
            files[rel.as_posix()] = p
    for folder in FOLDERS:
        for p in (layer / folder).glob("*"):
            if p.name.startswith("."):
                continue
            rel = f"{folder}/{p.name}"
            if rel in files:
                die(f"{rel} is in both {table.name}/ and {layer.name}/: rename the table's own")
            files[rel] = p
    pointers = [rel for rel, p in files.items() if layer in p.parents and p.stat().st_size < 1024 and p.read_bytes().startswith(LFS_POINTER)]
    if pointers:
        die(f"{len(pointers)} files of {layer.name}/ are Git LFS pointers, not the real files. Run: git lfs install && git lfs pull")

    doc = lambda x: dump_json(x).encode("utf-8")
    n = 0
    for name, fields in ov["parts"].items():
        rel = f"parts/{name}.json"
        if rel not in files:
            continue                    # reported below, with the baked parts
        d = read_json(files[rel])
        gone = [k for k in fields if k not in d]
        if gone:
            die(f"{rel} no longer has {', '.join(gone)}: bake again, or run vlm-finish")
        d.update(fields)
        files[rel] = doc(d)
        n += 1
    log.append(f"{len(files)} files: {table.name}/ + {layer.name}/, with overrides on {n} parts")

    td = read_json(table / "table.json")
    td.update(ov["table"])
    for k in LISTS:
        added = ov["added"][k]
        if k == "parts":                # VPX lists part groups first
            groups = [x for x in added if x in GROUPS]
            at = next((i for i, x in enumerate(td[k]) if read_json(table / "parts" / f"{x}.json").get("$type") != "partgroup"), len(td[k]))
            td[k] = td[k][:at] + groups + td[k][at:] + [x for x in added if x not in GROUPS]
        else:
            td[k] = td.get(k, []) + [x for x in added if x not in td.get(k, [])]
    files["table.json"] = doc(td)
    files["script.vbs"] = script.encode("utf-8")

    # What moved or changed looks since the bake, which still shows it the old way
    stale, missing = [], []
    for name, fp in ov["baked"].items():
        p = table / "parts" / f"{name}.json"
        if not p.exists():
            missing.append(name)
        elif fingerprint(table, read_json(p)) != fp:
            stale.append(name)
    if stale:
        log.append(f"WARNING: changed since the bake, which still shows the old version (bake again): {', '.join(stale)}")
    if missing:
        log.append(f"WARNING: deleted from the table but still in the bake (bake again): {', '.join(missing)}")

    for rel, src in files.items():
        dst = out / rel
        if isinstance(src, bytes):
            if not dst.exists() or dst.read_bytes() != src:
                dst.parent.mkdir(parents=True, exist_ok=True)
                dst.write_bytes(src)
        else:
            a, b = src.stat(), dst.stat() if dst.exists() else None
            if b is None or (a.st_size, int(a.st_mtime)) != (b.st_size, int(b.st_mtime)):
                dst.parent.mkdir(parents=True, exist_ok=True)
                shutil.copy2(src, dst)
    for folder in FOLDERS:              # VPX loads every file it finds there
        for p in (out / folder).glob("*"):
            if p.is_file() and f"{folder}/{p.name}" not in files:
                p.unlink()
    return log
