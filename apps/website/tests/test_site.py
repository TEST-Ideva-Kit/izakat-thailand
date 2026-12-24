import json
import shutil
import sys
import tempfile
import unittest
from pathlib import Path

SITE = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(SITE))
import build  # noqa: E402
import check  # noqa: E402

SOURCE = {"id": "quran-com-abc12345", "url": "https://quran.com/9/103", "publisher": "Quran.com",
          "title": "At-Tawbah 103", "language": "en", "excerpt": "Take from their wealth a charity",
          "fetched_at": "2026-12-24T00:00:00Z", "verified": True}


def body(title, text="Zakat purifies wealth.", cites=("quran-com-abc12345",)):
    return {"title": title, "summary": "A short summary.",
            "sections": [{"heading": "Meaning", "paragraphs": [{"text": text, "cites": list(cites)}]}]}


def article(slug="zakat-on-money", status="draft", **changes):
    data = {"slug": slug, "status": status, "approved_by_decision": None, "approved_at": None,
            "sources": ["quran-com-abc12345"], "th": body("ซะกาตเงิน"), "en": body("Zakat on money")}
    if status == "approved":
        data.update(approved_by_decision=7, approved_at="2026-12-24T00:00:00Z")
    data.update(changes)
    return data


class SiteTest(unittest.TestCase):
    def setUp(self):
        self.root = Path(self.enterContext(tempfile.TemporaryDirectory())) / "website"
        shutil.copytree(SITE, self.root, ignore=shutil.ignore_patterns("dist", "tests", "__pycache__"))
        (self.root / "content/sources.json").write_text(json.dumps([SOURCE]))

    def put(self, data):
        (self.root / f"content/articles/{data['slug']}.json").write_text(json.dumps(data, ensure_ascii=False))

    def test_empty_build_passes_and_has_core_pages(self):
        out = build.build(self.root)
        self.assertEqual([], check.check_content(self.root) + check.check_dist(self.root))
        for rel in ("th/index.html", "en/index.html", "th/privacy/index.html", "en/privacy/index.md", "robots.txt"):
            self.assertTrue((out / rel).is_file(), rel)
        self.assertIn('lang="th"', (out / "th/index.html").read_text())
        self.assertIn('hreflang="en" href="https://jaizakat.com/en/privacy/"', (out / "th/privacy/index.html").read_text())

    def test_drafts_stay_out_of_public_outputs(self):
        self.put(article())
        self.put(article("nisab-for-money", "approved"))
        out = build.build(self.root)
        self.assertEqual([], check.check_content(self.root) + check.check_dist(self.root))
        self.assertTrue((out / "_drafts/en/articles/zakat-on-money/index.html").is_file())
        self.assertIn("noindex", (out / "_drafts/en/articles/zakat-on-money/index.html").read_text())
        for name in ("llms.txt", "llms-full.txt", "sitemap.xml", "en/index.html"):
            text = (out / name).read_text()
            self.assertNotIn("zakat-on-money", text, name)
        self.assertIn("https://jaizakat.com/en/articles/nisab-for-money/index.md", (out / "llms.txt").read_text())
        self.assertIn("[1]", (out / "en/articles/nisab-for-money/index.md").read_text())
        self.assertFalse((build.build(self.root, publish=True) / "_drafts").exists())

    def test_draft_leak_is_detected(self):
        self.put(article())
        out = build.build(self.root)
        (out / "llms.txt").write_text((out / "llms.txt").read_text() + "- [x](https://jaizakat.com/en/articles/zakat-on-money/index.md)\n")
        self.assertTrue(any("draft appears in llms.txt" in e for e in check.check_dist(self.root)))

    def test_citation_rules(self):
        verified = {"quran-com-abc12345"}
        self.assertEqual([], check.check_article(article(), "zakat-on-money", verified))
        uncited = article(en=body("Zakat", cites=()))
        self.assertTrue(any("at least one cite" in e for e in check.check_article(uncited, "zakat-on-money", verified)))
        self.assertTrue(any("not a verified" in e for e in check.check_article(article(), "zakat-on-money", set())))
        stray = article(en=body("Zakat", cites=("other-source",)))
        self.assertTrue(any("not in the article sources" in e for e in check.check_article(stray, "zakat-on-money", verified)))

    def test_schema_language_and_approval_rules(self):
        verified = {"quran-com-abc12345"}
        two = body("Zakat")
        two["sections"].append(two["sections"][0])
        self.assertTrue(any("sections" in e for e in check.check_article(article(en=two), "zakat-on-money", verified)))
        self.assertTrue(any("approved needs" in e for e in check.check_article(
            article(status="approved", approved_by_decision=None), "zakat-on-money", verified)))
        long = article(en=body("x" * 121))
        self.assertTrue(any("exceeds 120" in e for e in check.check_article(long, "zakat-on-money", verified)))
        self.assertTrue(any("raw URL" in e for e in check.check_article(
            article(en=body("Zakat", text="See www.example.com")), "zakat-on-money", verified)))

    def test_banned_claims(self):
        for text in ("This app issues a fatwa on your savings.", "Your amount is guaranteed.", "You must pay 2,500 baht.",
                     "Zakat is due every Ramadan.", "We use live gold prices.", "The app verifies your balances.",
                     "JaiZakat is endorsed by the Islamic Council.", "คุณต้องจ่ายซะกาต 2,500 บาท", "จ่ายทุกเดือนรอมฎอน",
                     "แอปอย่างเป็นทางการของสำนักจุฬาราชมนตรี", "ราคาทองเรียลไทม์"):
            self.assertTrue(check.banned(text), text)
        for text in ("JaiZakat is not affiliated with any Zakat authority.", "Ask a scholar if unsure.",
                     "Prices change due to market moves.", "แอปไม่ได้รับรองผล โปรดปรึกษาผู้รู้"):
            self.assertEqual([], check.banned(text), text)

    def test_disclaimer_is_required(self):
        site = json.loads((self.root / "content/site.json").read_text())
        site["disclaimer"]["en"] = "Estimate"
        (self.root / "content/site.json").write_text(json.dumps(site, ensure_ascii=False))
        self.assertTrue(any("disclaimer.en" in e for e in check.check_content(self.root)))

    def test_llms_lint(self):
        base = "https://jaizakat.com"
        good = "# JaiZakat\n\n> Summary\n\n## Pages\n\n- [Home](https://jaizakat.com/en/index.md)\n"
        self.assertEqual([], check.lint_llms(good, base))
        self.assertTrue(check.lint_llms("JaiZakat\n> Summary\n", base))
        self.assertTrue(check.lint_llms("# J\n\n## Pages\n- [Home](https://other.test/a.md)\n", base))


if __name__ == "__main__":
    unittest.main()
