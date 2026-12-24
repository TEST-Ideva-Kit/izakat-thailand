"""Build the static JaiZakat site from content/ into dist/. Python stdlib only.

Usage: python3 build.py [--publish]   (--publish omits dist/_drafts for deployment)
"""
import argparse
import html
import json
import shutil
from pathlib import Path
from string import Template

HERE = Path(__file__).resolve().parent
LANGS = ("th", "en")  # th is the default language and x-default.


def read(path):
    return json.loads(path.read_text(encoding="utf-8"))


def load(root=HERE):
    content = root / "content"
    sources = {source["id"]: source for source in read(content / "sources.json")}
    articles = [read(path) for path in sorted((content / "articles").glob("*.json"))]
    return read(content / "site.json"), sources, articles


def esc(text):
    return html.escape(text, quote=True)


def url(site, rel):
    return site["base_url"].rstrip("/") + "/" + rel


def other(lang):
    return LANGS[1 - LANGS.index(lang)]


def article_html(article, lang, sources):
    body = article[lang]
    numbers = {sid: n for n, sid in enumerate(article["sources"], 1)}
    parts = [f"<article><h1>{esc(body['title'])}</h1>", f"<p><strong>{esc(body['summary'])}</strong></p>"]
    md = [f"# {body['title']}", "", f"> {body['summary']}", ""]
    for section in body["sections"]:
        parts.append(f"<h2>{esc(section['heading'])}</h2>")
        md += [f"## {section['heading']}", ""]
        for paragraph in section["paragraphs"]:
            refs = "".join(f'<sup><a href="#src-{esc(c)}">[{numbers[c]}]</a></sup>' for c in paragraph["cites"])
            parts.append(f"<p>{esc(paragraph['text'])}{refs}</p>")
            md += [paragraph["text"] + "".join(f" [{numbers[c]}]" for c in paragraph["cites"]), ""]
    return parts, md, numbers


def sources_block(site, lang, sources, numbers):
    label = site["labels"][lang]
    parts = [f"<h2>{esc(label['sources'])}</h2>", '<ol class="sources">']
    md = [f"## {label['sources']}", ""]
    for sid, n in numbers.items():
        s = sources[sid]
        day = s["fetched_at"][:10]
        parts.append(f'<li id="src-{esc(sid)}"><a href="{esc(s["url"])}" rel="noopener">{esc(s["publisher"])} · '
                     f'{esc(s["title"])}</a> ({esc(label["fetched"])} {esc(day)})</li>')
        md.append(f"{n}. [{s['publisher']} · {s['title']}]({s['url']}) ({label['fetched']} {day})")
    parts.append("</ol></article>")
    return parts, md


def home(site, lang, approved):
    copy = site["home"][lang]
    parts = [f'<p class="badge">{esc(copy["badge"])}</p>', f"<h1>{esc(copy['title'])}</h1>",
             f"<p>{esc(copy['lead'])}</p>", f"<p>{esc(copy['cta'])}</p>", '<ul class="features">']
    md = [f"# {site['brand'][lang]}", "", f"> {site['summary'][lang]}", "", f"**{copy['badge']}** · {copy['cta']}", ""]
    for feature in copy["features"]:
        parts.append(f"<li><h3>{esc(feature['heading'])}</h3><p>{esc(feature['text'])}</p></li>")
        md += [f"## {feature['heading']}", "", feature["text"], ""]
    parts += ["</ul>", f'<section class="note" id="policy"><h2>{esc(copy["policy_heading"])}</h2><p>{esc(copy["policy"])}</p></section>',
              f'<section class="note" id="review"><h2>{esc(copy["note_heading"])}</h2><p>{esc(copy["note"])}</p></section>',
              f'<h2 id="articles">{esc(copy["articles_heading"])}</h2>']
    md += [f"## {copy['policy_heading']}", "", copy["policy"], "", f"## {copy['note_heading']}", "", copy["note"], "", f"## {copy['articles_heading']}", ""]
    if approved:
        parts.append("<ul>")
        for article in approved:
            body = article[lang]
            parts.append(f'<li><a href="articles/{esc(article["slug"])}/">{esc(body["title"])}</a> · {esc(body["summary"])}</li>')
            md.append(f"- [{body['title']}]({url(site, f'{lang}/articles/{article['slug']}/index.md')}): {body['summary']}")
        parts.append("</ul>")
    else:
        parts.append(f"<p>{esc(copy['articles_empty'])}</p>")
        md.append(copy["articles_empty"])
    return parts, md


