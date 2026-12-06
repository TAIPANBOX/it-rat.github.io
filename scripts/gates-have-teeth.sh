#!/usr/bin/env bash
# Checks that the gates in `scripts/` still FAIL on the faults they exist to
# catch, still PASS on what they must not catch, and REFUSE to report success
# when they measured nothing at all.
#
# WHY
#
# Every gate here parses text, and a text parser does not break loudly: it
# stops matching and reports success. The mutants that proved each one existed
# as prose, in commit messages and in the `*(gate: ...)*` markers in CLAUDE.md,
# which is a record of what was true once. Nothing ran them again.
#
# A gate that has quietly stopped catching anything looks exactly like a gate
# with nothing to catch, and stays that way until the fault it guards ships.
#
# WHY THE THIRD PROPERTY IS SEPARATE FROM THE FIRST
#
# Both gates covered here already refuse when their subject is absent, and both
# say so in their own words: no HTML pages found, numbers.json missing,
# numbers.json recording no entries. Those sentences were true, were
# established by hand once in the session that wrote each script, and nothing
# re-ran them.
#
# AND ONE MORE PROPERTY, WHICH THIS REPOSITORY IS THE REASON FOR
#
# A case that expects a gate to FAIL proves nothing if the gate was already
# failing before the mutation. On 2026-08-09 `demo-bundle-current.sh` was red
# on a clean tree here, correctly: the published demo is built from an older
# genaryx than the one apps/web now holds. Any case written against that gate
# would have gone green while measuring nothing at all, which is the exact
# fault this harness exists to catch, one level up.
#
# So every fail-case checks the gate on the UNMUTATED tree first, and refuses
# rather than reporting. That check costs one extra run per case and is worth
# it: without it, a gate that starts failing for an unrelated reason silently
# turns every one of its cases into a pass.
#
# HOW IT MUTATES WITHOUT LEAVING A MESS
#
# It edits tracked files in place, so it refuses to start unless the tree is
# clean, restores with `git checkout` after every case, restores again from a
# trap on any exit path including a kill, and asserts the tree is clean before
# reporting success.
#
# A MUTATION THAT DID NOT APPLY PROVES NOTHING
#
# Every edit asserts it changed the file. A case whose edit applied nothing is
# a failure here, not a pass. That is not hypothetical: five such mutations
# were caught across idryx and tokenfuse on 2026-08-09, and three of the five
# had been verified BY HAND against the same gate minutes earlier. The hand
# version and the harness version differ only in how many layers of quoting sit
# between the text and python, which is exactly the difference nobody sees.

set -uo pipefail
cd "$(git rev-parse --show-toplevel)" || exit 1

if [ -n "$(git status --porcelain)" ]; then
	printf 'this script mutates tracked files, so it needs a clean tree.\n'
	printf 'commit or stash first; it restores with `git checkout` and cannot\n'
	printf 'tell your edits from its own.\n'
	exit 1
fi

# Untracked files too: a mutation may RENAME a tracked file, and `git checkout`
# restores the original while leaving the new name behind. And the INDEX, since
# a gate may read `git ls-files` rather than the disk, so a mutation has to move
# the file in both. Safe because this
# script refuses to start unless the tree is clean, so anything untracked
# during a run was created by the run. `-x` is deliberately absent: ignored
# build output is not ours to delete.
restore() {
	git reset -q --hard HEAD 2>/dev/null
	git clean -fdq 2>/dev/null
}
baseline_dir="$(mktemp -d)"

# One trap for both, because a second `trap ... EXIT` REPLACES the first
# rather than adding to it.
cleanup() {
	restore
	rm -rf "$baseline_dir"
}
trap cleanup EXIT INT TERM

failures=0
cases=0

