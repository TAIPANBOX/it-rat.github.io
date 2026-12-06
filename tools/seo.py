#!/usr/bin/env python3
"""Write the structured data every page should carry, from facts already on it.

Nothing here is invented: names, descriptions and repository URLs are read out
of each page's own <head> and hero, so the JSON-LD cannot drift away from what
a visitor sees. No ratings, no review counts, no prices we do not publish.

Run from the repo root:  python3 tools/seo.py   (idempotent)
"""
import html as html_lib
import json
import pathlib
import re
import sys

from stackguides import service_guides

ROOT = pathlib.Path(__file__).resolve().parent.parent
SITE = "https://it-rat.com"
MARK_OPEN = "<!-- seo:auto -->"
MARK_CLOSE = "<!-- /seo:auto -->"

GUIDES = {
    "ai-agent-governance.html": "AI agent governance",
    "finops-for-ai.html": "FinOps for AI",
    "ai-agent-security.html": "AI agent security",
    "mcp-security.html": "MCP security",
    "agent-identity.html": "Agent identity and authentication",
    "ai-observability-vs-governance.html": "The record and the control on one run",
    "one-incident-end-to-end.html": "One incident, end to end",
    "what-runs-where.html": "What runs where and what it costs",
    "first-alert.html": "From zero to your first alert",
    "two-sites.html": "Two sites, one control plane, no VPN",
    "what-is-proven.html": "What is proven and how it was measured",
    # Added 2026-08-29. Written 2026-08-11 and left out of every generator, so
    # its JSON-LD had been frozen since that day: it still described a page
    # holding a comparison table and a section of competitors' strengths, both
    # of which came off the page on 2026-08-28.
    "agent-tooling-compared.html": "What the stack refuses before a call",
    # Added 2026-10-16 with the guide per room. Hand-written into their own
    # heads by the preview commit and in no generator, the same shape as the
    # entry above.
    "security-by-design.html": "Security by design",
    "stack-guide.html": "How the numbers were produced",
    "install.html": "Install the stack",
    "changes-2026-10.html": "What changed in the stack, 1 to 15 October 2026",
    "changes-2026-11.html": "What changed in the stack, 16 October to 27 November 2026",
}
# The sixteen service guides are NOT listed here. They are <id>-guide.html for
# every room in STACK, derived by tools/stackguides.py, named "<registry name>
# guide", and each says which room it is `about`. A room without its guide
# stops this tool rather than being skipped.

SERVICE_PAGES = [
    "services/engram.html", "services/tokenfuse.html", "services/wardryx.html",
    "services/idryx.html", "services/qryx.html", "services/verdryx.html",
    "services/mockryx.html", "services/heraldyx.html", "services/pocket.html",
    "services/trailryx.html", "services/platform.html", "services/costcrew.html",
    "services/vouchryx.html", "services/keyryx.html",
    # Added 2026-08-29. The room was written on 2026-08-10 and never listed
    # here, so it was the one indexable page on this site carrying no JSON-LD
    # while sitting in the sitemap next to fourteen pages that do.
    "services/scopyx.html",
    # Added 2026-09-25. Optional add-on, cat "proof" in the registry; needs
    # SERVICE_PAGES like every other room so its JSON-LD is not silently
    # skipped the way scopyx's was for three weeks.
    "services/typryx.html",
]


def registry_names():
    """The names the rail, the footer and the palette already use for each page."""
    js = (ROOT / "assets/site.js").read_text(encoding="utf-8")
    block = re.search(r"const STACK = \[(.*?)\n\];", js, re.S)
    out = {}
    for line in block.group(1).splitlines() if block else []:
        m = re.search(r'name:"([^"]+)".*?href:"([^"]+)"', line)
        if m:
            out[m.group(2)] = m.group(1)
    return out


NAMES = registry_names()


def head_bits(html, path=""):
    title = re.search(r"<title>(.*?)</title>", html, re.S)
    desc = re.search(r'<meta name="description" content="(.*?)"', html, re.S)
    canon = re.search(r'<link rel="canonical" href="([^"]+)"', html)
    repo = re.search(r'href="(https://github\.com/TAIPANBOX/[a-z0-9-]+)"', html)
    h1 = re.search(r"<h1[^>]*>(.*?)</h1>", html, re.S)
    name = re.sub(r"<[^>]+>", "", h1.group(1)).split(".")[0].strip() if h1 else ""
    return dict(
        title=re.sub(r"\s+", " ", re.sub(r"<[^>]+>", "", title.group(1))).strip() if title else "",
        desc=desc.group(1) if desc else "",
        url=canon.group(1) if canon else "",
        repo=repo.group(1) if repo else "",
        name=NAMES.get(path, name),
    )


