# RegTrac — agent conventions

Layer 1 (rule-writers) of the sousveillance stack: RegTrac (this) + SROTrac (`Projects/srotrac/`) + LobbyWatch (live 2026-09-26, `Projects/lobbywatch/`, lobbywatch.cashlessconsumer.in). Read `SOUSVEILLANCE.md` for the concept; keep layer language consistent across all three ("rule-writers / rule-borrowers / rule-buyers").

## Scope rules

- **RegTrac = statutory regulators of India's financial sector** (central statutes). SROs and industry associations belong to SROTrac. Consultation-commentary/lobby access belongs to LobbyWatch (live since 2026-09-26). If an item fits two layers, RegTrac holds the regulator-side fact and cross-links ("layer link") to the other project — do not duplicate rosters here.
- **Statutory core** (7): RBI, SEBI, IRDAI, PFRDA, IBBI, IFSCA, NABARD. **Statutory adjacent**: DICGC, NHB, SIDBI, NFRA. **Non-statutory context** (clearly flagged): FSDC, NPCI. Adding entities requires a central statute — no ministries, no associations.
- Leadership rows **must** carry a source_url (PIB, RBI/SEBI/IRDAI press releases, or mainstream business press). ETBFSI 2025 recap + regulator sites are acceptable; unverified WhatsApp-forward-style aggregators are not.
- Current leadership facts (as of 2026-09-12): RBI Gov Sanjay Malhotra (Dec 2024); DGs Rabi Sankar, Janakiraman (reappointed to Jun 2028), Poonam Gupta (Apr 2025), Murmu (Oct 2025); SEBI Tuhin Kanta Pandey (Feb/Mar 2025); IRDAI Ajay Seth (term from ~Sep 2025; predecessor Debasish Panda); PFRDA S. Ramann (Jun 2025); IFSCA K. Rajaraman (extended to Oct 2028); IBBI Ravi Mital (succession search opened Jun 2026); NABARD Shaji K V (since 2023). IBBI succession and any PFRDA/SEBI WTM churn are the most likely near-term changes — re-verify before editing.

## Build & deploy