# run_case <name> <expect: fail|pass> <gate> <python edit> [required output]
#
# The needle separates "it failed" from "it failed for the reason this case is
# about". Without it, a case expecting failure is satisfied by any failure,
# including one this harness caused itself.
run_case() {
	local name="$1" expect="$2" gate="$3" edit="$4" needle="${5:-}"
	cases=$((cases + 1))

	# The baseline applies to EVERY case, not only the ones expecting a failure.
	# It was `fail`-only until 2026-08-09, which left the mirror of the bug it was
	# written for: on a gate that is already red, a `pass` case reports OVEREAGER,
	# "the gate failed on something it must not catch", and sends the reader to
	# look at a harmless mutation while the gate was failing without it. Neither
	# verdict means anything on a red gate, so neither is given.
	skip_baseline=0
	if [ "$expect" = fail_env ]; then
		# `fail` with the baseline skipped, for cases whose fault IS the command
		# rather than a mutation: red before and after is the point there.
		expect=fail
		skip_baseline=1
	fi

	if [ "$skip_baseline" = 0 ]; then
		local key base_out
		key="$baseline_dir/$(printf '%s' "$gate" | cksum | tr -d ' ')"
		if [ ! -f "$key" ]; then
			if eval "$gate" >/dev/null 2>&1; then printf 'green' >"$key"; else printf 'red' >"$key"; fi
		fi
		base_out="$(cat "$key")"
		if [ "$base_out" = red ]; then
			printf 'UNJUDGEABLE  %s\n             the gate is already failing on a clean tree, so neither a\n             failure nor a pass after the mutation would prove anything\n' "$name"
			failures=$((failures + 1))
			return
		fi
	fi

	if ! python3 -c "$edit"; then
		printf 'BROKEN  %s\n        its mutation did not apply, so this case proved nothing\n' "$name"
		failures=$((failures + 1))
		restore
		return
	fi

	local out rc
	out=$(eval "$gate" 2>&1)
	rc=$?
	restore

	# Exit code first, then wording. Checking the needle before the expectation
	# turns "it did not fail at all" into "it failed for the wrong reason",
	# which sends the reader to look at prose when the gate is toothless.
	if [ "$expect" = fail ] && [ "$rc" -ne 0 ] && [ -n "$needle" ] &&
		! printf '%s' "$out" | grep -qF -- "$needle"; then
		printf 'WRONG REASON  %s\n              it failed, but not saying: %s\n' "$name" "$needle"
		failures=$((failures + 1))
		return
	fi
	if [ "$expect" = fail ] && [ "$rc" -eq 0 ]; then
		printf 'TOOTHLESS  %s\n           the gate passed on a fault it exists to catch\n' "$name"
		failures=$((failures + 1))
	elif [ "$expect" = pass ] && [ "$rc" -ne 0 ]; then
		printf 'OVEREAGER  %s\n           the gate failed on something it must not catch\n' "$name"
		failures=$((failures + 1))
		printf '%s\n' "$out" | head -4 | sed 's/^/           /'
	else
		printf 'ok  %-58s (%s)\n' "$name" "$expect"
	fi
}

py() { printf 'def edit(p, a, b):\n    s = open(p).read()\n    assert a in s, "pattern not found in " + p\n    open(p, "w").write(s.replace(a, b, 1))\n%s\n' "$1"; }

echo "=== faults each gate must catch ==="

# invariant: every page carries a title and a description, and no page carries
# both a canonical and a noindex, because which one wins is somebody else's
# algorithm.
run_case "page-metadata: a page loses its meta description" fail \
	'./scripts/page-metadata.sh' \
	"$(py 'import re
s = open("index.html").read()
m = re.search(r"<meta name=.description.[^>]*>", s)
assert m, "index.html has no meta description"
open("index.html","w").write(s.replace(m.group(0), "", 1))')" \
	"has no meta description"

# An apostrophe inside a double-quoted attribute is text, not the end of the
# value. The old pattern closed on EITHER kind of quote, so content="It's ..."
# was measured as "It". Python source below uses \x22 and \x27 so the quotes
# need no shell escaping.
run_case "page-metadata: an apostrophe inside a double-quoted description is text (non-fault)" pass \
	'./scripts/page-metadata.sh' \
	"$(py 'import re
s = open("index.html").read()
m = re.search("<meta name=\x22description\x22 content=\x22[^\x22]*\x22>", s)
assert m, "index.html has no meta description"
d = "It\x27s open-source runtime governance for AI agents: budgets, policy and drills, self-hosted under Apache-2.0."
assert 25 <= len(d) <= 160, len(d)
open("index.html","w").write(s.replace(m.group(0), "<meta name=\x22description\x22 content=\x22" + d + "\x22>", 1))')"

# The same fault as the case above, in the direction that matters: the apostrophe
# comes early, so the old pattern measured a two-character fragment, and the
# description is 240 characters. The reported length is what this case pins.
run_case "page-metadata: an early apostrophe does not hide a description over 160 characters (fault)" fail \
	'./scripts/page-metadata.sh' \
	"$(py 'import re
s = open("index.html").read()
m = re.search("<meta name=\x22description\x22 content=\x22[^\x22]*\x22>", s)
assert m, "index.html has no meta description"
d = "It\x27s the control room for AI agent governance: budgets, policy, memory, identity, cryptography, quality and pre-production drills, all open-source under Apache-2.0, self-hosted, with every figure on the page owned and dated in the manifest."
assert len(d) > 160, len(d)
open("index.html","w").write(s.replace(m.group(0), "<meta name=\x22description\x22 content=\x22" + d + "\x22>", 1))')" \
	"description is 240 characters, outside 25-160"

# invariant 3: a number on this site is a claim with an owner.
run_case "service-numbers: a figure on a page that numbers.json does not own" fail \
	'./scripts/service-numbers.sh' \
	"$(py 'import json
p = "numbers.json"
d = json.load(open(p))
assert d["entries"], "numbers.json records no entries"
d["entries"] = d["entries"][1:]
json.dump(d, open(p, "w"), indent=2)')" \
	"FAIL"

