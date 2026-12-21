#!/bin/bash
# Prints the latest stable Proton-CachyOS release tag if this repo has no
# release for it yet, and nothing if there is nothing to build. Nightlies are
# prereleases, which releases/latest leaves out.
#
# Requires: gh (authenticated, or GH_TOKEN set).
#
# Environment:
#   GITHUB_REPOSITORY  repo to check (default AsakiYuki/GDK-Proton-CachyOS)

set -euo pipefail

REPO="${GITHUB_REPOSITORY:-AsakiYuki/GDK-Proton-CachyOS}"
UPSTREAM=CachyOS/proton-cachyos

TAG="$(gh api "repos/$UPSTREAM/releases/latest" -q .tag_name)"
# The tag ends up in URLs and file names, so do not take just anything.
if ! [[ "$TAG" =~ ^cachyos-[0-9.]+-[0-9]{8}-slr$ ]]; then
    echo "error: unexpected Proton-CachyOS tag '$TAG'" >&2
    exit 1
fi

# Drafts are leftovers of a failed upload, so they do not count.
RELEASED="$(gh api --paginate "repos/$REPO/releases" -q '.[] | select(.draft | not) | .tag_name')"
if grep -q "^GDK-Proton-$TAG-" <<<"$RELEASED"; then
    echo "$TAG is already released" >&2
    exit 0
fi

# Upstream may still be uploading; the next scheduled run tries again.
ASSETS="$(gh api "repos/$UPSTREAM/releases/tags/$TAG" -q '.assets[] | select(.state == "uploaded") | .name')"
for arch in x86_64 x86_64_v3; do
    for ext in tar.xz sha512sum; do
        if ! grep -qxF "proton-$TAG-$arch.$ext" <<<"$ASSETS"; then
            echo "$TAG has no proton-$TAG-$arch.$ext yet" >&2
            exit 0
        fi
    done
done

echo "$TAG is new" >&2
echo "$TAG"
