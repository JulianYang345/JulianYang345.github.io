#!/usr/bin/env bash
# Fails the deploy if anything private would be published.
set -u
fail=0
bad() { echo "FAIL: $1"; fail=1; }

# 1. No phone numbers in the page or any PDF (email only, per CLAUDE.md)
PHONE='(\+62|\+ ?62|\b08[0-9]{2}[- ]?[0-9]{3,4}[- ]?[0-9]{3,5}\b)'
if grep -nE "$PHONE" index.html >/dev/null; then bad "phone number in index.html"; fi
for f in assets/*.pdf; do
  [ -e "$f" ] || continue
  git check-ignore -q "$f" 2>/dev/null && continue
  if pdftotext "$f" - 2>/dev/null | grep -qE "$PHONE"; then bad "phone number inside $f"; fi
done

# 2. No cloud endpoints, keys or secrets in the page
if grep -niE 'azurecontainerapps|azurewebsites|\.azurecr\.io|postgres(ql)?://|api[_-]?key|secret[_-]?key|client_secret|BEGIN [A-Z ]*PRIVATE' index.html style.css >/dev/null; then
  bad "possible Azure endpoint or secret in index.html/style.css"
fi

# 3. Every local file the page references must exist
for ref in $(grep -oE '(src|href)="assets/[^"#?]+' index.html | sed -E 's/^(src|href)="//' | sort -u); do
  [ -e "$ref" ] || bad "missing file referenced by index.html: $ref"
done

# 4. Old LinkedIn URL must not come back
if grep -q 'julian-yang-b13770262' index.html; then bad "old LinkedIn URL in index.html"; fi
for f in assets/*.pdf; do
  [ -e "$f" ] || continue
  git check-ignore -q "$f" 2>/dev/null && continue
  if pdftotext "$f" - 2>/dev/null | grep -q 'julian-yang-b13770262'; then bad "old LinkedIn URL inside $f"; fi
done

[ "$fail" = 0 ] && echo "All public checks passed."
exit "$fail"