# The same invariant, on the half of the site the sweep could not read until
# 2026-08-28. The .md twins are published and llms.txt links them by URL, and
# the loop globbed *.html only, so idryx.md said "22 deterministic detectors"
# four times while the .html beside it was gated.
run_case "service-numbers: an unowned figure in a .md twin, which the sweep could not see" fail \
	'./scripts/service-numbers.sh' \
	"$(py 'p = "services/qryx.md"
s = open(p).read()
assert s, p + " is empty"
open(p, "w").write(s + "\n\n41 invariants live in this plane.\n")')" \
	"nothing in numbers.json owns it"

# And the half no person reads. A figure inside JSON-LD is read by a machine,
# outlives the sentence it came from, and is spelled out often enough that a
# digit pattern walks past it: idryx shipped "Twenty-two deterministic
# detectors" in its FAQPage while five places on the same page said 27.
#
# The mutation adds an UNOWNED spelled figure and leaves the owned one alone,
# so it can only be caught by the structured-data sweep. The digit pattern
# cannot see "Twelve checks" at all, which is the point of the case.
run_case "service-numbers: an unowned figure spelled out inside JSON-LD" fail \
	'./scripts/service-numbers.sh' \
	"$(py 'edit("services/idryx.html",
     "Twenty-seven deterministic detectors in four families",
     "Twenty-seven deterministic detectors in four families, plus Twelve checks,")')" \
	"nothing in numbers.json owns it"

# A version written without its leading v. On 2026-11-27 the verdryx room's
# hero said "version = 0.2.0" while verdryx had released v0.4.0, and the gate
# printed OK, because VERSION wanted the v and nothing in numbers.json named
# the figure. The fact table is the line a stranger reads first.
run_case "service-numbers: a bare version in a hero fact row that nothing owns" fail \
	'./scripts/service-numbers.sh' \
	"$(py 'edit("services/qryx.html",
     "<span class=\"v\">latest &#183; prebuilt binaries</span>",
     "<span class=\"v\">1.9.0 &#183; prebuilt binaries</span>")')" \
	"nothing in numbers.json owns it"


# Invariant 7. This case could not exist until 2026-08-10: the gate was red on
# a clean tree here (the published demo was older than `apps/web`), so any case
# written against it would have measured nothing, which is what the UNJUDGEABLE
# check reports rather than hides. The demo was refreshed, the gate went green,
# and the case became possible. CLAUDE.md said exactly this would happen.
run_case "demo-bundle-current: index.html loads an asset the manifest does not record" fail \
	'./scripts/demo-bundle-current.sh' \
	"$(py 'import json
d = json.load(open("demo/BUILD.json"))
d["bundle"] = "assets/index-NOTTHEONE.js"
json.dump(d, open("demo/BUILD.json", "w"), indent=2)')" \
	"does not exist"

# The fault that put it-rat.com seven commits behind: the remote that actually
# deploys was missing from the clone, so every push went to the mirror and
# succeeded. Mutating the SCRIPT rather than the repo config here, because a
# case that runs `git remote remove` mutates state this harness does not
# restore on a crash, and a half-removed remote is a worse mess than a missing
# case.
run_case "deploy-target: the live repository is not the one holding the domain" fail \
	'./scripts/deploy-target-current.sh' \
	"$(py 'edit("scripts/deploy-target-current.sh",
     "LIVE_REPO=\"it-rat/it-rat.github.io\"",
     "LIVE_REPO=\"TAIPANBOX/it-rat.github.io\"")')" \
	"does not hold a custom domain"

# The other half of the same fault: the two published copies disagree. This is
# what a push to the mirror leaves behind, and it is invisible from either
# repository on its own.
#
# It plants two SYNTHETIC tips rather than pointing the script at a second real
# repository, and the history of this one case is the argument for that.
#
# It first mutated LIVE_REPO to `TAIPANBOX/it-rat-v1` and expected "behind by".
# That passed on a laptop and failed in CI, twice, in two different ways, and
# neither had anything to do with the gate:
#
#   1. `it-rat-v1` is PRIVATE. A developer's git credentials read it; a runner
#      holding only the live repository's token does not. `git ls-remote` came
#      back empty, so the gate said UNJUDGEABLE, which is correct behaviour and
#      is not the refusal the case was written to provoke.
#   2. Even where it was readable, the message depends on what
#      `git rev-list --count` can compute across two tips, and that depends on
#      which objects the clone holds. The same pair measured 0 ahead / 157
#      behind in a full clone and 626 / 2 in a shallow one, so the gate said
#      "behind by" in one and "diverged" in the other. Both true.
#
# Two tips this repository invents are readable everywhere and unfetchable
# everywhere, so check 2 takes one determined path and says one thing. The case
# is narrower than it looks: it proves what the gate SAYS when the two copies
# disagree, not that it can reach two real ones. Reachability is check 2's own
# UNJUDGEABLE branch, which has no case here.
run_case "deploy-target: the two published copies disagree" fail \
	'./scripts/deploy-target-current.sh' \
	"$(py 'edit("scripts/deploy-target-current.sh",
     "live_sha=$(git ls-remote --heads \"$LIVE_URL\" \"$BRANCH\" 2>/dev/null | cut -f1)",
     "live_sha=1111111111111111111111111111111111111111")
