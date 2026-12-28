"""The pack files we write must be the ones vpinball would write."""

import json
from pathlib import Path

import pytest

from psc.table import dump_json, parse_json, vp_float

PACK = Path(__file__).resolve().parents[3] / "table"


@pytest.mark.parametrize("value, text", [
    (0.3, "0.30000001192092896"),
    (518.7351684570313, "518.7351684570313"),       # Python's repr ends with 2
    (804.7673950195312, "804.7673950195313"),
    (-302.98374076342736, "-302.9837341308594"),    # more precise than vpinball can store
    (0.3298344016075134, "0.32983440160751343"),    # one digit more than Python's repr
    (0, "0.0"), (-0.0, "-0.0"), (100000, "100000.0"), (1e16, "1.0000000272564224e+16"),
])
def test_vp_float(value, text):
    assert vp_float(value) == text


@pytest.mark.skipif(not PACK.is_dir(), reason="no table pack")
def test_table_pack_format():
    """Every file of the pack, as read by the plain json module (numbers formatted from scratch)."""
    drifted = [str(path.relative_to(PACK)) for path in sorted(PACK.rglob("*.json"))
               if dump_json(json.loads(path.read_text(encoding="utf-8"))) != path.read_text(encoding="utf-8")]
    assert not drifted, "not written like vpinball does (use psc.table.dump_json)"


def test_untouched_numbers_keep_their_text():
    raw = '{\n  "x": 0.1\n}'
    assert dump_json(parse_json(raw)) == raw