def privacy(site, lang):
    copy = site["privacy"][lang]
    contact = site["contact"].strip()
    parts = [f"<h1>{esc(copy['title'])}</h1>", f"<p>{esc(copy['summary'])}</p>",
             f"<p>{esc(copy['updated_label'])}: {esc(site['privacy']['updated'])}</p>"]
    md = [f"# {copy['title']}", "", f"> {copy['summary']}", "", f"{copy['updated_label']}: {site['privacy']['updated']}", ""]
    for section in copy["sections"]:
        parts.append(f"<h2>{esc(section['heading'])}</h2>")
        parts += [f"<p>{esc(text)}</p>" for text in section["paragraphs"]]
        md += [f"## {section['heading']}", ""] + [line for text in section["paragraphs"] for line in (text, "")]
    contact_text = contact or site["labels"][lang]["contact_pending"]
    parts += [f"<h2>{esc(copy['contact_heading'])}</h2>", f"<p>{esc(contact_text)}</p>"]
    md += [f"## {copy['contact_heading']}", "", contact_text, ""]
    return parts, md


def render(site, template, lang, rel, title, description, main, draft=False):
    """rel is the page directory under dist, e.g. 'th/privacy/'. Links stay relative so any host or /site/ works."""
    root = "../" * rel.count("/")
    lang_rel = rel.removeprefix("_drafts/")
    twin = other(lang) + lang_rel[2:]
    alternates = "" if draft else "\n".join(
        [f'<link rel="alternate" hreflang="{code}" href="{esc(url(site, code + lang_rel[2:]))}">' for code in LANGS]
        + [f'<link rel="alternate" hreflang="x-default" href="{esc(url(site, "th" + lang_rel[2:]))}">'])
    nav = "".join(f'<li><a href="{root}{lang}/{item["path"]}">{esc(item[lang])}</a></li>' for item in site["nav"])
    return Template(template).substitute(
        lang=lang, robots="noindex, nofollow" if draft else "index, follow", title=esc(title),
        description=esc(description), canonical=esc(url(site, lang_rel)), alternates=alternates, root=root,
        skip=esc(site["labels"][lang]["skip"]), brand=esc(site["brand"][lang]), nav_label=esc(site["labels"][lang]["nav"]),
        nav=nav, switch_href=f"{root}{'_drafts/' if draft else ''}{twin}", switch_lang=other(lang),
        switch_label=esc(site["labels"][lang]["switch"]), main="\n".join(main),
        disclaimer=esc(site["disclaimer"][lang]), independence=esc(site["independence"][lang]))


def write(out, rel, text):
    path = out / rel
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text, encoding="utf-8")