edit("scripts/deploy-target-current.sh",
     "mirror_sha=$(git ls-remote --heads \"$MIRROR_URL\" \"$BRANCH\" 2>/dev/null | cut -f1)",
     "mirror_sha=2222222222222222222222222222222222222222")')" \
	"ship it: git push upstream"

echo
# invariant: the footer's shelves and the stylesheet's columns are the same
# number. Above 860px the row is a six-column grid, and six is a constant in a
# stylesheet describing content generated from a registry.
run_case "footer-shelves: a page loses a shelf" fail \
	'./scripts/footer-shelves.sh' \
	"$(py 'import re
p = "services/qryx.html"
s = open(p).read()
# Double quotes throughout: this python source sits inside SHELL single
# quotes, so one apostrophe in it ends the argument and the case silently
# stops applying. That is what happened the first time this was written,
# and the harness reported the gate TOOTHLESS rather than the case broken.
# The dot in the label is optional in the pattern because the label gained
# one on 2026-08-29 and this case broke the same afternoon. It reported
# BROKEN that time rather than blaming the gate, which is the fix above
# working. The last shelf was "side project" until 2026-12-06 and is "team"
# since; the case removes whichever is last.
m = re.search(r"\n *<div class=\"foot-group\"><div class=\"l\">(?:<i[^>]*></i>)?team</div>.*?\n *</div>", s, re.S)
assert m, "the team shelf is not where this case expects it"
open(p, "w").write(s.replace(m.group(0), "", 1))')" \
	"shelves, expected 6"

run_case "footer-shelves: the stylesheet draws a different number of columns" fail \
	'./scripts/footer-shelves.sh' \
	"$(py 'edit("assets/site.css",
     ".foot-row{display:grid;grid-template-columns:repeat(6,1fr)",
     ".foot-row{display:grid;grid-template-columns:repeat(5,1fr)")')" \
	"columns for 6 shelves"

# invariant 11: the generated blocks are on every page that should have them,
# and they are what the generators would write today.
run_case "generated-blocks: a page loses its JSON-LD" fail \
	'./scripts/generated-blocks.sh' \
	"$(py 'import re
p = "services/wardryx.html"
s = open(p).read()
m = re.search(r"<script type=.application/ld\+json.>.*?</script>", s, re.S)
assert m, p + " has no JSON-LD to remove"
open(p, "w").write(s.replace(m.group(0), "", 1))')" \
	"no JSON-LD"

run_case "generated-blocks: a generated block edited by hand" fail \
	'./scripts/generated-blocks.sh' \
	"$(py 'edit("services/qryx.html", ">Heraldyx</a>", ">Heraldix</a>")')" \
	"a generator would rewrite it"

run_case "generated-blocks: a service in the registry loses its markdown twin" fail \
	'./scripts/generated-blocks.sh' \
	"$(py 'import subprocess
subprocess.run(["git", "rm", "-q", "services/tokenfuse.md"], check=True)')" \
	"no markdown twin"

run_case "generated-blocks: a lastmod in the sitemap edited by hand" fail \
	'./scripts/generated-blocks.sh' \
	"$(py 'import re
s = open("sitemap.xml").read()
s2 = re.sub(r"<lastmod>[^<]*</lastmod>", "<lastmod>2026-08-29</lastmod>", s, count=1)
assert s2 != s, "no lastmod to edit"
open("sitemap.xml", "w").write(s2)')" \
	"a generator would rewrite it"

run_case "generated-blocks: a README diagram edited by hand" fail \
	'./scripts/generated-blocks.sh' \
	"$(py 'edit("assets/img/readme/diagrams/idryx.svg", "27 detectors", "26 detectors")')" \
	"a generator would rewrite it"

# A diagram's one-line title is what a screen reader gets instead of the
# picture, and it is hand-written. It is pinned to a digest of the drawing's own
# labels, so a redraw stops the generator and asks whether the sentence still
# holds. Platform's said seven emitters and four consumers for three weeks after
# the page was redrawn to twelve and five.
run_case "generated-blocks: a diagram redrawn without re-reading its title" fail \
	'./scripts/generated-blocks.sh' \
	"$(py 'edit("services/platform.html", ">heraldyx</text>", ">heraldyx-renamed</text>")')" \
	"read the drawing"

# invariant 11, twins: a markdown link resolved against the hub instead of the
# page it sits on is a 404 for every sibling room, and nobody reads the twin
# by eye. The generator has to write the page's folder back in, so a link()
# that forgets it rewrites the twins and the freshness half goes red.
run_case "generated-blocks: a twin link drops the folder its page lives in" fail \
	'./scripts/generated-blocks.sh' \
	"$(py 'edit("tools/llms.py", "def link(href, label, page):", "def link(href, label, page):\n    page = \"\"")')" \
	"a generator would rewrite it"

