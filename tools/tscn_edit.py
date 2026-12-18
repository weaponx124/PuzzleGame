"""Small helpers for editing hand-written .tscn files from scripts (used by one-off edits)."""
import re


def blocks(s):
    """Split a .tscn into (header_text, [block_text...]) where each block starts with '['."""
    parts = re.split(r'(?m)^(?=\[)', s)
    return parts


def remove_nodes(s, names):
    """Remove top-level nodes (parent=".") with these names, and all their descendants."""
    out = []
    for b in blocks(s):
        m = re.match(r'\[node name="([^"]+)"[^\]]*?(?:parent="([^"]*)")?[^\]]*\]', b)
        if m:
            name, parent = m.group(1), m.group(2)
            if parent == "." and name in names:
                continue
            if parent and parent.split("/")[0] in names and parent != ".":
                continue
        out.append(b)
    return "".join(out)


def remove_node_path(s, path):
    """Remove one node by path ("Lamp/Stem") and its descendants."""
    parent, _, name = path.rpartition("/")
    parent = parent or "."
    out = []
    for b in blocks(s):
        m = re.match(r'\[node name="([^"]+)"[^\]]*?parent="([^"]*)"', b)
        if m and ((m.group(1) == name and m.group(2) == parent) or m.group(2) == path or m.group(2).startswith(path + "/")):
            continue
        out.append(b)
    return "".join(out)


def add_ext(s, line):
    """Insert an ext_resource line after the last existing one."""
    if line.strip() in s:
        return s
    exts = list(re.finditer(r'(?m)^\[ext_resource .*\]\n', s))
    at = exts[-1].end()
    return s[:at] + line.rstrip("\n") + "\n" + s[at:]


def set_prop(s, node_header_regex, prop, value):
    """Set (or add) a property on the node whose header matches the regex."""
    m = re.search(node_header_regex, s)
    assert m, node_header_regex
    end = s.find("\n[", m.end())
    end = len(s) if end < 0 else end
    block = s[m.start():end]
    if re.search(r'(?m)^%s = ' % re.escape(prop), block):
        block = re.sub(r'(?m)^%s = .*$' % re.escape(prop), f"{prop} = {value}", block)
    else:
        block = block.rstrip("\n") + f"\n{prop} = {value}\n"
    return s[:m.start()] + block + s[end:]
