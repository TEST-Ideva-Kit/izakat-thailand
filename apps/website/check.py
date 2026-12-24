"""Deterministic checks for the JaiZakat site content and build. Python stdlib only.

Usage: python3 check.py [--content-only]   Exit status 1 lists every problem found.
Run build.py first unless --content-only is given.
"""
import argparse
import html
import json
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
LANGS = ("th", "en")
SLUG = re.compile(r"[a-z0-9]+(?:-[a-z0-9]+){0,9}")
SOURCE_ID = re.compile(r"[a-z0-9][a-z0-9-]{2,63}")
CAPS = {"title": 120, "summary": 300, "heading": 120, "text": 1200, "excerpt": 500, "sections": 12, "paragraphs": 8}
DISCLAIMER = {"en": "Estimate under the app's Shafi'i policy · consult a scholar if unsure",
              "th": "ประมาณการตามนโยบายมัซฮับชาฟิอีของแอป · หากไม่แน่ใจโปรดปรึกษาผู้รู้"}
RAW_URL = re.compile(r"(?i)https?://|www\.|\b[a-z0-9-]+\.(?:com|org|net|or\.th|go\.th|ac\.th|co\.th|jo|eg|io)\b")
# Claims the site may never make, English and Thai. Negated forms ("not affiliated with") are allowed.
BANNED = {
    "ruling or fatwa authority": r"(?i)\b(?:we|jaizakat|the app|this (?:app|site|article|page))\s+(?:is|issues?|gives?|provides?|makes?)\s+(?:an?\s+)?(?:official\s+|religious\s+)?(?:fatwa|ruling)"
                                 r"|(?:แอป|เรา|จ่ายซะกาต|บทความนี้)\S{0,12}(?:ออก|ให้|เป็น)(?:คำ)?(?:ฟัตวา|คำวินิจฉัย)",
    "certified or guaranteed obligation": r"(?i)(?<!not )(?<!n't )\b(?:certified|guarantee[ds]?)\b|(?<!ไม่)รับประกัน|ได้รับการรับรอง|(?<!ไม่)(?<!ไม่ได้)รับรองว่า",
    "instruction to pay an amount": r"(?i)\byou\s+(?:must|have to|are required to|are obliged to|need to)\s+pay\b|(?:คุณ|ท่าน)\s*(?:ต้อง|จะต้อง|จำเป็นต้อง)(?:จ่าย|ชำระ)",
    "due date claim": r"(?i)\b(?:is|are|becomes?|falls?)\s+due\b|\bamount\s+due\b|\bdue\s+(?:every|each|in|on|by)\b|ทุก(?:เดือน)?รอม(?:ฎ|ฏ|ด)อน|(?:ถึง|ครบ)กำหนด(?:จ่าย|ชำระ)",
    "price feed or verification claim": r"(?i)\blive\s+(?:gold\s+)?prices?\b|\breal[- ]time\b|\bprice\s+feed\b|\bautomatically\s+(?:fetch|update|track)s?\b.{0,20}\bprices?\b"
                                        r"|\bverif(?:y|ies|ied)\s+your\s+(?:assets|balances?|accounts?|wealth)\b|\bconnects?\s+to\s+your\s+bank"
                                        r"|ราคาทอง\S{0,6}(?:เรียลไทม์|แบบสด)|ดึงราคา\S{0,6}อัตโนมัติ|ตรวจสอบ(?:ทรัพย์สิน|ยอดเงิน|บัญชี)ของคุณ|เชื่อมต่อ(?:กับ)?บัญชีธนาคาร",
    "official affiliation claim": r"(?i)(?<!not )(?<!n't )\b(?:affiliated with|endorsed by|approved by|certified by|on behalf of|in partnership with|official app)\b"
                                  r"|(?:แอป|เว็บไซต์)\S{0,6}อย่างเป็นทางการ|ได้รับการรับรองจาก|ในนามของ|(?<!ไม่ได้)เป็นพันธมิตร",
}


def read(path):
    return json.loads(path.read_text(encoding="utf-8"))


def banned(text):
    return [name for name, pattern in BANNED.items() if re.search(pattern, text)]


def strings(value):
    if isinstance(value, str):
        yield value
    elif isinstance(value, dict):
        for item in value.values():
            yield from strings(item)
    elif isinstance(value, list):
        for item in value:
            yield from strings(item)


def text_field(errors, where, value, cap):
    if not isinstance(value, str) or not value.strip():
        errors.append(f"{where}: missing text")
        return False
    if len(value) > cap:
        errors.append(f"{where}: {len(value)} characters exceeds {cap}")
    if RAW_URL.search(value):
        errors.append(f"{where}: raw URL in text")
    for name in banned(value):
        errors.append(f"{where}: banned claim ({name})")
    return True