# invariant 11, twins: a command on a page reaches its twin. Until 2026-11-01
# the converter had no case for command blocks and 40 of 42 were missing,
# install.md among them. The check reads the blocks by its own means, so a
# converter that emits nothing for them is caught rather than agreed with.
run_case "generated-blocks: the twin converter drops every command block" fail \
	'./scripts/generated-blocks.sh' \
	"$(py 'edit("tools/llms.py", "def code_block(s):", "def code_block(s):\n    return \"\"")')" \
	"drops a command its page shows"

# The same check with its subject taken away: a pattern that finds no command
# anywhere would pass every page, so it has to say it measured nothing.
run_case "generated-blocks: the command check finds no command on any page" fail \
	'./scripts/generated-blocks.sh' \
	"$(py 'edit("tools/llms.py", "COMMAND = re.compile(", "COMMAND = re.compile(r\x22(?!)\x22) or re.compile(")')" \
	"measured nothing"

# invariant 12: a room explains, and its guide holds the rest. Every case here
# mutates the CostCrew room, the first one shortened, and the planted text sits
# just above its FAQ, which is where an appended section would land.
run_case "room-budget: a changes section planted on a room" fail \
	'./scripts/room-budget.sh' \
	"$(py 'edit("services/costcrew.html", "<!-- faq:auto -->",
     "<section class=\"sec\" id=\"changes\"><div class=\"wrap\"><h2>What changed</h2><p>A release note.</p></div></section>\n<!-- faq:auto -->")')" \
	"carries a changes block"

# The same fault without the id, which is the shape a hand edit takes when it
# renames the section to get past the first rule.
run_case "room-budget: a dated release list under another id" fail \
	'./scripts/room-budget.sh' \
	"$(py 'edit("services/costcrew.html", "<!-- faq:auto -->",
     "<section class=\"sec\" id=\"news\"><div class=\"wrap\"><div class=\"sec-head\"><div class=\"kicker\">1 to 31 October 2026</div><h2>New this month</h2></div></div></section>\n<!-- faq:auto -->")')" \
	"dated release list"

run_case "room-budget: a room padded past its ceiling" fail \
	'./scripts/room-budget.sh' \
	"$(py 'edit("services/costcrew.html", "<!-- faq:auto -->",
     "<section class=\"sec\"><div class=\"wrap\"><p>" + "padding " * 1000 + "</p></div></section>\n<!-- faq:auto -->")')" \
	"over the ceiling"

run_case "room-budget: a room draws more schematics than its ceiling" fail \
	'./scripts/room-budget.sh' \
	"$(py 'edit("services/typryx.html", "<!-- faq:auto -->",
     "<section class=\"sec\"><div class=\"wrap\"><svg viewBox=\"0 0 960 300\"></svg></div></section>\n<!-- faq:auto -->")')" \
	"schematics below its hero"

run_case "room-budget: a small icon is not a schematic (non-fault)" pass \
	'./scripts/room-budget.sh' \
	"$(py 'edit("services/typryx.html", "<!-- faq:auto -->",
     "<section class=\"sec\"><div class=\"wrap\"><svg viewBox=\"0 0 24 24\"></svg><svg viewBox=\"0 0 960 40\"></svg></div></section>\n<!-- faq:auto -->")')"

run_case "room-budget: a room loses every link to its guide" fail \
	'./scripts/room-budget.sh' \
	"$(py 'import re
p = "services/costcrew.html"
s = open(p).read()
s2, n = re.subn(r"href=\"\.\./costcrew-guide\.html[^\"]*\"", "href=\"#\"", s)
assert n, p + " has no link to its guide to remove"
open(p, "w").write(s2)')" \
	"does not link to its guide"

run_case "room-budget: a room's guide is deleted" fail \
	'./scripts/room-budget.sh' \
	"$(py 'import subprocess
subprocess.run(["git", "rm", "-q", "costcrew-guide.html"], check=True)')" \
	"no guide at costcrew-guide.html"

# invariant 13: a list item in prose is one block. The fault is the one found on
# 2026-10-19: the span that holds an item together taken away, so the bold lead
# and each run of text become columns of their own.
run_case "list-items: a list item in prose loses its one span" fail \
	'./scripts/list-items-are-one-block.sh' \
	"$(py 'import re
p = "two-sites.html"
s = open(p).read()
s2, n = re.subn(r"<li><span>(<b>One policy written once at the hub</b>.*?)</span></li>", r"<li>\1</li>", s, count=1, flags=re.S)
assert n, p + " has no wrapped item to unwrap"
open(p, "w").write(s2)')" \
	"splits into columns"

# The same fault behind a stray end tag inside the list. An end tag with
# nothing open used to empty the parser's stack, and every later item went
# unchecked (found in review, 2026-10-19).
run_case "list-items: a split item after a stray end tag" fail \
	'./scripts/list-items-are-one-block.sh' \
	"$(py 'import re