def ld(obj):
    return ('<script type="application/ld+json">'
            + json.dumps(obj, ensure_ascii=False, separators=(",", ":"))
            + "</script>")


def organization():
    return {
        "@type": "Organization",
        "@id": f"{SITE}/#org",
        "name": "IT-RAT",
        "url": f"{SITE}/",
        "logo": f"{SITE}/apple-touch-icon.png",
        "image": f"{SITE}/assets/og.png",
        "email": "itratmail@gmail.com",
        "description": ("The authors of open-source governance for AI agents: runtime spend "
                        "control, policy, memory, identity, cryptography, quality and "
                        "pre-production drills for AI agents. Apache-2.0."),
        "sameAs": [
            "https://github.com/TAIPANBOX",
            "https://www.linkedin.com/in/yurii-kostiuk-778900ab/",
            "https://www.linkedin.com/in/tania-fedirko-9bb1a5136/",
        ],
        "founder": [
            {"@type": "Person", "name": "Yurii Kostiuk",
             "jobTitle": "AI Agent Governance & Security Architect",
             "sameAs": "https://www.linkedin.com/in/yurii-kostiuk-778900ab/"},
            {"@type": "Person", "name": "Tania Fedirko",
             "jobTitle": "FinOps Expert",
             "sameAs": "https://www.linkedin.com/in/tania-fedirko-9bb1a5136/"},
        ],
        "knowsAbout": ["AI agent governance", "FinOps for AI", "Zero Trust", "Identity and access management",
                       "Post-quantum cryptography", "Cloud security"],
    }


def website():
    return {"@type": "WebSite", "@id": f"{SITE}/#website", "url": f"{SITE}/",
            "name": "IT-RAT", "publisher": {"@id": f"{SITE}/#org"}, "inLanguage": "en"}


def breadcrumbs(bits):
    return {"@type": "BreadcrumbList", "itemListElement": [
        {"@type": "ListItem", "position": 1, "name": "IT-RAT", "item": f"{SITE}/"},
        {"@type": "ListItem", "position": 2, "name": "The stack", "item": f"{SITE}/stack.html"},
        {"@type": "ListItem", "position": 3, "name": bits["name"], "item": bits["url"]},
    ]}


def software(bits, free=True):
    app = {
        "@type": "SoftwareApplication",
        "name": bits["name"],
        "url": bits["url"],
        "description": bits["desc"],
        "applicationCategory": "DeveloperApplication",
        "operatingSystem": "Linux, macOS",
        "publisher": {"@id": f"{SITE}/#org"},
        "isAccessibleForFree": free,
    }
    if bits["repo"]:
        app["codeRepository"] = bits["repo"]
    if free:
        app["license"] = "https://www.apache.org/licenses/LICENSE-2.0"
        app["offers"] = {"@type": "Offer", "price": "0", "priceCurrency": "USD"}
    return app


def faq(html):
    """Read the visible FAQ back out of the page.

    Google's rule is that the marked-up answer must be the answer on the
    page, so the only safe source for this is the page itself.
    """
    block = re.search(r"<!-- faq:auto -->(.*?)<!-- /faq:auto -->", html, re.S)
    if not block:
        return None
    items = []
    for m in re.finditer(r"<summary>(.*?)</summary>\s*<div class=\"a\">(.*?)</div>\s*</details>",
                         block.group(1), re.S):
        q = re.sub(r"\s+", " ", re.sub(r"<[^>]+>", "", m.group(1))).strip()
        a = re.sub(r"\s+", " ", re.sub(r"<[^>]+>", " ", m.group(2))).strip()
        if q and a:
            items.append({"@type": "Question", "name": q,
                          "acceptedAnswer": {"@type": "Answer", "text": a}})
    if not items:
        return None
    return {"@type": "FAQPage", "mainEntity": items}