def build(root=HERE, out=None, publish=False):
    site, sources, articles = load(root)
    out = out or root / "dist"
    if out.exists():
        shutil.rmtree(out)
    shutil.copytree(root / "static", out / "assets")
    template = (root / "templates/page.html").read_text(encoding="utf-8")
    approved = [a for a in articles if a["status"] == "approved"]
    drafts = [a for a in articles if a["status"] != "approved"]
    pages = []  # (rel, lang, title, md) for llms.txt, llms-full.txt and the sitemap
    footer = lambda lang: ["", "---", "", site["disclaimer"][lang], "", site["independence"][lang], ""]

    def page(rel, lang, title, description, parts, md):
        write(out, rel + "index.html", render(site, template, lang, rel, title, description, parts))
        text = "\n".join(md + footer(lang))
        write(out, rel + "index.md", text)
        pages.append((rel, lang, title, text))

    for lang in LANGS:
        page(f"{lang}/", lang, f"{site['brand'][lang]} · {site['tagline'][lang]}", site["summary"][lang],
             *home(site, lang, approved))
        page(f"{lang}/privacy/", lang, f"{site['privacy'][lang]['title']} · {site['brand'][lang]}",
             site["privacy"][lang]["summary"], *privacy(site, lang))
        for article in approved:
            parts, md, numbers = article_html(article, lang, sources)
            more, more_md = sources_block(site, lang, sources, numbers)
            page(f"{lang}/articles/{article['slug']}/", lang, f"{article[lang]['title']} · {site['brand'][lang]}",
                 article[lang]["summary"], parts + more, md + [""] + more_md)
        if not publish:
            for article in drafts:
                parts, _, numbers = article_html(article, lang, sources)
                more, _ = sources_block(site, lang, sources, numbers)
                rel = f"_drafts/{lang}/articles/{article['slug']}/"
                banner = [f'<p class="badge">{esc(site["labels"][lang]["draft"])}</p>']
                write(out, rel + "index.html", render(site, template, lang, rel, article[lang]["title"], article[lang]["summary"],
                                                      banner + parts + more, draft=True))
    write(out, "index.html", f'<!doctype html><html lang="th"><head><meta charset="utf-8"><title>{esc(site["brand"]["th"])}</title>'
          f'<meta http-equiv="refresh" content="0; url=th/"><link rel="canonical" href="{esc(url(site, "th/"))}"></head>'
          f'<body><p><a href="th/">ภาษาไทย</a> · <a href="en/">English</a></p></body></html>\n')
    write(out, "llms.txt", llms(site, pages))
    write(out, "llms-full.txt", "\n\n".join(f"<!-- {url(site, rel)} -->\n{text}" for rel, _, _, text in pages))
    write(out, "robots.txt", f"User-agent: *\nAllow: /\nDisallow: /_drafts/\n\nSitemap: {url(site, 'sitemap.xml')}\n")
    write(out, "sitemap.xml", sitemap(site, pages))
    return out


def llms(site, pages):
    """llmstxt.org: H1 name, blockquote summary, then H2 sections of markdown links."""
    lines = [f"# {site['brand']['en']} ({site['brand']['th']})", "", f"> {site['summary']['en']}", "",
             site["summary"]["th"], "", site["disclaimer"]["en"] + ". " + site["independence"]["en"], ""]
    groups = {"Pages": [], "Articles (English)": [], "บทความ (ภาษาไทย)": []}
    for rel, lang, title, _ in pages:
        group = "Pages" if "/articles/" not in rel else "Articles (English)" if lang == "en" else "บทความ (ภาษาไทย)"
        groups[group].append(f"- [{title}]({url(site, rel + 'index.md')})")
    for name, links in groups.items():
        if links:
            lines += [f"## {name}", "", *links, ""]
    lines += ["## Optional", "", f"- [Full text of all pages]({url(site, 'llms-full.txt')})", ""]
    return "\n".join(lines)


def sitemap(site, pages):
    rows = ['<?xml version="1.0" encoding="UTF-8"?>',
            '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9" xmlns:xhtml="http://www.w3.org/1999/xhtml">']
    for rel, _, _, _ in pages:
        tail = rel[2:]
        rows.append(f"<url><loc>{esc(url(site, rel))}</loc>" + "".join(
            f'<xhtml:link rel="alternate" hreflang="{code}" href="{esc(url(site, code + tail))}"/>' for code in LANGS)
            + f'<xhtml:link rel="alternate" hreflang="x-default" href="{esc(url(site, "th" + tail))}"/></url>')
    rows.append("</urlset>\n")
    return "\n".join(rows)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--publish", action="store_true", help="omit dist/_drafts")
    print("Built", build(publish=parser.parse_args().publish))
