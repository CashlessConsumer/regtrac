#!/usr/bin/env bash
# RegTrac daily refresh: re-fetch regulator homepages (social-drift snapshots),
# rebuild the site, run the social drift check, commit & push on change.
# Designed to be run by the daily automation agent (and safe to run by hand).
set -uo pipefail
cd "$(dirname "$0")/.."

UA="Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36"
RAW=data/raw
fetch() { # fetch <url> <outfile> — keeps the old snapshot if the new one is a WAF block page
  # Minimum plausible homepage size: RBI's WAF serves a ~620-byte "Unauthorised
  # Access / Support ID" stub with a 200 that no keyword below catches (2026-12-08),
  # and the drift check then reports all RBI handles as missing.
  local tmp; tmp=$(mktemp)
  curl -sL --max-time 40 -A "$UA" "$1" -o "$tmp"
  # Block-page signatures only. Matching bare 'cloudflare' false-positived on
  # every page that loads cdnjs.cloudflare.com assets, which silently froze the
  # PFRDA, IFSCA and DICGC snapshots from 2026-12-02 (found 2026-12-18).
  if [ "$(wc -c < "$tmp")" -ge 5000 ] && \
     ! grep -qiE 'attention required!? *\| *cloudflare|just a moment|you have been blocked|cf-error-details|cloudflare ray id|access denied|unauthori[sz]ed access|support id|edgesuite' "$tmp"; then
    mv "$tmp" "$2"
  else
    rm -f "$tmp"; return 1
  fi
}

FAILED=0
# Homepage snapshots backing the social-presence drift check. Failures are
# non-fatal: a stale snapshot keeps the previous verdict, the check just skips
# a beat, so one blocked day must not overwrite a good snapshot — fetch() above
# rejects WAF block pages (a Cloudflare page for nhb and an Akamai 403 for npci
# silently landed in data/raw on 2026-12-01 and faked a drift alarm).
# npci + nabard block plain curl entirely; top those up via agent-browser / ocitwo.
fetch "https://www.rbi.org.in"    "$RAW/rbi.html"    || { echo "FETCH FAIL rbi";    FAILED=1; }
fetch "https://www.sebi.gov.in"   "$RAW/sebi.html"   || { echo "FETCH FAIL sebi";   FAILED=1; }
fetch "https://irdai.gov.in"      "$RAW/irdai.html"  || { echo "FETCH FAIL irdai";  FAILED=1; }
fetch "https://pfrda.org.in"      "$RAW/pfrda.html"  || { echo "FETCH FAIL pfrda";  FAILED=1; }
fetch "https://ibbi.gov.in"       "$RAW/ibbi.html"   || { echo "FETCH FAIL ibbi";   FAILED=1; }
fetch "https://ifsca.gov.in"      "$RAW/ifsca.html"  || { echo "FETCH FAIL ifsca";  FAILED=1; }
fetch "https://www.nabard.org"    "$RAW/nabard.html" || { echo "FETCH FAIL nabard (blocks curl; optional)"; }
fetch "https://dicgc.org.in"      "$RAW/dicgc.html"  || { echo "FETCH FAIL dicgc";  FAILED=1; }
fetch "https://nhb.org.in"        "$RAW/nhb.html"    || { echo "FETCH FAIL nhb";    FAILED=1; }
fetch "https://sidbi.in"          "$RAW/sidbi.html"  || { echo "FETCH FAIL sidbi";  FAILED=1; }
fetch "https://nfra.gov.in"       "$RAW/nfra.html"   || { echo "FETCH FAIL nfra";   FAILED=1; }
fetch "https://www.npci.org.in"   "$RAW/npci.html"   || { echo "FETCH FAIL npci (Akamai; optional)"; }

# /usr/local/bin/python3 has duckdb + pillow; the linuxbrew python3 on PATH has neither.
PY=/usr/local/bin/python3; [ -x "$PY" ] || PY=python3
$PY scripts/build.py       || exit 1
$PY scripts/bloggen.py     || exit 1
$PY scripts/social_check.py || echo "SOCIAL CHECK FAIL (non-fatal)"

if [ -n "$(git status --porcelain -- data ':(exclude)data/raw' '*.html' blog css)" ]; then
  git add -A
  git -c user.name="RegTrac bot" -c user.email="cashlessconsumerin@gmail.com" \
    commit -q -m "Daily refresh $(date -u +%F-%H%M) UTC — homepage re-fetch + rebuild + social drift check"
  # -X theirs: editorial.yml commits timestamp-only bumps right after every push;
  # on collision the fresh rebuild wins (both sides render identical content).
  git pull --rebase -q -X theirs origin main && git push -q origin main && echo "PUSHED: changes found and deployed"
else
  echo "NO-CHANGE: register, leadership and social links unchanged"
fi
# Local run marker (gitignored) — the freshness watchdog reads this instead of
# the Last-Modified header, which only reflects the last deploy.
date -u +%Y-%m-%dT%H:%M:%SZ > .last_refresh
[ "$FAILED" = "0" ] && echo "REFRESH OK" || echo "REFRESH DONE (with fetch failures)"