- Single source of truth: `data/*.csv` → `python3 scripts/build.py` regenerates all HTML + `data/regtrac.duckdb` + llms.txt/llms-full.txt + sitemap + robots + og.png. Never hand-edit generated HTML.
- Deploy = push to `main` (GitHub Actions → Pages, workflow build type). Live: https://regtrac.cashlessconsumer.in (CNAME file already in repo; **DNS CNAME record `regtrac → cashlessconsumer.github.io` still needs manual add on Netlify DNS** — token cannot write DNS records).
- duckdb ≥1.4 requires explicit column types in CREATE TABLE — build.py already emits `VARCHAR`; keep that pattern.
- **Deterministic builds (2026-11-30):** the asset `?v=` token is a content hash of `css/style.css`+`js/main.js`+`js/search.js`, `AS_OF` derives from the newest ISO date in `data/events.csv` (clamped to today), the feed's `lastBuildDate` is the newest published post date, and `social_check.py` rewrites its JSON only when a verdict changes. No wall-clock value is written into any page or llms file — never reintroduce one, or `refresh.sh`'s NO-CHANGE branch can never fire. `scripts/refresh.sh` also writes a gitignored `.last_refresh` marker; the freshness watchdog (`85e22e77`) reads that marker, not the deployed Last-Modified header.
- **Snapshot hygiene (2026-12-02):** `refresh.sh`'s `fetch()` keeps the previous `data/raw/*.html` when curl gets a WAF block page (Cloudflare / Akamai "Access Denied"). On 2026-12-01 such pages for NHB and NPCI replaced good snapshots and faked `nhb:x, nhb:linkedin` + all five NPCI handles as "drift". NPCI still needs a real snapshot: `agent-browser open https://www.npci.org.in/`, `agent-browser eval "document.documentElement.outerHTML"`, JSON-decode that string into `data/raw/npci.html`; NHB via `ocitwo.sh` curl of `https://www.nhb.org.in/`. A ⚠ drift line in Discord is only news if the official-site snapshot is a genuine page.
- **Guard scope (2026-12-18):** the block-page guard must match block *signatures* (`Attention Required! | Cloudflare`, `Just a moment`, `Access Denied`/`edgesuite`, `Unauthorised Access`/`Support ID`, `cf-error-details`, `Cloudflare Ray ID`), never a bare `cloudflare` — every page loading `cdnjs.cloudflare.com` assets contains that string, so the old pattern silently rejected the PFRDA, IFSCA and DICGC homepages and froze their snapshots 2026-12-02 → 2026-12-18 (drift check blind for those three). Verdict was unchanged once they refreshed (32/32, missing=none). Any future guard tweak: test it against a known-blocked page (NPCI's Akamai 403) *and* a known-good page that uses a CDN.
- **Known limit of `social_check.py`:** it concatenates every snapshot into one corpus and asks whether the handle appears *anywhere*, so a handle still linked on some other regulator's page can mask its removal from its own site. Per-entity scoping is the fix if the check ever needs to be sharper.
- npci: refresh the snapshot via agent-browser (Akamai 403s plain curl); nabard: curl from ocitwo (times out from the sandbox).
- Per-rule: always pass explicit absolute output paths to any CLI that writes files (agent-browser screenshot takes `--full`, not `--full-page`).

## Blog / weekly edition

Nav label is **Blog** (synced with SROTrac; the old "Briefs" label is retired). `scripts/bloggen.py` renders every `blog/posts/*.md` into `blog/` — per-regulator briefs carry `regulator: <id>`; weekly editions set `event_type: weekly` and also carry the `regulator` of the week's lead entity, because `scripts/editorial.py` requires `regulator` in front matter and rejects it if it is not in `data/regulators.csv`. The **RegTrac Weekly agent** (Zo automation `500c6e1b`, Mondays 09:20 IST, posts to Discord #policy-research) researches the week's most consequential development across the register, writes a sourced post, rebuilds, tests (test_publication.py must ALL PASS), and pushes. Inaugural post: `2026-09-26-ibbi-succession-watch.md`.

Status 2026-10-20: the weekly agent had been disabled since the 2026-10-05 run and no weekly edition was published for 2026-09-28 through 2026-10-19. It was reactivated with the same model profile the sibling desks use. The Sousveillance Stack Watch (`85e22e77`) now also checks weekly-blog cadence and automation enablement, because site Last-Modified stays fresh from daily rebuilds even when nothing editorial ships.

## Content voice

- Consumer-first ("For the person paying" section on every entity page — grievance routes with escalation steps).
- Watchpoints name the accountability gap in plain language (ACC appointments, unpublished consultation comments, Calcutta HC ruling on IBBI Chairperson acting as Disciplinary Committee, etc.).
- Every number sourced; if a figure is unsourced, leave it out.

## Editorial pipeline (persona swarm → gate → publication test)

Three scripts, one direction: the swarm proposes, the managing editor disposes, the test proves the result shipped.

| Stage | Command | Output |
| --- | --- | --- |
| compose | `python3 scripts/swarm.py --all [--only-changed]` | `blog/posts/brief-<id>.md`, one per regulator, `status: review`, six personas credited |
| gate | `python3 scripts/editorial.py check [--strict] [--coverage] [--promote] [--summary FILE]` | pass/fail per post + a markdown report; `--promote` flips clean drafts to `published` |
| render | `python3 scripts/build.py && python3 scripts/bloggen.py` | blog pages, per-regulator streams, `feed.xml`, sitemap, duckdb |
| test (offline) | `python3 tests/test_publication.py [--regulator ID] [--markdown FILE]` | per-regulator matrix: brief reachable from entity page, own stream, cross-regulator stream, sitemap, feed |
| test (live) | `python3 tests/test_live.py [--base URL]... [--fallback]` | same matrix over HTTP against the deployed site |

- Supporting modules: `frontmatter.py` (front-matter reader/writer), `blog_content.py` (editorial-desk notes for entities with no deep-dive page, plus layer links).
- Composer never sets editorial status: an existing `published`/`review` status is preserved on recompose, so a `swarm.py --all` run cannot silently demote a brief out of `feed.xml`.
- `tests/test_live.py` defaults to the custom domain and offers `--fallback` to `https://cashlessconsumer.github.io/regtrac` — the custom-domain CNAME is still pending, so use `--base https://cashlessconsumer.github.io/regtrac` in CI.
- Personas credited per brief: tracker · evidence · advocate · institutional · mapper · skeptic · editor. The editor is `scripts/editorial.py`.
- Gate rules: every `What changed` / `Who is affected` / `What to watch` bullet that carries a figure needs a source link in that section; sources declared in front matter must survive into the rendered page; no bare `Rs`/`crore`/`per cent` without attribution.
- `--coverage` requires a published brief for every regulator in `data/regulators.csv`; `--strict` makes drafts with errors block the run. Use both in CI, plus `--promote` only on `main`.
- **CI ownership:** `editorial.yml` owns compose + gate + test, and on `main` it commits promoted artifacts but never deploys. `deploy.yml` owns the `pages-*` concurrency group and is the single publisher. Never give the two workflows the same concurrency group — that made them cancel each other on every push.
- On `main`, the editorial job commits promoted artifacts and then **dispatches `deploy.yml` explicitly** — a push made with the default `GITHUB_TOKEN` does not trigger other workflows, so a bot commit alone would leave the promoted briefs unpublished.
- CI entry points: `editorial.yml` (PR gate + one sticky PR comment, `main` publish, `workflow_dispatch` with an optional `regulator` input) and `deploy.yml` (build + Pages, `workflow_dispatch` enabled). Both exercised green on 2026-09-13.
- `deploy.yml` ends with a non-blocking `smoke` job (`tests/test_live.py`) that fetches every regulator's entity page, stream and briefs over HTTP from https://cashlessconsumer.github.io/regtrac after a 30 s propagation wait. Point it anywhere with `python3 tests/test_live.py --base <url>`; the branded domain is skipped until its DNS CNAME lands.

## Design language (decision 2026-09-26, synchronised)

One shared design language for the sousveillance stack: the SROTrac gazette/ledger skin (paper #ededf0, ruled lines + grain, seal blue #1d4ed8, Fraunces/Newsreader/IBM Plex Mono, ledger tables, stack band + gazette footer on every page). This supersedes the earlier separate-skins decision — the user called for synchronised UI/UX. RegTrac was ported from the old dark navy/amber brief to the gazette language on 2026-09-26; SROTrac is the reference implementation (its `scripts/site.py` CSS + masthead/footer/band are the source of truth).

Shared contract: `.stack` band markup identical on both (same classes, "You are here" on the live layer); same masthead anatomy (brand em + mono uppercase nav); same 4-paragraph site-footer. Site-specific content components (regulator tables, leadership grids, briefs stream) keep RegTrac's classes but are styled from SROTrac's patterns — when SROTrac's design moves, port it here.

## Activity & Social pages (2026-09-26, SROTrac parity)

- `activity.html` — newest-first feed: 14 leadership appointments (from `leadership.csv`) + all 38 tracked events (`events.csv`), per-type `fchip` filters. Distinct from Timeline (chronological history ledger).
- `social.html` — official-accounts register: 40 accounts across 13 entities in `data/social.csv` (columns: entity,platform,handle,url,source,verified,notes). `source=official site` rows carry the ✓ drift check; `source=platform lookup` rows (SEBI x2, IRDAI x2, NABARD x4) carry the ✎ mark and are skipped by the checker. FSDC has no public accounts (coordination council). Per-entity strips render on every `reg-*.html` page.
- Drift check: `python3 scripts/social_check.py` verifies each official-site account is still linked from the entity's own homepage snapshot in `data/raw/*.html` (site→account direction; platform walls can't block this). Writes `data/social_check.json`. Missing handles = ⚠ rebrand/takeover early signal.
- Pipeline: `scripts/refresh.sh` = homepage re-fetch → build.py → bloggen.py → social_check.py → commit/push on change (rebases before push; CI deploys). Runs daily 07:45 IST via automation (posts one line to Discord #policy-research, silent unless changed/drift).
- NPCI (Akamai) and NABARD block curl: refresh logs FETCH FAIL (stale snapshot, non-fatal). Re-capture `data/raw/npci.html` via agent-browser when its accounts look stale.

2026-09-26 pipeline parity: RegTrac now mirrors SROTrac's content pipeline — activity.html (reverse-chron feed), social.html (official-accounts register with per-entity cards + drift check via scripts/social_check.py against data/raw/ snapshots), scripts/refresh.sh daily (07:45 IST automation, #policy-research). When a shared pipeline component moves, land it in both repos same-day.

## Blog archive layer (2026-09-27)

`scripts/bloggen.py` now also renders `blog/archive.html` (all posts grouped year → month with event_type chips + filter) and `blog/<year>.html` per year; `blog/index.html` is capped to the latest 12 with year navigation, and archive/year URLs are patched into `sitemap.xml`. Categories on this desk = the posts' `event_type` (weekly/leadership/reform/…). The weekly agent (`500c6e1b`) is instructed to write the annual review edition ("The year in regulation <YYYY>") on the first Monday of January.

## Freshness audit 2026-10-02

- Content-freshness sweep (Sep 26 → Oct 2) found the refresh agents were rebuilding but not capturing new facts. SEBI WTM roster was 3 officials short: Kamlesh Chandra Varshney (WTM since 2023-09, reappointed 2026-09-15 by ACC/DoPT S.O. 5142(E) to 2029-08-04 or further orders), Amarjeet Singh (WTM 2023-09, 3-year term ended 2026-09, no renewal announced — flagged), K V R Murty (WTM, took charge 2026-04-15, PR 24/2026, 3-year term). leadership.csv + events.csv updated; live verified.
- Per-regulator pages (reg-*.html) are hand-authored statics like SROTrac's sro-*.html — build.py regenerates index/timeline/activity/social/members pages only. Leadership facts live in BOTH leadership.csv AND the reg-*.html pages; keep them in sync manually.