# The six original guides went up on 2026-07-26 and keep that date. A page
# added later needs its own, because datePublished is a machine-readable claim
# and a wrong one is worse than an absent one: it tells a crawler this page is
# older than it is, on a site whose whole argument is that its claims are
# checkable. Add the date here when a guide is added.
PUBLISHED = {
    "agent-tooling-compared.html": "2026-08-11",
    "first-alert.html": "2026-08-04",
    "two-sites.html": "2026-09-27",
    "one-incident-end-to-end.html": "2026-08-04",
    "what-runs-where.html": "2026-08-04",
    "what-is-proven.html": "2026-08-04",
    "security-by-design.html": "2026-10-16",
    "stack-guide.html": "2026-10-16",
    "install.html": "2026-10-20",
    "changes-2026-10.html": "2026-10-16",
    "changes-2026-11.html": "2026-11-27",
}

# The service guides arrived together, on 2026-10-16, so a derived guide takes
# that date unless PUBLISHED says otherwise. A guide for a room added to STACK
# LATER is not from that day: give it its own entry above when it is written,
# or this will claim it is older than it is.
SERVICE_GUIDES_PUBLISHED = "2026-10-16"


def article(bits, name, published="2026-07-26", about=None):
    art = {
        "@type": "TechArticle",
        "headline": bits["title"].split("\u00b7")[0].strip(),
        "name": name,
        "url": bits["url"],
        "description": bits["desc"],
        "inLanguage": "en",
        "datePublished": published,
        "dateModified": published,
        "author": {"@id": f"{SITE}/#org"},
        "publisher": {"@id": f"{SITE}/#org"},
        "mainEntityOfPage": bits["url"],
    }
    if about:
        art["about"] = about
    return art


def guide_crumbs(bits, name):
    """IT-RAT > Guides > the page, which is what the visible crumb says.

    It was two levels until 2026-10-16, IT-RAT > the page, while every guide's
    top bar read "guides / ...": the structured data and the visible text
    describing two different places, which is invariant 2's fault exactly.
    """
    return {"@type": "BreadcrumbList", "itemListElement": [
        {"@type": "ListItem", "position": 1, "name": "IT-RAT", "item": f"{SITE}/"},
        {"@type": "ListItem", "position": 2, "name": "Guides", "item": f"{SITE}/guides.html"},
        {"@type": "ListItem", "position": 3, "name": name, "item": bits["url"]},
    ]}


def top_crumbs(bits, name):
    """IT-RAT > the page: for a page under neither the stack nor the guides."""
    return {"@type": "BreadcrumbList", "itemListElement": [
        {"@type": "ListItem", "position": 1, "name": "IT-RAT", "item": f"{SITE}/"},
        {"@type": "ListItem", "position": 2, "name": name, "item": bits["url"]},
    ]}


def collection(bits, items):
    """The guides hub: a page whose point is the list on it."""
    return [{
        "@type": "CollectionPage",
        "url": bits["url"],
        "name": bits["title"].split("\u00b7")[0].strip(),
        "description": bits["desc"],
        "inLanguage": "en",
        "isPartOf": {"@id": f"{SITE}/#website"},
        "publisher": {"@id": f"{SITE}/#org"},
        "mainEntity": {
            "@type": "ItemList",
            "itemListElement": [
                {"@type": "ListItem", "position": i + 1, "name": name,
                 "url": f"{SITE}/{href}"}
                for i, (href, name) in enumerate(items)
            ],
        },
    }, {"@type": "BreadcrumbList", "itemListElement": [
        {"@type": "ListItem", "position": 1, "name": "IT-RAT", "item": f"{SITE}/"},
        {"@type": "ListItem", "position": 2, "name": "Guides", "item": bits["url"]},
    ]}]


def defined_terms(html, bits):
    """A glossary is a set of terms; say so, from the visible definitions."""
    terms = []
    for m in re.finditer(r'<dt id="([^"]+)">(.*?)</dt>\s*<dd>(.*?)</dd>', html, re.S):
        name = re.sub(r"\s+", " ", re.sub(r"<[^>]+>", " ", m.group(2))).strip()
        desc = re.sub(r"\s+", " ", re.sub(r"<[^>]+>", " ", m.group(3))).strip()
        if name and desc:
            terms.append({"@type": "DefinedTerm", "name": name, "description": desc,
                          "url": f"{bits['url']}#{m.group(1)}"})
    if not terms:
        return None
    return {"@type": "DefinedTermSet", "name": "Glossary of agent-governance terms",
            "url": bits["url"], "description": bits["desc"], "hasDefinedTerm": terms}


