#!/usr/bin/env bash
# Holds invariant 17 of CLAUDE.md: every room carries its corridor.
#
# WHY THIS EXISTS
#
# The corridor is the pair of cards near the foot of a room, an arrow back to
# the previous room and an arrow on to the next one, each with that room's
# name in its colour and its one-line purpose. assets/site.js draws it into a
# single empty mount, <div data-edge-nav></div>, from the STACK registry. A
# page without the mount gets no corridor and nothing complains: the dots and
# the arrow keys still work, so the page looks finished to anyone who does not
# compare it with its neighbours.
#
# On 2026-11-29 the Mockryx and Trailryx rooms had both lost it. PR #63
# rewrote the two pages on 2026-11-25 and the mount went out with a section it
# happened to sit inside. Fifteen rooms drew the corridor and two did not, and
# the first to notice was a reader walking the stack.
#
# WHAT IT CHECKS, per room, where a room is every entry in the STACK registry
# in assets/site.js (found, not listed, for the reason invariant 10 gives):
#
#   1. the page exists;
#   2. it carries exactly one data-edge-nav mount: none draws no corridor, two
#      would draw it twice;
#   3. assets/site.js still mounts into [data-edge-nav], so the attribute the
#      pages carry is the one the script fills.
#
# WHAT IT DOES NOT CHECK. Where on the page the corridor sits, or how it
# looks. Sphere is not in STACK and so is not a room here; that is the same
# derived exemption invariants 11 and 14 make.

set -uo pipefail
cd "$(dirname "$0")/.." || exit 1

python3 - <<'PY'
import pathlib
import re
import sys

ROOT = pathlib.Path.cwd()

js_path = ROOT / "assets/site.js"
js = js_path.read_text(encoding="utf-8") if js_path.exists() else ""
block = re.search(r"const STACK = \[(.*?)\n\];", js, re.S)
rooms = []
for line in block.group(1).splitlines() if block else []:
    m = re.search(r'id:"([^"]+)".*?href:"([^"]+)"', line)
    if m:
        rooms.append(m.groups())
if not rooms:
    print("UNJUDGEABLE: no rooms found in the STACK registry in assets/site.js, so this")
    print("     measured nothing. No room failing is not every room having a corridor.")
    sys.exit(1)

problems = []
if 'querySelector("[data-edge-nav]")' not in js:
    problems.append("assets/site.js no longer mounts the corridor into [data-edge-nav], "
                    "so no page's mount is filled")

mount = re.compile(r"<div\s+data-edge-nav(?:\s[^>]*)?>")
for rid, href in rooms:
    page = ROOT / href
    if not page.exists():
        problems.append(f"{rid}: {href} does not exist")
        continue
    n = len(mount.findall(page.read_text(encoding="utf-8")))
    if n == 0:
        problems.append(f"{rid}: {href} has no <div data-edge-nav></div>, so it draws no corridor "
                        "to the previous and next rooms")
    elif n > 1:
        problems.append(f"{rid}: {href} has {n} data-edge-nav mounts, so the corridor is drawn twice")

if problems:
    print("FAIL: a room is missing its corridor (invariant 17)")
    for p in problems:
        print("  - " + p)
    sys.exit(1)

print(f"OK: all {len(rooms)} rooms carry exactly one corridor mount, and assets/site.js fills it.")
PY
