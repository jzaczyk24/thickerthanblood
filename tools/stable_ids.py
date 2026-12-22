#!/usr/bin/env python3
"""Keeps generated scenes' ids steady, so rebuilding changes only what changed.

    python3 tools/stable_ids.py OLD_DIR SCENE.tscn [SCENE.tscn ...]

Godot gives every node, sub-resource and external resource in a saved scene
a random id. The level builders make their scenes from scratch, so each run
would rewrite every one. After a build, this puts back the ids the same
nodes and resources had in the copy under OLD_DIR (same relative path), and
derives new ones from the node's or resource's own path. Building twice then
gives byte-identical files. tools/build_whitestone_all.sh runs it.
Standard library only.
"""
import hashlib
import os
import re
import sys

EXT = re.compile(r'^\[ext_resource .*?path="([^"]+)" id="([^"]+)"\]$', re.M)
SUB = re.compile(r'^\[sub_resource type="([^"]+)" id="([^"]+)"\]$', re.M)
NODE = re.compile(r'^\[node name="((?:[^"\\]|\\.)*)"(?: type="[^"]*")?(?: parent="([^"]*)")?.*? unique_id=(\d+)', re.M)
REF = re.compile(r'(?:Sub|Ext)Resource\("([^"]+)"\)')


def digest(text):
    return hashlib.md5(text.encode()).hexdigest()


def survey(text):
    """{key: id} for nodes, external resources and sub-resources. A
    sub-resource is known by what first uses it."""
    nodes, exts, subs = {}, {}, {}
    for m in EXT.finditer(text):
        exts.setdefault(m[1], m[2])
    for m in NODE.finditer(text):
        nodes[(m[2] or "") + "/" + m[1]] = m[3]
    kinds = {m[2]: m[1] for m in SUB.finditer(text)}
    seen, section, count = set(), "", {}
    for line in text.split("\n"):
        if line.startswith("["):
            node = NODE.match(line)
            head = SUB.match(line)
            section = "node " + (node[2] or "") + "/" + node[1] if node else "sub" if head else line
        for used in REF.findall(line):
            if used in kinds and used not in seen and not section == "sub":
                seen.add(used)
                key = "%s %s %s" % (kinds[used], section, line.split(" = ")[0])
                count[key] = count.get(key, 0) + 1
                subs["%s #%d" % (key, count[key])] = used
    for i, (used, kind) in enumerate((k, v) for k, v in kinds.items() if k not in seen):
        subs["%s inner #%d" % (kind, i)] = used
    return nodes, exts, subs


def steady(new, old, name):
    n_nodes, n_exts, n_subs = survey(new)
    o_nodes, o_exts, o_subs = survey(old)
    nodes, taken = {}, set()
    for key, current in n_nodes.items():
        want = o_nodes.get(key)
        salt = 0
        while want is None or want in taken:
            want = str(int(digest("%s:%s:%d" % (name, key, salt))[:8], 16) % 2147483646 + 1)
            salt += 1
        taken.add(want)
        nodes[current] = want
    ids, used = {}, set()
    for current_map, old_map, make in ((n_exts, o_exts, lambda k, c: c.split("_")[0] + "_" + digest(k)[:5]),
                                       (n_subs, o_subs, lambda k, c: c.rsplit("_", 1)[0] + "_" + digest(name + k)[:5])):
        for key, current in current_map.items():
            want = old_map.get(key) or make(key, current)
            salt = 0
            while want in used:
                salt += 1
                want = make(key + str(salt), current)
            used.add(want)
            ids[current] = want
    new = re.sub(r'(unique_id=)(\d+)', lambda m: m[1] + nodes.get(m[2], m[2]), new)
    new = REF.sub(lambda m: m[0].replace(m[1], ids.get(m[1], m[1])), new)
    return re.sub(r'^(\[(?:ext|sub)_resource .*id=")([^"]+)("\])$', lambda m: m[1] + ids.get(m[2], m[2]) + m[3], new, flags=re.M)


def main(old_dir, scenes):
    for scene in scenes:
        with open(scene) as f:
            new = f.read()
        old_path = os.path.join(old_dir, scene)
        old = ""
        if os.path.exists(old_path):
            with open(old_path) as f:
                old = f.read()
        with open(scene, "w") as f:
            f.write(steady(new, old, scene))


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2:])
