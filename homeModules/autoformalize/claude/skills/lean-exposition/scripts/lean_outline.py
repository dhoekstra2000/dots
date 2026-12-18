#!/usr/bin/env python3
"""Outline the declarations of a Lean 4 project and their project-internal dependencies.

Usage:
    lean_outline.py [--root PROJECT_ROOT] [--json | --tikz] [--only NAME,NAME,...] SCOPE...

SCOPE is one or more .lean files or directories (relative to the current directory or absolute).
Every .lean file of the project (outside .lake/) is parsed so that dependencies on declarations
outside the scope are detected too; only the declarations in SCOPE are reported.

Default output is Markdown: per file, each declaration with kind, line range, the project
declarations its *statement* mentions and the ones its *proof/body* uses, and whether it contains
`sorry`; then a dependency-respecting order and the out-of-scope project declarations relied on.

--json   the same data as JSON.
--tikz   a layered TikZ picture of the dependency graph (transitively reduced; an arrow A -> B
         means "B uses A"). Node labels are Lean names: replace them with the document's numbering.
--only   restrict --tikz to these declarations (short or full names); paths through omitted
         declarations are kept as direct arrows.

The parser is textual (no Lean build needed), so treat the result as a reliable first map, not
as ground truth: dot-notation (`h.foo`), `open`ed namespaces, structure fields, `simp` sets and
anything found by automation are invisible to it. Confirm what matters by reading the proofs.
"""
import argparse
import json
import os
import re
import sys

KINDS = ("theorem", "lemma", "def", "abbrev", "structure", "class", "inductive", "instance",
         "example", "opaque", "axiom")
MODIFIERS = r"(?:(?:private|protected|noncomputable|unsafe|partial|nonrec|scoped|local)\s+)*"
DECL_RE = re.compile(
    r"^\s*(?:@\[[^\]]*\]\s*)*" + MODIFIERS + r"(" + "|".join(KINDS) + r")\b\s*([^\s:({\[⦃]+)?")
COMMAND_RE = re.compile(
    r"^(?:@\[|/--|/-!|namespace\b|section\b|end\b|open\b|variable\b|universe\b|omit\b|include\b|"
    r"set_option\b|attribute\b|export\b|import\b|#|macro\b|syntax\b|notation\b|local\b|scoped\b|"
    r"infix|prefix\b|postfix\b|elab\b|run_cmd\b|initialize\b|mutual\b|deriving\b|"
    + MODIFIERS + r"(?:" + "|".join(KINDS) + r")\b)")
IDENT_RE = re.compile(r"[^\W\d][\w'!?]*(?:\.[^\W\d][\w'!?]*)*")


def strip_comments(text):
    """Return (code, docs): code has comments blanked (newlines kept); docs maps the line on
    which a `/-- -/` docstring ends to its text."""
    out, docs = [], {}
    i, n, line = 0, len(text), 1
    while i < n:
        if text.startswith("/-", i):
            is_doc = text.startswith("/--", i)
            depth, j = 1, i + 2
            while j < n and depth:
                if text.startswith("/-", j):
                    depth, j = depth + 1, j + 2
                elif text.startswith("-/", j):
                    depth, j = depth - 1, j + 2
                else:
                    j += 1
            block = text[i:j]
            line += block.count("\n")
            if is_doc:
                docs[line] = " ".join(block[3:-2].split())
            out.append(re.sub(r"[^\n]", " ", block))
            i = j
        elif text.startswith("--", i):
            j = text.find("\n", i)
            j = n if j == -1 else j
            out.append(" " * (j - i))
            i = j
        elif text[i] == '"':
            j = i + 1
            while j < n and text[j] != '"':
                j += 2 if text[j] == "\\" else 1
            block = text[i:j + 1]
            line += block.count("\n")
            out.append(re.sub(r"[^\n]", " ", block))
            i = j + 1
        else:
            if text[i] == "\n":
                line += 1
            out.append(text[i])
            i += 1
    return "".join(out), docs


def split_statement(body):
    """Split a declaration's text into (statement, proof/body)."""
    m = re.search(r":=\s*(?:by\b|\n|$)", body) or re.search(r":=", body) \
        or re.search(r"\bwhere\b", body) or re.search(r"\n\s*\|", body)
    return (body[:m.start()], body[m.start():]) if m else (body, "")


