"""The baked layer: building it, and putting it on top of the table. Run with: npm run vlm-test"""

import json
import sys
from pathlib import Path

import pytest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import vlm_layer  # noqa: E402
from vlm_layer import LFS_POINTER, Layer, assemble, fingerprint, read_json, write_json  # noqa: E402


@pytest.fixture
def table(tmp_path):
    t = tmp_path / "table"
    docs = {"Walls": {"$type": "partgroup"},
            "Wall1": {"$type": "surface", "visible": True, "side_visible": True, "elasticity": 0.25, "height_top": 50.0},
            "Prim1": {"$type": "primitive", "visible": True, "friction": 0.1, "mesh": "meshes/Prim1.glb"},
            "Lane": {"$type": "surface", "visible": False, "elasticity": 0.5}}
    for n, d in docs.items():
        write_json(t / "parts" / f"{n}.json", d)
    write_json(t / "table.json", {"$type": "table", "tonemapper": 0, "materials": ["Metal"], "parts": list(docs)})
    write_json(t / "materials" / "Metal.json", {"$type": "material"})
    (t / "meshes").mkdir()
    (t / "meshes" / "Prim1.glb").write_bytes(b"mesh")
    return t


@pytest.fixture
def layer_dir(table, tmp_path):
    layer = Layer(table)
    layer.parts = {"VLM_Visuals": {"$type": "partgroup"}, "BM_Parts": {"$type": "primitive", "visible": True, "mesh": "meshes/BM_Parts.glb"}}
    layer.materials = {"VLM.Bake": {"$type": "material"}}
    bake = tmp_path / "bake.glb"
    bake.write_bytes(b"baked")
    layer.files["meshes/BM_Parts.glb"] = bake
    layer.table_fields["tonemapper"] = 1
    for n in ("Wall1", "Prim1"):
        layer.set(n, "visible", False)
        layer.baked[n] = fingerprint(table, layer.base[n])
    layer.script = "' baked\n"
    layer.write(tmp_path / "layer")
    return tmp_path / "layer"


def run(table, layer_dir, tmp_path):
    log = assemble(table, layer_dir, tmp_path / "out", "script\n")
    return tmp_path / "out", "\n".join(log)


def edit(path, **fields):
    write_json(path, {**read_json(path), **fields})


def test_assemble(table, layer_dir, tmp_path):
    out, log = run(table, layer_dir, tmp_path)
    td = read_json(out / "table.json")
    assert td["parts"] == ["Walls", "VLM_Visuals", "Wall1", "Prim1", "Lane", "BM_Parts"]    # groups first
    assert (td["materials"], td["tonemapper"]) == (["Metal", "VLM.Bake"], 1)
    wall = read_json(out / "parts" / "Wall1.json")
    assert (wall["visible"], wall["side_visible"], wall["elasticity"]) == (False, True, 0.25)
    assert (out / "meshes" / "BM_Parts.glb").read_bytes() == b"baked"
    assert (out / "script.vbs").read_text() == "script\n"
    assert "WARNING" not in log
    assert read_json(table / "parts" / "Wall1.json")["visible"] is True     # the table itself is not touched


def test_table_changes_are_picked_up(table, layer_dir, tmp_path):
    run(table, layer_dir, tmp_path)
    edit(table / "parts" / "Wall1.json", elasticity=0.75)
    write_json(table / "parts" / "New.json", {"$type": "surface", "visible": True})
    edit(table / "table.json", parts=["Walls", "Wall1", "Prim1", "Lane", "New"])
    out, log = run(table, layer_dir, tmp_path)
    wall = read_json(out / "parts" / "Wall1.json")
    assert (wall["elasticity"], wall["visible"]) == (0.75, False)
    assert read_json(out / "parts" / "New.json")["visible"] is True
    assert "WARNING" not in log                                             # physics only: the bake is still right


def test_warns_when_the_bake_is_out_of_date(table, layer_dir, tmp_path):
    edit(table / "parts" / "Wall1.json", height_top=60.0)
    (table / "meshes" / "Prim1.glb").write_bytes(b"other mesh")
    _, log = run(table, layer_dir, tmp_path)
    assert "changed since the bake" in log and "Wall1, Prim1" in log.replace("Prim1, Wall1", "Wall1, Prim1")
    (table / "parts" / "Wall1.json").unlink()
    edit(table / "table.json", parts=["Walls", "Prim1", "Lane"])
    out, log = run(table, layer_dir, tmp_path)
    assert "deleted from the table but still in the bake (bake again): Wall1" in log
    assert not (out / "parts" / "Wall1.json").exists()


def test_lfs_pointers_are_refused(table, layer_dir, tmp_path, capsys):
    (layer_dir / "meshes" / "BM_Parts.glb").write_bytes(LFS_POINTER + b".com/spec/v1\n")
    with pytest.raises(SystemExit):
        run(table, layer_dir, tmp_path)
    assert "git lfs pull" in capsys.readouterr().err


def test_same_name_in_table_and_layer(table, layer_dir, tmp_path, capsys):
    write_json(table / "parts" / "BM_Parts.json", {"$type": "primitive"})
    with pytest.raises(SystemExit):
        run(table, layer_dir, tmp_path)
    assert "is in both" in capsys.readouterr().err


def test_layer_overrides(table):
    layer = Layer(table)
    assert layer.set("Lane", "visible", False) is False                     # already so: no override
    assert layer.set("Wall1", "visible", False) and layer.overrides == {"Wall1": {"visible": False}}
    assert layer.set("Wall1", "visible", True) and not layer.overrides["Wall1"]
    with pytest.raises(SystemExit):
        layer.set("Wall1", "no_such_field", 1)


def test_write_removes_what_an_earlier_bake_left(table, layer_dir):
    layer = Layer(table)
    layer.parts = {"BM_Other": {"$type": "primitive"}}
    layer.write(layer_dir)
    assert [p.name for p in (layer_dir / "parts").iterdir()] == ["BM_Other.json"]
    assert not list((layer_dir / "meshes").iterdir())


def test_committed_layer():
    """The layer in the repo belongs to the table in the repo."""
    root = vlm_layer.ROOT
    if not (root / "table-vlm" / "overrides.json").exists():
        pytest.skip("no baked layer")
    ov = json.loads((root / "table-vlm" / "overrides.json").read_text(encoding="utf-8"))
    for folder, names in ov["added"].items():
        missing = [n for n in names if not (root / "table-vlm" / folder / f"{n}.json").exists()]
        assert not missing, f"{folder} listed without a file"
    meshes = {read_json(p).get("mesh") for p in (root / "table-vlm" / "parts").glob("*.json")} - {None}
    assert meshes == {f"meshes/{p.name}" for p in (root / "table-vlm" / "meshes").glob("*.glb")}
