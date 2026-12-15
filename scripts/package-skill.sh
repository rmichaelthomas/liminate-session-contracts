#!/bin/sh
# Builds dist/liminate-session-contracts.zip: the skill as one folder, for
# uploading to claude.ai (Settings → Capabilities → Skills) or any host that
# takes a skill as a zip.
#
# Upload this zip, never SKILL.md on its own. A lone SKILL.md is accepted, but
# the copy it makes has no helper/, references/, docs/, examples/ or hooks/
# beside it, so every repo-relative pointer in SKILL.md leads nowhere.
#
# Only committed files go in (git archive of HEAD): commit first. Tests,
# benchmarks and design notes (docs/superpowers) are left out.
set -eu

repo=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
name=liminate-session-contracts
out="$repo/dist/$name.zip"
mkdir -p "$repo/dist"
rm -f "$out"

if [ -n "$(git -C "$repo" status --porcelain -- SKILL.md LICENSE helper references docs examples hooks)" ]; then
  echo "note: uncommitted changes in the skill's files are not packaged (HEAD is)" >&2
fi

git -C "$repo" archive --format=zip --prefix="$name/" -o "$out" HEAD \
  SKILL.md LICENSE \
  helper/contract_lifecycle.py helper/README.md \
  references examples hooks \
  docs/LOCAL-ONLY.md docs/TRUST-BOUNDARY.md docs/RATIONALE.md

echo "$out"
echo "commit $(git -C "$repo" rev-parse --short HEAD), $(unzip -Z1 "$out" | grep -vc '/$') files"