def parse_file(path, rel):
    with open(path, encoding="utf-8") as f:
        text = f.read()
    code, docs = strip_comments(text)
    lines = code.split("\n")
    decls, ns_stack, scopes = [], [], []  # scopes: stack of ("namespace"|"section", name)
    i = 0
    while i < len(lines):
        ln = lines[i]
        m = re.match(r"^(namespace|section)\b\s*(\S*)", ln)
        if m:
            scopes.append((m.group(1), m.group(2)))
            if m.group(1) == "namespace":
                ns_stack.append(m.group(2))
            i += 1
            continue
        if re.match(r"^end\b", ln):
            if scopes:
                kind, _ = scopes.pop()
                if kind == "namespace" and ns_stack:
                    ns_stack.pop()
            i += 1
            continue
        m = DECL_RE.match(ln) if ln[:1] not in (" ", "\t") else None
        if not m:
            i += 1
            continue
        kind, name = m.group(1), m.group(2)
        j = i + 1
        while j < len(lines) and not COMMAND_RE.match(lines[j]):
            j += 1
        end = j
        while end > i + 1 and not lines[end - 1].strip():
            end -= 1
        # find docstring ending just above (possibly separated by attribute/omit lines)
        doc, k = "", i
        while k >= 1:
            if k in docs and not lines[k - 1].strip():
                doc = docs[k]
                break
            prev = lines[k - 1].strip() if k >= 1 else ""
            if k < i + 1 and k != i and not re.match(r"^(@\[|omit\b|include\b|set_option\b)", prev) \
                    and prev:
                break
            k -= 1
            if i - k > 6:
                break
        body = "\n".join(lines[i:end])
        statement, proof = split_statement(body)
        ns = ".".join(x for x in ns_stack if x)
        short = name if name and kind != "example" else None
        if short and short.startswith("_root_."):
            full = short[len("_root_."):]
        elif short:
            full = f"{ns}.{short}" if ns else short
        else:
            full = f"{rel}:{i + 1}:{kind}"
        decls.append({
            "name": full, "short": short or f"({kind})", "kind": kind, "file": rel,
            "line": i + 1, "end_line": end, "namespace": ns, "doc": doc,
            "sorry": bool(re.search(r"\b(sorry|admit)\b", body)),
            "_statement": statement, "_proof": proof,
        })
        i = end
    return decls


def resolve(token, ns, names):
    """Resolve an identifier written inside namespace `ns` to a project declaration name."""
    parts = ns.split(".") if ns else []
    for k in range(len(parts), -1, -1):
        cand = ".".join(parts[:k] + [token])
        if cand in names:
            return cand
    return None


def find_deps(text, decl, names, by_last):
    found = []
    for tok in IDENT_RE.findall(text):
        cands = [tok]
        # `foo.bar.baz`: also try prefixes, since trailing parts may be projections
        pieces = tok.split(".")
        cands += [".".join(pieces[:k]) for k in range(len(pieces) - 1, 0, -1)]
        for c in cands:
            r = resolve(c, decl["namespace"], names)
            if r is None and "." in c and len(by_last.get(c, ())) == 1:
                r = by_last[c][0]
            if r and r != decl["name"] and r not in found:
                found.append(r)
                break
    return found


def collect(root, scope_paths):
    all_decls = []
    for dirpath, dirnames, filenames in os.walk(root):
        dirnames[:] = [d for d in dirnames if not d.startswith(".") and d != "lake-packages"]
        for fn in sorted(filenames):
            if fn.endswith(".lean"):
                p = os.path.join(dirpath, fn)
                all_decls += parse_file(p, os.path.relpath(p, root))
    names = {d["name"] for d in all_decls}
    by_last = {}
    for d in all_decls:  # qualified suffixes, to resolve names used under `open`
        parts = d["name"].split(".")
        for k in range(1, len(parts) - 1):
            by_last.setdefault(".".join(parts[k:]), []).append(d["name"])
    for d in all_decls:
        d["statement_uses"] = find_deps(d.pop("_statement"), d, names, by_last)
        d["proof_uses"] = [x for x in find_deps(d.pop("_proof"), d, names, by_last)
                           if x not in d["statement_uses"]]
    scope = [os.path.relpath(os.path.abspath(p), root) for p in scope_paths]

    def in_scope(d):
        return any(d["file"] == s or d["file"].startswith(s.rstrip("/") + "/") or s == "."
                   for s in scope)
    return all_decls, [d for d in all_decls if in_scope(d)]


def topo_order(decls):
    by_name = {d["name"]: d for d in decls}
    order, seen = [], set()

    def visit(n):
        if n in seen or n not in by_name:
            return
        seen.add(n)
        for u in by_name[n]["statement_uses"] + by_name[n]["proof_uses"]:
            visit(u)
        order.append(n)
    for d in decls:
        visit(d["name"])
    return order


def markdown(all_decls, decls):
    by_name = {d["name"]: d for d in all_decls}
    in_names = {d["name"] for d in decls}
    used_by = {}
    for d in all_decls:
        for u in d["statement_uses"] + d["proof_uses"]:
            used_by.setdefault(u, []).append(d["name"])
    out, cur = [], None
    for d in decls:
        if d["file"] != cur:
            cur = d["file"]
            out.append(f"\n## {cur}\n")
        flag = "  **[contains sorry]**" if d["sorry"] else ""
        flag += "  **[AXIOM]**" if d["kind"] == "axiom" else ""
        out.append(f"- `{d['name']}` ({d['kind']}, lines {d['line']}-{d['end_line']}){flag}")
        if d["doc"]:
            out.append(f"  - doc: {d['doc']}")
        if d["statement_uses"]:
            out.append("  - statement mentions: " + ", ".join(f"`{x}`" for x in d["statement_uses"]))
        if d["proof_uses"]:
            out.append("  - proof/body uses: " + ", ".join(f"`{x}`" for x in d["proof_uses"]))
        users = [x for x in used_by.get(d["name"], [])]
        if users:
            out.append("  - used by: " + ", ".join(
                f"`{x}`" + ("" if x in in_names else " (outside scope)") for x in users))
        else:
            out.append("  - used by: nothing in the project (an end result, or unused)")
    out.append("\n## Dependency-respecting order (each declaration after everything it uses)\n")
    out += [f"{k}. `{n}`" for k, n in enumerate(topo_order(decls), 1)]
    ext = []
    for d in decls:
        for u in d["statement_uses"] + d["proof_uses"]:
            if u not in in_names and u not in ext:
                ext.append(u)
    out.append("\n## Project declarations outside the scope that the scope relies on\n")
    out += [f"- `{u}` ({by_name[u]['kind']}, {by_name[u]['file']}:{by_name[u]['line']})"
            for u in ext] or ["(none)"]
    return "\n".join(out).lstrip("\n")