p = "two-sites.html"
s = open(p).read()
s2, n = re.subn(r"<li><span>(<b>One policy written once at the hub</b>.*?)</span></li>", r"<li>\1</li>", s, count=1, flags=re.S)
assert n, p + " has no wrapped item to unwrap"
i = s2.index("<li><b>One policy written once at the hub</b>")
open(p, "w").write(s2[:i] + "</em>" + s2[i:])')" \
	"splits into columns"

# The same fault on a page that writes the flex rule as a selector list. A
# pattern that read only ".prose li{" let that page drop out of the check.
run_case "list-items: a split item on a page whose flex rule is a selector list" fail \
	'./scripts/list-items-are-one-block.sh' \
	"$(py 'import re
p = "two-sites.html"
s = open(p).read()
s2, n = re.subn(r"<li><span>(<b>One policy written once at the hub</b>.*?)</span></li>", r"<li>\1</li>", s, count=1, flags=re.S)
assert n, p + " has no wrapped item to unwrap"
assert ".prose li{display:flex" in s2, p + " writes its flex rule another way"
open(p, "w").write(s2.replace(".prose li{display:flex", ".prose li,.prose ol li{display:flex", 1))')" \
	"splits into columns"

# invariant 14: every room draws a backdrop of its own. The first case is the
# fault found on 2026-10-26: the Genaryx room never loaded the script.
run_case "room-backdrop: a room stops loading the deep field" fail \
	'./scripts/room-backdrop.sh' \
	"$(py 'edit("genaryx.html", "<script src=\"assets/ambient.js?v=e07\"></script>\n", "")')" \
	"does not load assets/ambient.js"

# The second half of the same day: Pocket loaded the script and was in no map.
run_case "room-backdrop: a room drops out of the motif map" fail \
	'./scripts/room-backdrop.sh' \
	"$(py 'edit("assets/ambient.js", ",pocket:\"channels\"", "")')" \
	"no motif in assets/ambient.js MAP"

# The older shape: a room borrows another room's figure. trailryx once declared
# engram's `web`, so two rooms in the corridor drew one graph.
run_case "room-backdrop: two rooms draw one motif" fail \
	'./scripts/room-backdrop.sh' \
	"$(py 'edit("assets/ambient.js", "trailryx:\"contiguity\"", "trailryx:\"web\"")')" \
	"share the motif"

run_case "room-backdrop: a room names a motif nothing defines" fail \
	'./scripts/room-backdrop.sh' \
	"$(py 'edit("assets/ambient.js", "genaryx:\"attend\"", "genaryx:\"attention\"")')" \
	"defines no such motif"

# The script looks a motif up by <body data-service>, not by the registry, so
# a page whose body says another name draws nothing while MAP looks complete.
run_case "room-backdrop: a page body names another service" fail \
	'./scripts/room-backdrop.sh' \
	"$(py 'edit("genaryx.html", "<body data-service=\"genaryx\"", "<body data-service=\"enterprise\"")')" \
	"data-service"

echo "=== and what they must NOT catch ==="

# Prose that happens to contain digits is not a claim with an owner. A gate
# that flagged one would be flagging most of the site.
run_case "service-numbers: a date and a version number in prose" pass \
	'./scripts/service-numbers.sh' \
	"$(py 'import re
s = open("index.html").read()
m = re.search(r"</body>", s)
assert m, "index.html has no closing body tag"
open("index.html","w").write(s.replace(m.group(0), "<p>Since 2026, on version 2.1, this sentence carries digits and owns nothing.</p></body>", 1))')"

# A page under a dot directory is never published: the Pages upload drops
# every path starting with a dot. On 2026-11-27 a stray git worktree under
# .claude/worktrees put 56 of its pages into sitemap.xml through tools/sitemap.py,
# and this gate then demanded sitemap entries for them. Neither may treat one as
# a page of the site.
run_case "generated-blocks: a copy of a page under a dot directory" pass \
	'./scripts/generated-blocks.sh' \
	"$(py 'import os, shutil
os.makedirs(".stray-worktree", exist_ok=True)
shutil.copy("agent-identity.html", ".stray-worktree/agent-identity.html")')"

# The footer's SHAPE is what this gate owns. Prose arriving on a page is not a
# shape, and a gate that failed on it would be failing on ordinary writing.
run_case "footer-shelves: a page gains a paragraph" pass \
	'./scripts/footer-shelves.sh' \
	"$(py 'edit("index.html", "</body>", "<p>a sentence that changes no shelf.</p></body>")')"

# The stylesheet is not a generated block. No generator reads it and none
# writes it, so an edit there is somebody working, not drift.
run_case "generated-blocks: a comment added to the stylesheet" pass \
	'./scripts/generated-blocks.sh' \
	"$(py 'edit("assets/site.css", "/* ---------- footer ---------- */",
     "/* ---------- footer ---------- */\n/* a comment no generator reads */")')"