def check_sources(sources):
    errors = []
    if not isinstance(sources, list):
        return ["sources.json: expected a list"]
    keys = {"id", "url", "publisher", "title", "language", "excerpt", "fetched_at", "verified"}
    seen = set()
    for n, source in enumerate(sources):
        where = f"sources.json[{n}]"
        if not isinstance(source, dict) or set(source) != keys:
            errors.append(f"{where}: expected keys {sorted(keys)}")
            continue
        if not isinstance(source["id"], str) or not SOURCE_ID.fullmatch(source["id"]) or source["id"] in seen:
            errors.append(f"{where}: invalid or duplicate id")
        seen.add(source["id"])
        if not isinstance(source["url"], str) or not re.fullmatch(r"https?://[^\s\"<>]+", source["url"]):
            errors.append(f"{where}: invalid url")
        if source["verified"] not in (True, False):
            errors.append(f"{where}: verified must be true or false")
        for key, cap in (("publisher", 120), ("title", 200), ("excerpt", CAPS["excerpt"]), ("language", 10), ("fetched_at", 40)):
            if not isinstance(source[key], str) or not source[key].strip() or len(source[key]) > cap:
                errors.append(f"{where}: {key} missing or longer than {cap}")
    return errors


def check_article(article, name, verified):
    """Errors for one article dict; verified is the set of sources.json ids with verified=true."""
    errors = []
    keys = {"slug", "status", "approved_by_decision", "approved_at", "sources", "th", "en"}
    if not isinstance(article, dict) or set(article) != keys:
        return [f"{name}: expected keys {sorted(keys)}"]
    if not isinstance(article["slug"], str) or not SLUG.fullmatch(article["slug"]) or article["slug"] != name:
        errors.append(f"{name}: slug must match the file name and use lowercase words and hyphens")
    if article["status"] not in ("draft", "approved"):
        errors.append(f"{name}: status must be draft or approved")
    if article["status"] == "approved":
        if type(article["approved_by_decision"]) is not int or not isinstance(article["approved_at"], str) or not article["approved_at"]:
            errors.append(f"{name}: approved needs approved_by_decision (CEO decision id) and approved_at")
    elif article["approved_by_decision"] is not None or article["approved_at"] is not None:
        errors.append(f"{name}: a draft cannot carry approval fields")
    listed = article["sources"]
    if not isinstance(listed, list) or not listed or len(set(listed)) != len(listed):
        errors.append(f"{name}: sources must be a non-empty list of unique ids")
        listed = []
    for sid in listed:
        if sid not in verified:
            errors.append(f"{name}: source {sid} is not a verified sources.json entry")
    counts = {}
    for lang in LANGS:
        where = f"{name}.{lang}"
        body = article[lang]
        if not isinstance(body, dict) or set(body) != {"title", "summary", "sections"}:
            errors.append(f"{where}: expected title, summary and sections")
            continue
        text_field(errors, where + ".title", body["title"], CAPS["title"])
        text_field(errors, where + ".summary", body["summary"], CAPS["summary"])
        sections = body["sections"]
        if not isinstance(sections, list) or not 1 <= len(sections) <= CAPS["sections"]:
            errors.append(f"{where}: needs 1 to {CAPS['sections']} sections")
            continue
        counts[lang] = len(sections)
        for i, section in enumerate(sections):
            spot = f"{where}.sections[{i}]"
            if not isinstance(section, dict) or set(section) != {"heading", "paragraphs"}:
                errors.append(f"{spot}: expected heading and paragraphs")
                continue
            text_field(errors, spot + ".heading", section["heading"], CAPS["heading"])
            paragraphs = section["paragraphs"]
            if not isinstance(paragraphs, list) or not 1 <= len(paragraphs) <= CAPS["paragraphs"]:
                errors.append(f"{spot}: needs 1 to {CAPS['paragraphs']} paragraphs")
                continue
            for j, paragraph in enumerate(paragraphs):
                at = f"{spot}.paragraphs[{j}]"
                if not isinstance(paragraph, dict) or set(paragraph) != {"text", "cites"}:
                    errors.append(f"{at}: expected text and cites")
                    continue
                text_field(errors, at, paragraph["text"], CAPS["text"])
                cites = paragraph["cites"]
                if not isinstance(cites, list) or not cites:
                    errors.append(f"{at}: every paragraph needs at least one cite")
                    continue
                for cite in cites:
                    if cite not in listed:
                        errors.append(f"{at}: cite {cite} is not in the article sources")
    if len(counts) == 2 and counts["th"] != counts["en"]:
        errors.append(f"{name}: Thai has {counts['th']} sections and English has {counts['en']}")
    return errors