def tikz(all_decls, decls, only):
    by_name = {d["name"]: d for d in all_decls}
    nodes = [d["name"] for d in decls if d["kind"] != "example"]
    if only:
        wanted = set(only)
        nodes = [n for n in nodes if n in wanted or by_name[n]["short"] in wanted]
    node_set = set(nodes)

    def direct(n):
        return by_name[n]["statement_uses"] + by_name[n]["proof_uses"] if n in by_name else []

    def reach_nodes(n):  # nearest ancestors inside node_set, passing through omitted decls
        res, stack, seen = set(), list(direct(n)), set()
        while stack:
            u = stack.pop()
            if u in seen:
                continue
            seen.add(u)
            if u in node_set:
                res.add(u)
            else:
                stack += direct(u)
        return res
    preds = {n: reach_nodes(n) for n in nodes}
    anc = {}

    def ancestors(n):
        if n not in anc:
            anc[n] = set()
            for p in preds[n]:
                anc[n] |= {p} | ancestors(p)
        return anc[n]
    edges = [(p, n) for n in nodes for p in preds[n]
             if not any(p in ancestors(q) for q in preds[n] if q != p)]
    depth = {}

    def dep(n):
        if n not in depth:
            depth[n] = 0
            depth[n] = 1 + max((dep(p) for p in preds[n]), default=-1)
        return depth[n]
    layers = {}
    for n in nodes:
        layers.setdefault(dep(n), []).append(n)
    ids = {n: f"n{k}" for k, n in enumerate(nodes)}
    out = ["% Dependency graph: an arrow A -> B means that B uses A.",
           "% Replace each Lean name by the document's label and a short description of the",
           "% statement, e.g. {\\cref{lem:foo}\\\\ Gronwall bound}. Add results quoted from",
           "% outside the scope by hand as [given] nodes. Needs \\usetikzlibrary{arrows.meta}.",
           "\\begin{tikzpicture}[>={Stealth[length=2mm]},",
           "    box/.style={draw, rounded corners=2pt, align=flush center, text width=3.6cm, font=\\small, inner sep=5pt},",
           "    given/.style={box, dashed}]"]
    y = 0.0
    for lvl in sorted(layers):
        layer = layers[lvl]
        for start in range(0, len(layer), 4):  # at most 4 nodes side by side
            row = layer[start:start + 4]
            for k, n in enumerate(row):
                x = (k - (len(row) - 1) / 2) * 4.2
                label = by_name[n]["short"].replace("_", "\\_")
                out.append(f"  \\node[box] ({ids[n]}) at ({x:.1f},{y:.1f}) {{\\texttt{{{label}}}}};")
            y -= 1.0
        y -= 0.7
    for p, n in edges:
        out.append(f"  \\draw[->] ({ids[p]}) -- ({ids[n]});")
    out.append("\\end{tikzpicture}")
    return "\n".join(out)


def find_root(start):
    d = os.path.abspath(start)
    while True:
        if any(os.path.exists(os.path.join(d, f)) for f in ("lakefile.toml", "lakefile.lean")):
            return d
        parent = os.path.dirname(d)
        if parent == d:
            return os.path.abspath(start)
        d = parent


def main():
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("scope", nargs="+")
    ap.add_argument("--root")
    ap.add_argument("--json", action="store_true")
    ap.add_argument("--tikz", action="store_true")
    ap.add_argument("--only", default="")
    a = ap.parse_args()
    for p in a.scope:
        if not os.path.exists(p):
            sys.exit(f"no such file or directory: {p}")
    first = a.scope[0]
    root = os.path.abspath(a.root) if a.root else find_root(
        first if os.path.isdir(first) else os.path.dirname(os.path.abspath(first)))
    all_decls, decls = collect(root, a.scope)
    if not decls:
        sys.exit("no declarations found in the given scope")
    if a.json:
        print(json.dumps(decls, indent=1, ensure_ascii=False))
    elif a.tikz:
        print(tikz(all_decls, decls, [x for x in a.only.split(",") if x]))
    else:
        print(markdown(all_decls, decls))


if __name__ == "__main__":
    main()