def write(path, graph):
    p = ROOT / path
    h = p.read_text(encoding="utf-8")
    block = MARK_OPEN + "\n" + ld({"@context": "https://schema.org", "@graph": graph}) + "\n" + MARK_CLOSE
    if MARK_OPEN in h:
        h2 = re.sub(re.escape(MARK_OPEN) + r".*?" + re.escape(MARK_CLOSE), lambda _: block, h, flags=re.S)
    else:
        h2 = h.replace("</head>", block + "\n</head>", 1)
    if h2 == h:
        print(f"{path:28} unchanged")
        return 0
    p.write_text(h2, encoding="utf-8")
    print(f"{path:28} written")
    return 1


def main():
    # First, so a room without its guide stops this before any page is written.
    derived = [(path, f"{s['name']} guide", s) for path, s in service_guides()]

    n = 0
    idx_html = (ROOT / "index.html").read_text(encoding="utf-8")
    idx = head_bits(idx_html, "index.html")
    graph = [organization(), website(),
             {"@type": "WebPage", "url": f"{SITE}/", "name": idx["title"],
              "description": idx["desc"], "isPartOf": {"@id": f"{SITE}/#website"}}]
    q = faq(idx_html)
    if q:
        graph.append(q)
    n += write("index.html", graph)

    # The Stack page, since 2026-10-20: every service with its room and guide,
    # and the questions that used to sit on the home page.
    st_html = (ROOT / "stack.html").read_text(encoding="utf-8")
    st = head_bits(st_html, "stack.html")
    st_graph = [{"@type": "CollectionPage", "url": f"{SITE}/stack.html", "name": st["title"],
                 "description": st["desc"], "isPartOf": {"@id": f"{SITE}/#website"}}]
    q = faq(st_html)
    if q:
        st_graph.append(q)
    n += write("stack.html", st_graph)

    # Genaryx is Apache-2.0 and public like the seven services under it. This
    # block used to say free=False and strip the repository, from the months it
    # was going to be the one thing we sold. The prose was rewritten when that
    # stopped being true; the markup was not, so search engines kept reading
    # "isAccessibleForFree": false and describing a paid product back to people.
    # Machine-readable claims outlive the copy that contradicts them.
    ent_html = (ROOT / "genaryx.html").read_text(encoding="utf-8")
    ent = head_bits(ent_html, "genaryx.html")
    ent_app = software(ent)
    # You reach it in a browser. Saying so here is what keeps the description
    # from drifting back into "desktop console".
    ent_app["@type"] = ["SoftwareApplication", "WebApplication"]
    ent_app["browserRequirements"] = "Requires a modern browser with WebAuthn support"
    ent_graph = [ent_app, breadcrumbs(ent)]
    q = faq(ent_html)
    if q:
        ent_graph.append(q)
    n += write("genaryx.html", ent_graph)

    hub_html = (ROOT / "guides.html").read_text(encoding="utf-8")
    hub = head_bits(hub_html, "guides.html")
    # what the hub shows, and nothing it does not: the service guides are listed
    # on stack.html since 2026-10-20, so they are not in the hub's ItemList either
    n += write("guides.html", collection(hub, list(GUIDES.items())))

    gl_html = (ROOT / "glossary.html").read_text(encoding="utf-8")
    gl = head_bits(gl_html, "glossary.html")
    gl_graph = [defined_terms(gl_html, gl), guide_crumbs(gl, "Glossary")]
    n += write("glossary.html", [g for g in gl_graph if g])

    for path, name in GUIDES.items():
        html = (ROOT / path).read_text(encoding="utf-8")
        bits = head_bits(html, path)
        graph = [article(bits, name, PUBLISHED.get(path, "2026-07-26")), guide_crumbs(bits, name)]
        q = faq(html)
        if q:
            graph.append(q)
        n += write(path, graph)

    # The guide per room. Its name comes from the registry and its description
    # from its own head; `about` names the room it deepens, by the room's URL,
    # so a machine reading the guide can find what it is a guide TO.
    for path, name, s in derived:
        html = (ROOT / path).read_text(encoding="utf-8")
        bits = head_bits(html, path)
        if not bits["url"]:
            sys.exit(f"{path}: no canonical to read, refusing to guess its URL")
        about = {"@type": "SoftwareApplication", "name": s["name"], "url": f"{SITE}/{s['href']}"}
        graph = [article(bits, name, PUBLISHED.get(path, SERVICE_GUIDES_PUBLISHED), about),
                 guide_crumbs(bits, name)]
        q = faq(html)
        if q:
            graph.append(q)
        n += write(path, graph)

    for path in SERVICE_PAGES:
        html = (ROOT / path).read_text(encoding="utf-8")
        bits = head_bits(html, path)
        if not bits["name"] or not bits["url"]:
            sys.exit(f"{path}: could not read a name or canonical, refusing to guess")
        app = software(bits)
        if path == "services/pocket.html":
            # Pocket runs on iPhone and Apple Watch. The generic line says Linux and macOS.
            app["operatingSystem"] = "iOS, watchOS"
        graph = [app, breadcrumbs(bits)]
        q = faq(html)
        if q:
            graph.append(q)
        n += write(path, graph)

    # Sphere gets four lines of its own rather than a place in SERVICE_PAGES,
    # because the generic service branch would state three things about it that
    # its own page denies. Apache-2.0, when the repository is MIT and the
    # footer says so. "Linux, macOS", when the app runs on iPhone
    # and Apple Watch. And a breadcrumb through "The stack", when the first sentence of
    # the page is that it is not part of the stack.
    #
    # It had no JSON-LD at all until 2026-08-29, which is how it avoided saying
    # anything false; that is not the same as being right, because it sits in
    # the sitemap and is indexed like every other page here. Machine-readable
    # claims outlive the copy that contradicts them, and a licence is the worst
    # of them to get wrong.
    sp_html = (ROOT / "services/sphere.html").read_text(encoding="utf-8")
    sp = head_bits(sp_html, "services/sphere.html")
    if sp["name"] != "Sphere":
        sys.exit(f"services/sphere.html: read the name as {sp['name']!r}, refusing to guess")
    sp_app = software(sp)
    sp_app["operatingSystem"] = "iOS, watchOS"
    sp_app["applicationCategory"] = "LifestyleApplication"
    sp_app["license"] = "https://opensource.org/licenses/MIT"
    # The repository is private (checked 2026-12-06), so the page links none
    # and the machine-readable copy claims none.
    sp_app.pop("codeRepository", None)
    n += write("services/sphere.html", [sp_app, top_crumbs(sp, sp["name"])])

    # The Team page, since 2026-12-06: an AboutPage naming the three people on
    # it. Each person is read off their own card (name, the first part of the
    # visible title, the LinkedIn link), so the markup cannot describe someone
    # the page no longer shows. No worksFor: the page says this is personal
    # open-source work, done outside anyone's employment, and the markup must
    # not claim otherwise.
    tm_html = (ROOT / "team.html").read_text(encoding="utf-8")
    tm = head_bits(tm_html, "team.html")
    people = []
    for m in re.finditer(r'<section class="tpanel" id="([a-z]+)".*?</section>', tm_html, re.S):
        card = m.group(0)
        nm = re.search(r"<h3>(.*?)</h3>", card)
        ti = re.search(r'<div class="title">(.*?)</div>', card)
        li = re.search(r'class="li-link" href="([^"]+)"', card)
        if not (nm and ti and li):
            sys.exit(f"team.html: the card for #{m.group(1)} lacks a name, a title or a LinkedIn link")
        job = html_lib.unescape(re.sub(r"<[^>]+>", "", ti.group(1))).split("\u00b7")[0].strip()
        people.append({"@type": "Person", "name": html_lib.unescape(nm.group(1)).strip(),
                       "jobTitle": job, "sameAs": li.group(1),
                       "url": f"{SITE}/team.html#{m.group(1)}"})
    if len(people) < 3:
        sys.exit(f"team.html: found {len(people)} person cards, refusing to describe a partial team")
    n += write("team.html", [{
        "@type": "AboutPage", "url": tm["url"], "name": tm["title"].split("\u00b7")[0].strip(),
        "description": tm["desc"], "inLanguage": "en",
        "isPartOf": {"@id": f"{SITE}/#website"}, "about": {"@id": f"{SITE}/#org"},
        "mentions": people,
    }, top_crumbs(tm, "Team")])

    print(f"\n{n} file(s) updated")


if __name__ == "__main__":
    main()