def check_content(root=HERE):
    content = root / "content"
    errors = []
    try:
        site = read(content / "site.json")
        sources = read(content / "sources.json")
        read(content / "topics.json")
    except (OSError, ValueError) as error:
        return [f"content: {error}"]
    for lang in LANGS:
        if site.get("disclaimer", {}).get(lang) != DISCLAIMER[lang]:
            errors.append(f"site.json: disclaimer.{lang} must be exactly '{DISCLAIMER[lang]}'")
    for key in ("home", "privacy", "brand", "summary", "independence"):
        for text in strings(site.get(key)):
            errors += [f"site.json {key}: banned claim ({name}) in '{text[:60]}'" for name in banned(text)]
    errors += check_sources(sources)
    verified = {s.get("id") for s in sources if isinstance(s, dict) and s.get("verified") is True} if isinstance(sources, list) else set()
    for path in sorted((content / "articles").glob("*.json")):
        try:
            article = read(path)
        except ValueError as error:
            errors.append(f"{path.name}: invalid JSON ({error})")
            continue
        errors += check_article(article, path.stem, verified)
    return errors


def lint_llms(text, base_url):
    """llmstxt.org shape: '# Name', a '> ' summary, then '## ' sections whose list items are markdown links."""
    errors = []
    lines = text.splitlines()
    if not lines or not re.fullmatch(r"# \S.*", lines[0]):
        errors.append("llms.txt: first line must be an H1 name")
    body = [line for line in lines[1:] if line.strip()]
    if not body or not body[0].startswith("> "):
        errors.append("llms.txt: the H1 must be followed by a '> ' summary")
    if any(line.startswith("# ") for line in body):
        errors.append("llms.txt: only one H1 allowed")
    section = False
    for line in body:
        if line.startswith("## "):
            section = True
        elif line.startswith("- "):
            match = re.fullmatch(r"- \[[^\]]+\]\(([^)\s]+)\)(?:: .+)?", line)
            if not section or not match:
                errors.append(f"llms.txt: malformed link line '{line[:80]}'")
            elif not match[1].startswith(base_url.rstrip("/") + "/") or not match[1].endswith((".md", ".txt")):
                errors.append(f"llms.txt: link must be an absolute .md or .txt URL under base_url: {match[1]}")
        elif line.startswith("#"):
            errors.append(f"llms.txt: only H2 sections allowed '{line[:80]}'")
    if not section:
        errors.append("llms.txt: needs at least one H2 section")
    return errors


def check_dist(root=HERE):
    dist = root / "dist"
    content = root / "content"
    site = read(content / "site.json")
    errors = []
    try:
        llms = (dist / "llms.txt").read_text(encoding="utf-8")
        full = (dist / "llms-full.txt").read_text(encoding="utf-8")
        sitemap = (dist / "sitemap.xml").read_text(encoding="utf-8")
    except OSError:
        return ["dist: missing llms.txt, llms-full.txt or sitemap.xml; run build.py"]
    errors += lint_llms(llms, site["base_url"])
    for path in sorted((content / "articles").glob("*.json")):
        article = read(path)
        slug = article.get("slug", path.stem)
        marker = f"/articles/{slug}/"
        if article.get("status") == "approved":
            if marker not in sitemap or marker not in llms:
                errors.append(f"{slug}: approved article missing from sitemap.xml or llms.txt")
            continue
        for name, text in (("llms.txt", llms), ("llms-full.txt", full), ("sitemap.xml", sitemap)):
            if marker in text:
                errors.append(f"{slug}: draft appears in {name}")
        for lang in LANGS:
            if (dist / lang / "articles" / slug).exists():
                errors.append(f"{slug}: draft rendered outside _drafts")
    for page in sorted(dist.rglob("index.html")):
        rel = page.relative_to(dist).as_posix()
        if rel == "index.html":
            continue
        text = html.unescape(page.read_text(encoding="utf-8"))
        lang = re.search(r'<html lang="(\w+)"', text)
        if not lang or lang[1] not in LANGS or DISCLAIMER[lang[1]] not in text:
            errors.append(f"{rel}: missing the required disclaimer")
        if rel.startswith("_drafts/") != ('content="noindex' in text):
            errors.append(f"{rel}: drafts and only drafts must be noindex")
        if re.search(r"(?i)<script|<link[^>]+stylesheet[^>]+https?:|https?://fonts\.|googletagmanager|google-analytics", text):
            errors.append(f"{rel}: external script, font or tracker")
    return errors


def main(argv=None):
    parser = argparse.ArgumentParser(description="Check JaiZakat site content and build output")
    parser.add_argument("--content-only", action="store_true")
    args = parser.parse_args(argv)
    errors = check_content()
    if not args.content_only:
        errors += check_dist()
    if not read(HERE / "content/site.json").get("contact", "").strip():
        print("warning: site.json contact is empty; fill it in before publishing the privacy policy", file=sys.stderr)
    for error in errors:
        print(error)
    print(f"{len(errors)} problem(s)")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