# Work in progress is normal. A local HEAD ahead of both published copies is
# somebody mid-edit, and a gate that failed on it would be switched off inside
# a week.
run_case "deploy-target: an uncommitted local change" pass \
	'./scripts/deploy-target-current.sh' \
	"$(py 'edit("index.html", "</body>", "<p>work in progress</p></body>")')"

# A room under its ceiling can still grow a sentence. A gate that failed on
# ordinary writing would be switched off inside a week; this one holds a
# ceiling, not a word count frozen on the day it was written.
run_case "room-budget: a short paragraph added to a room under budget" pass \
	'./scripts/room-budget.sh' \
	"$(py 'edit("services/costcrew.html", "<!-- faq:auto -->",
     "<section class=\"sec\"><div class=\"wrap\"><p>One more sentence a reader reads, well inside the ceiling.</p></div></section>\n<!-- faq:auto -->")')"

# One span may hold anything: bold, code, links. The rule is about the
# children of the <li>, not about how rich the sentence inside it is.
run_case "list-items: one span holding bold, code and a link" pass \
	'./scripts/list-items-are-one-block.sh' \
	"$(py 'edit("two-sites.html", "<li><span><b>One policy written once at the hub</b>",
     "<li><span><b>A lead.</b> Text with <span class=\"mono\">code</span> and <a href=\"#\">a link</a>.</span></li>\n        <li><span><b>One policy written once at the hub</b>")')"

# A cache-busting query on the script is how a release reaches browsers, and
# the same file is still loaded. A gate that failed on it would be failing on
# every deploy that touches the script.
run_case "room-backdrop: the script's cache-busting version changes" pass \
	'./scripts/room-backdrop.sh' \
	"$(py 'edit("genaryx.html", "assets/ambient.js?v=e07", "assets/ambient.js?v=e99")')"

echo
echo "=== and the one this estate learned the hard way ==="
echo "    a gate whose subject is gone must SAY so, not report OK on nothing"

run_case "service-numbers: numbers.json with no entries left" fail \
	'./scripts/service-numbers.sh' \
	"$(py 'import json
p = "numbers.json"
d = json.load(open(p))
d["entries"] = []
json.dump(d, open(p, "w"), indent=2)')" \
	"records no entries"

run_case "footer-shelves: the registry it counts shelves from is gone" fail \
	'./scripts/footer-shelves.sh' \
	"$(py 'import re
p = "assets/site.js"
s = open(p).read()
m = re.search(r"const CATEGORIES = \[.*?\n\];", s, re.S)
assert m, "site.js has no CATEGORIES registry"
open(p, "w").write(s.replace(m.group(0), "", 1))')" \
	"nothing was measured"

run_case "generated-blocks: the registry it reads the services from is gone" fail \
	'./scripts/generated-blocks.sh' \
	"$(py 'import re
p = "assets/site.js"
s = open(p).read()
m = re.search(r"const STACK = \[.*?\n\];", s, re.S)
assert m, "site.js has no STACK registry"
open(p, "w").write(s.replace(m.group(0), "", 1))')" \
	"Nothing was measured"

run_case "page-metadata: no HTML pages left to read" fail \
	'./scripts/page-metadata.sh' \
	"$(py 'import subprocess, pathlib
n = 0
# The gate reads *.html RECURSIVELY, so anything short of every tracked page
# leaves it something to measure and the case proves nothing.
for f in sorted(pathlib.Path(".").rglob("*.html")):
    if ".git" in str(f):
        continue
    subprocess.run(["git", "mv", str(f), str(f) + ".disabled"], check=True)
    n += 1
assert n, "no HTML pages in this repo"')" \
	"measured nothing"

run_case "room-budget: no rooms left in the registry to measure" fail \
	'./scripts/room-budget.sh' \
	"$(py 'import re
p = "assets/site.js"
s = open(p).read()
m = re.search(r"const STACK = \[.*?\n\];", s, re.S)
assert m, "site.js has no STACK registry"
open(p, "w").write(s.replace(m.group(0), "", 1))')" \
	"measured nothing"

run_case "list-items: no page styles .prose li as flex any more" fail \
	'./scripts/list-items-are-one-block.sh' \
	"$(py 'import re, pathlib
n = 0
for f in sorted(pathlib.Path(".").rglob("*.html")):
    if ".git" in str(f) or str(f).startswith("demo"):
        continue
    s = f.read_text(encoding="utf-8")
    s2, k = re.subn(r"(\.prose\s+li\s*\{[^}]*display\s*:\s*)flex", r"\1block", s)
    if k:
        f.write_text(s2, encoding="utf-8")
        n += 1
assert n, "no page sets .prose li to flex"')" \
	"measured nothing"

run_case "room-backdrop: no rooms left in the registry to check" fail \
	'./scripts/room-backdrop.sh' \
	"$(py 'import re
