# JaiZakat website

Static, bilingual (Thai default, English) marketing site with Zakat articles, a privacy policy for Google Play, `/llms.txt` and per-page Markdown copies. Python 3 standard library only: no npm, external fonts, scripts or trackers.

## Layout

- `content/site.json`: brand, `base_url` (placeholder `https://jaizakat.com`), `contact`, navigation, home and privacy copy, and the required disclaimer.
- `content/topics.json`: the owner's article topics, in order. The agents office writes one article per topic.
- `content/source_domains.json`: domains the office may cite. Edit it to change the allowlist.
- `content/sources.json`: sources whose quoted excerpt the office found on the fetched page (`verified: true`).
- `content/articles/<slug>.json`: articles. `status` is `draft` until a CEO forum decision approves it, which also sets `approved_by_decision` and `approved_at`.
- `templates/page.html` and `static/`: the page shell and the CSS. Colours come from the office `tokens.css`.

## Build and check

```sh
cd izakat-thailand/apps/website
python3 build.py                 # writes dist/, including noindex drafts under dist/_drafts/
python3 check.py                 # content + dist checks; exit 1 lists each problem
python3 -m unittest discover -s tests
```

`check.py` validates the JSON shape and length limits. It requires matching Thai and English section counts, at least one cite per paragraph, and that every cite is a verified source. It also rejects raw URLs in article text and banned claims (rulings or fatwas, guarantees, "you must pay", "due every Ramadan", live prices or verification, official affiliation), in Thai and English. It also checks the required disclaimer, the llms.txt format, and that no draft reaches `llms.txt`, `llms-full.txt`, the sitemap or the public article folders. Use `--content-only` to skip the `dist/` checks.

Preview locally with `python3 -m http.server -d dist 8080`, or at `http://127.0.0.1:3341/site/` while the office runs.

## Deploy (owner only)

1. Set `contact` in `content/site.json` (Play's privacy policy needs it). Set `base_url` to the real domain if it differs.
2. `python3 build.py --publish && python3 check.py`. `--publish` leaves out `dist/_drafts/`.
3. Upload the contents of `dist/` to any static host (GitHub Pages, Cloudflare Pages, Netlify, S3). The site root redirects to `/th/`. Use `<base_url>/en/privacy/` or `/th/privacy/` as the Play privacy policy URL.

The office never deploys or publishes. Amounts are provisional estimates under the app's unapproved Shafi'i policy. No page may present a ruling or an obligation.
