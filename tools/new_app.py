#!/usr/bin/env python3
"""Turn this template into your app: one command, then build and test.

    python3 tools/new_app.py --id weather --name "Weather" --maintainer "Sam" [--description "..."]

Renames the app id everywhere it is used (app.json id/exec, hello.c -> <id>.c, build.sh SRCS, g80_init's
app id, the save file name), sets the name, resets VERSION to 0.1.0 and fills package.cfg. Standard library
only. Refuses to run twice (it looks for hello.c).
"""
import argparse
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ID_RE = re.compile(r"^[a-z][a-z0-9_]{0,30}$")  # spec 90: the package id rule (stricter than the launcher's)


def sub(path: Path, old: str, new: str, count: int = 0) -> None:
    text = path.read_text(encoding="utf-8")
    if old not in text:
        raise SystemExit(f"new_app: {path.name} does not contain {old!r}; was it edited by hand?")
    path.write_text(text.replace(old, new) if count == 0 else text.replace(old, new, count), encoding="utf-8")


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--id", required=True, help="lower case, starts with a letter, a-z 0-9 _ (max 31): the folder name on the card")
    ap.add_argument("--name", required=True, help="shown under the tile, 1-40 characters")
    ap.add_argument("--maintainer", required=True, help="you (goes into package.cfg and LICENSE)")
    ap.add_argument("--description", default=None, help="one line for the source index")
    args = ap.parse_args()

    if not ID_RE.match(args.id):
        raise SystemExit(f"new_app: id {args.id!r} must match {ID_RE.pattern}")
    if args.id == "hello":
        raise SystemExit("new_app: pick your own id (hello is the template's)")
    if not 1 <= len(args.name.strip()) <= 40:
        raise SystemExit("new_app: name must be 1-40 characters")
    src = ROOT / "hello.c"
    if not src.is_file():
        raise SystemExit("new_app: hello.c is gone: this copy was already turned into an app")

    meta = json.loads((ROOT / "app.json").read_text(encoding="utf-8"))
    meta["id"] = args.id
    meta["name"] = args.name.strip()
    meta["exec"] = f"bin/{args.id}"
    (ROOT / "app.json").write_text(json.dumps(meta) + "\n", encoding="utf-8")

    sub(src, 'g80_init(&argc, argv, "hello")', f'g80_init(&argc, argv, "{args.id}")')
    sub(src, 'g80_safety_init(&h.safety, a, "hello", &st)', f'g80_safety_init(&h.safety, a, "{args.id}", &st)')
    sub(src, '"hello.json"', f'"{args.id}.json"')
    sub(src, 'g80_log("hello quit:', f'g80_log("{args.id} quit:')
    src.rename(ROOT / f"{args.id}.c")
    sub(ROOT / "build.sh", "SRCS=(hello)", f"SRCS=({args.id})")
    sub(ROOT / "test.sh", "hello.json", f"{args.id}.json")

    (ROOT / "VERSION").write_text("0.1.0\n", encoding="utf-8")
    cfg = ROOT / "package.cfg"
    sub(cfg, "maintainer=YOUR NAME", f"maintainer={args.maintainer}")
    if args.description:
        sub(cfg, "description=A template app: count with the jog dial.", f"description={args.description}")
    sub(ROOT / "LICENSE", "the G80 Apps template authors", args.maintainer)
    print(f"{args.name} ({args.id}) is ready: ./test.sh, then edit {args.id}.c. Release: see AGENTS.md.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
