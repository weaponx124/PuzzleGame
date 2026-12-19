"""Helpers for writing .tscn nodes and sub-resources from Python (room conversions).

    b = Builder(prefix="gr")            # prefix keeps new sub-resource ids unique in a file
    b.ext("Script", "res://...", "id")  # new ext_resources
    b.N("Name", "Node3D", "Parent", position=(0, 1, 0))
    text = b.apply(scene_text)          # inserts ext_resources, sub_resources and nodes
"""
import re


class Raw(str):
    pass


def fmt(v):
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, float):
        s = "%.4f" % v
        return s.rstrip("0").rstrip(".") if "." in s else s
    if isinstance(v, int):
        return str(v)
    if isinstance(v, tuple):
        names = {2: "Vector2", 3: "Vector3", 4: "Color"}
        return "%s(%s)" % (names[len(v)], ", ".join(fmt(float(c)) for c in v))
    return str(v)


def E(i):
    return Raw(f'ExtResource("{i}")')


def S(i):
    return Raw(f'SubResource("{i}")')


def sn(s):
    return Raw(f'&"{s}"')


def q(s):
    return Raw('"' + s.replace("\\", "\\\\").replace('"', '\\"') + '"')


def psa(items):
    return Raw("PackedStringArray(" + ", ".join(q(s) for s in items) + ")")


def pia(items):
    return Raw("PackedInt32Array(" + ", ".join(str(i) for i in items) + ")")


class Builder:
    def __init__(self):
        self.exts, self.subs, self.nodes = [], [], []
        self._ids = set()

    def ext(self, typ, path, eid):
        self.exts.append(f'[ext_resource type="{typ}" path="{path}" id="{eid}"]\n')

    def sub(self, sid, typ, **props):
        if sid in self._ids:
            return sid
        self._ids.add(sid)
        s = f'[sub_resource type="{typ}" id="{sid}"]\n'
        for k, v in props.items():
            s += f"{k} = {fmt(v)}\n"
        self.subs.append(s)
        return sid

    def N(self, name, typ=None, parent=".", inst=None, **props):
        s = f'[node name="{name}"'
        if typ:
            s += f' type="{typ}"'
        if parent is not None:
            s += f' parent="{parent}"'
        if inst:
            s += f' instance=ExtResource("{inst}")'
        s += "]\n"
        for k, v in props.items():
            s += f"{k.replace('__', '/')} = {fmt(v)}\n"
        self.nodes.append(s)
        return name if parent == "." else f"{parent}/{name}"

    def mesh(self, name, parent, m, pos=None, rot=None, **kw):
        p = {}
        if pos:
            p["position"] = pos
        if rot:
            p["rotation_degrees"] = rot
        p.update(kw)
        p["mesh"] = S(m)
        return self.N(name, "MeshInstance3D", parent, **p)

    def hitbox(self, parent, shape, pos=None, layer=2, name="Hitbox"):
        path = self.N(name, "StaticBody3D", parent, collision_layer=layer, collision_mask=0)
        p = {"position": pos} if pos else {}
        self.N("Shape", "CollisionShape3D", path, **p, shape=S(shape))
        return path

    def box(self, sid, mat, size):
        return self.sub(sid, "BoxMesh", material=mat, size=size)

    def cyl(self, sid, mat, r, h, seg=24, r2=None):
        return self.sub(sid, "CylinderMesh", material=mat, top_radius=r, bottom_radius=r if r2 is None else r2,
                        height=h, radial_segments=seg)

    def boxshape(self, sid, size):
        return self.sub(sid, "BoxShape3D", size=size)

    def sphereshape(self, sid, r):
        return self.sub(sid, "SphereShape3D", radius=r)

    def glow_mat(self, sid, color, rough=0.25):
        """An emissive material of its own (for lamps a script lights up)."""
        return self.sub(sid, "StandardMaterial3D", albedo_color=color, roughness=rough, emission_enabled=True,
                        emission=color, emission_energy_multiplier=0.15)

    def label(self, name, parent, text, pos, px=0.0005, font="font_serif", fs=40, color=(0.98, 0.9, 0.7, 1),
              rot=None, **kw):
        p = {"font": E(font), "position": pos}
        if rot:
            p["rotation_degrees"] = rot
        p.update(pixel_size=px, text=q(text), font_size=fs, outline_size=0, modulate=color)
        p.update(kw)
        return self.N(name, "Label3D", parent, **p)

    def apply(self, text):
        """Insert the new ext_resources, sub_resources and nodes into a scene's text."""
        lines = text.split("\n")
        last_ext = max(i for i, ln in enumerate(lines) if ln.startswith("[ext_resource"))
        lines.insert(last_ext + 1, "".join(self.exts).rstrip("\n"))
        text = "\n".join(lines)
        i = text.index("\n[node ")
        text = text[:i] + "\n\n" + "\n".join(self.subs) + text[i:]
        return text.rstrip("\n") + "\n\n" + "\n".join(self.nodes)


def remove_path(text, path):
    """Remove one node (by path, e.g. "RingCabinet/Rings") and all its descendants."""
    parent, _, name = path.rpartition("/")
    parent = parent or "."
    out = []
    for b in re.split(r'(?m)^(?=\[)', text):
        m = re.match(r'\[node name="([^"]+)"[^\]]*?parent="([^"]*)"', b)
        if m and ((m.group(1) == name and m.group(2) == parent) or m.group(2) == path
                  or m.group(2).startswith(path + "/")):
            continue
        out.append(b)
    return "".join(out)


def set_prop(text, header_prefix, prop, value):
    """Set (or with value None, remove) prop in the block whose header starts with header_prefix."""
    i = text.index(header_prefix)
    j = text.find("\n[", i)
    j = len(text) if j < 0 else j
    blk = text[i:j]
    pat = rf'(?ms)^{re.escape(prop)} = ("(?:[^"\\]|\\.)*"|[^\n]*)\n?'
    if re.search(rf"(?m)^{re.escape(prop)} = ", blk):
        blk = re.sub(pat, "" if value is None else (lambda _: f"{prop} = {value}\n"), blk)
    elif value is not None:
        blk = blk.rstrip("\n") + f"\n{prop} = {value}\n"
    return text[:i] + blk + text[j:]
