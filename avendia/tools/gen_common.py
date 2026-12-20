"""Shared helpers for the res://data/defs/ generators (gen_zone1_content.py, gen_class_trees.py).

Generated .tres files are NEVER hand-edited (docs/data_ids.md §5): edit the generator tables and re-run.
Each generator declares the folders it owns; after writing, every .tres in those folders that this run
did not write is deleted, so removed content (e.g. cat_verdant_essence) cannot linger.
"""
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent / "data" / "defs"


def sn(x):
    """StringName literal."""
    return f'&"{x}"'


def arr_sn(items):
    return "Array[StringName]([" + ", ".join(sn(i) for i in items) + "])"


def arr_int(items):
    return "Array[int]([" + ", ".join(str(int(i)) for i in items) + "])"


def num(x):
    """Godot float literal (always has a decimal point or exponent)."""
    text = f"{float(x):.6g}"
    if "." not in text and "e" not in text and "n" not in text:
        text += ".0"
    return text


def string(x):
    return '"' + str(x).replace("\\", "\\\\").replace('"', '\\"') + '"'


def vec2(x, y):
    return f"Vector2({num(x)}, {num(y)})"


def color(r, g, b, a=1.0):
    return f"Color({num(r)}, {num(g)}, {num(b)}, {num(a)})"


def boolean(x):
    return "true" if x else "false"


def counts(d):
    """Dictionary[StringName, int]"""
    if not d:
        return "Dictionary[StringName, int]({\n})"
    return "Dictionary[StringName, int]({\n" + ",\n".join(f"{sn(k)}: {int(v)}" for k, v in d.items()) + "\n})"


def floats(d):
    """Dictionary[StringName, float]"""
    if not d:
        return "Dictionary[StringName, float]({\n})"
    return "Dictionary[StringName, float]({\n" + ",\n".join(f"{sn(k)}: {num(v)}" for k, v in d.items()) + "\n})"


def dict_array(entries):
    """Array[Dictionary] of {"key": value} entries; values must already be Godot literals."""
    parts = []
    for entry in entries:
        parts.append("{" + ", ".join(f'"{k}": {v}' for k, v in entry.items()) + "}")
    return "Array[Dictionary]([" + ", ".join(parts) + "])"


def resource(script, props, subs="", ext_extra=""):
    """Text of a .tres Resource. `script` is relative to res://data/defs/."""
    head = f'[gd_resource type="Resource" script_class="{Path(script).stem}" format=3]\n\n'
    head += f'[ext_resource type="Script" path="res://data/defs/{script}" id="1_def"]\n{ext_extra}\n'
    body = subs + '[resource]\nscript = ExtResource("1_def")\n'
    for k, v in props.items():
        body += f"{k} = {v}\n"
    return head + body


class Writer:
    def __init__(self):
        self.written = set()

    def write(self, rel, text):
        path = ROOT / rel
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text, encoding="utf-8", newline="\n")
        self.written.add(path.resolve())

    def clean(self, managed_dirs):
        """Delete every .tres under the managed folders that this run did not write."""
        removed = []
        for rel in managed_dirs:
            base = ROOT / rel
            if not base.exists():
                continue
            for path in sorted(base.rglob("*.tres")):
                if path.resolve() not in self.written:
                    path.unlink()
                    removed.append(path.relative_to(ROOT).as_posix())
            for folder in sorted((p for p in base.rglob("*") if p.is_dir()), reverse=True):
                if not any(folder.iterdir()):
                    folder.rmdir()
        return removed