p = "assets/site.js"
s = open(p).read()
m = re.search(r"const STACK = \[.*?\n\];", s, re.S)
assert m, "site.js has no STACK registry"
open(p, "w").write(s.replace(m.group(0), "", 1))')" \
	"measured nothing"

run_case "room-backdrop: the motif map it reads is gone" fail \
	'./scripts/room-backdrop.sh' \
	"$(py 'import re
p = "assets/ambient.js"
s = open(p).read()
m = re.search(r"const MAP=\{.*?\};", s, re.S)
assert m, "ambient.js has no MAP"
open(p, "w").write(s.replace(m.group(0), "const MAP={};", 1))')" \
	"measured nothing"

run_case "security-txt: the file has expired" fail \
	'./scripts/security-txt-current.sh' \
	"$(py 'edit(".well-known/security.txt", "Expires: 2027-10-31", "Expires: 2020-10-31")')" \
	"expired on"

run_case "security-txt: the Contact line is gone" fail \
	'./scripts/security-txt-current.sh' \
	"$(py 'edit(".well-known/security.txt", "Contact: mailto:itratmail@gmail.com\n", "")')" \
	"has no Contact field"

run_case "security-txt: the Pages upload drops hidden paths" fail \
	'./scripts/security-txt-current.sh' \
	"$(py 'edit(".github/workflows/pages.yml", "include-hidden-files: true", "include-hidden-files: false")')" \
	"never ships"

run_case "security-txt: a comment line is not a field (non-fault)" pass \
	'./scripts/security-txt-current.sh' \
	"$(py 'edit(".well-known/security.txt", "Expires:", "# Contact is above\nExpires:")')"

run_case "security-txt: the file itself is gone" fail \
	'./scripts/security-txt-current.sh' \
	"$(py 'import os; os.remove(".well-known/security.txt")')" \
	"measured nothing"

# Invariant 16: what was built, modelled or run is stated as done. A limits
# heading that frames the work as not proven is the shape it stood in on 2026-11-27.
run_case "no-gap-framing: a limits heading that says not proven yet" fail \
	'./scripts/no-gap-framing.sh' \
	"$(py 'edit("services/qryx.html", "</body>", "<h2>What is not proven yet.</h2></body>")')" \
	"frames work as not done"

# A product-scope fact is not a proof gap, and a gate that fired on one would
# be switched off within the week.
# invariant 17: every room carries exactly one corridor mount, which
# assets/site.js fills with the previous and next rooms.
run_case "room-corridor: a room loses its corridor mount" fail \
	'./scripts/room-corridor.sh' \
	"$(py 'edit("services/mockryx.html", "<div data-edge-nav></div>", "")')" \
	"draws no corridor"

run_case "room-corridor: a room carries the mount twice" fail \
	'./scripts/room-corridor.sh' \
	"$(py 'edit("services/trailryx.html", "<div data-edge-nav></div>", "<div data-edge-nav></div><div data-edge-nav></div>")')" \
	"drawn twice"

run_case "room-corridor: site.js stops filling the mount" fail \
	'./scripts/room-corridor.sh' \
	"$(py 'edit("assets/site.js", "querySelector(\"[data-edge-nav]\")", "querySelector(\"[data-edge]\")")')" \
	"no longer mounts the corridor"

run_case "room-corridor: the corridor moves elsewhere on the page (non-fault)" pass \
	'./scripts/room-corridor.sh' \
	"$(py 'edit("services/qryx.html", "    <div data-edge-nav></div>\n", "")
edit("services/qryx.html", "</footer>", "</footer><div data-edge-nav></div>")')"

run_case "room-corridor: no rooms in the registry" fail \
	'./scripts/room-corridor.sh' \
	"$(py 'edit("assets/site.js", "const STACK = [", "const STACK_GONE = [")')" \
	"measured nothing"

run_case "no-gap-framing: the licence does not cover the machines (non-fault)" pass \
	'./scripts/no-gap-framing.sh' \
	"$(py 'edit("services/qryx.html", "</body>", "<p>The licence covers the code. It does not cover the machines the stack runs on.</p></body>")')"

run_case "no-gap-framing: no published page left to read" fail \
	'./scripts/no-gap-framing.sh' \
	"$(py 'import pathlib
for p in pathlib.Path(".").rglob("*.html"):
    if not any(x.startswith(".") for x in p.parts): p.unlink()')" \
	"measured nothing"

echo
if [ -n "$(git status --porcelain)" ]; then
	printf 'FAIL: this script left the tree dirty, so it cannot be trusted about anything above\n'
	git status --porcelain | head -5
	exit 1
fi

if [ "$failures" -gt 0 ]; then
	printf '%d of %d cases failed.\n' "$failures" "$cases"
	printf 'A gate that has quietly stopped catching anything looks exactly like a gate\n'
	printf 'with nothing to catch, and stays that way until the fault it guards ships.\n'
	exit 1
fi

printf 'OK: %d cases. Every gate fails on its own fault, passes on a non-fault,\n' "$cases"
printf '    and refuses to report success when it measured nothing.\n'
