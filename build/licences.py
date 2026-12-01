# Checks the licences of every crate built into dovi_tool and gathers their texts.
#
#   python3 licences.py OUTDIR METADATA.json [METADATA.json ...]
#
# Each METADATA.json is `cargo metadata --format-version 1 --locked --no-default-features --features internal-font
# --filter-platform <target>` of the dovi_tool source, for one of the targets built. The crates are those the program is
# built from: what dovi_tool depends on, as a normal dependency or to build (build scripts, procedural macros), never
# for its tests. Every one must be under a permissive licence (MIT, Apache-2.0, BSD, ISC, Zlib, Unicode and the like),
# or offer one: one with no such choice stops the build (exit 1). Their licence files are copied into
# OUTDIR/crates/<name>-<version>/, and OUTDIR/CRATES.md lists them all.
import json
import os
import re
import shutil
import sys

ALLOWED = {
    "MIT", "MIT-0", "Apache-2.0", "Apache-2.0 WITH LLVM-exception", "BSD-2-Clause", "BSD-3-Clause", "0BSD", "ISC",
    "Zlib", "Unicode-3.0", "Unicode-DFS-2016", "Unlicense", "BSL-1.0", "CC0-1.0",
}
PREFER = ["MIT", "Apache-2.0", "BSD-3-Clause", "BSD-2-Clause", "ISC", "Zlib", "0BSD", "Unicode-3.0", "Unlicense", "BSL-1.0"]
FILES = re.compile(r"^(licen[cs]e|copying|notice|copyright|unlicense|authors)", re.I)


def tokens(expr):
    expr = expr.replace("/", " OR ")
    return re.findall(r"\(|\)|[A-Za-z0-9.+-]+", expr)


def parse(toks):
    # expr := term (OR term)* ; term := factor (AND factor)* ; factor := id [WITH id] | ( expr )
    pos = [0]

    def peek():
        return toks[pos[0]] if pos[0] < len(toks) else None

    def take():
        pos[0] += 1
        return toks[pos[0] - 1]

    def factor():
        if peek() == "(":
            take()
            v = expr()
            take()
            return v
        name = take()
        if peek() == "WITH":
            take()
            name += " WITH " + take()
        return ("id", name)

    def term():
        v = factor()
        while peek() == "AND":
            take()
            v = ("and", v, factor())
        return v

    def expr():
        v = term()
        while peek() == "OR":
            take()
            v = ("or", v, term())
        return v

    v = expr()
    if pos[0] != len(toks):
        raise ValueError("cannot read " + " ".join(toks))
    return v


def ok(node):
    if node[0] == "id":
        return node[1] in ALLOWED
    if node[0] == "and":
        return ok(node[1]) and ok(node[2])
    return ok(node[1]) or ok(node[2])


def chosen(node):
    """The licence(s) taken where there is a choice: the first permissive one by PREFER."""
    if node[0] == "id":
        return [node[1]]
    if node[0] == "and":
        return chosen(node[1]) + chosen(node[2])
    alts = [n for n in (node[1], node[2]) if ok(n)]
    alts.sort(key=lambda n: min((PREFER.index(x) if x in PREFER else 99) for x in chosen(n)))
    return chosen(alts[0])


def main():
    out = sys.argv[1]
    crates = {}
    for path in sys.argv[2:]:
        m = json.load(open(path))
        pk = {p["id"]: p for p in m["packages"]}
        nodes = {n["id"]: n for n in m["resolve"]["nodes"]}
        seen, todo = set(), [m["resolve"]["root"]]
        while todo:
            i = todo.pop()
            if i in seen:
                continue
            seen.add(i)
            for d in nodes[i]["deps"]:
                if any(k["kind"] in (None, "build") for k in d["dep_kinds"]):
                    todo.append(d["pkg"])
        for i in seen:
            p = pk[i]
            crates[(p["name"], p["version"])] = p
    bad, rows = [], []
    os.makedirs(os.path.join(out, "crates"), exist_ok=True)
    for (name, version), p in sorted(crates.items()):
        lic = p.get("license")
        if not lic:
            bad.append(f"{name} {version}: no licence expression (license_file {p.get('license_file')})")
            continue
        node = parse(tokens(lic))
        if not ok(node):
            bad.append(f"{name} {version}: {lic}")
            continue
        src = os.path.dirname(p["manifest_path"])
        dst = os.path.join(out, "crates", f"{name}-{version}")
        os.makedirs(dst, exist_ok=True)
        copied = []
        for f in sorted(os.listdir(src)):
            if FILES.match(f) and os.path.isfile(os.path.join(src, f)):
                shutil.copy(os.path.join(src, f), os.path.join(dst, f))
                copied.append(f)
        if p.get("license_file"):
            lf = os.path.join(src, p["license_file"])
            if os.path.isfile(lf) and os.path.basename(lf) not in copied:
                shutil.copy(lf, os.path.join(dst, os.path.basename(lf)))
                copied.append(os.path.basename(lf))
        if not copied:
            with open(os.path.join(dst, "LICENSE-NOTE.txt"), "w") as fh:
                fh.write(f"The crate {name} {version} ships no licence file. It is licensed {lic} (its Cargo.toml); "
                         f"the texts of those licences are in ../../texts/.\n")
            copied.append("LICENSE-NOTE.txt")
        rows.append(f"| {name} | {version} | {lic} | {' AND '.join(chosen(node))} | {', '.join(copied)} |")
    if bad:
        print("Crates whose licence is not permissive (the build stops):", file=sys.stderr)
        for b in bad:
            print("  " + b, file=sys.stderr)
        sys.exit(1)
    with open(os.path.join(out, "CRATES.md"), "w") as fh:
        fh.write(f"# The {len(rows)} crates built into dovi_tool\n\n")
        fh.write("Every crate dovi_tool is built from (normal and build dependencies, for every system it is built for), "
                 "with the licence its Cargo.toml gives, the licence taken where it offers a choice, and the licence "
                 "files copied into `crates/<name>-<version>/`. All are permissive.\n\n")
        fh.write("| Crate | Version | Licence | Taken | Files |\n|---|---|---|---|---|\n")
        fh.write("\n".join(rows) + "\n")
    print(f"{len(rows)} crates, all permissive")


main()
